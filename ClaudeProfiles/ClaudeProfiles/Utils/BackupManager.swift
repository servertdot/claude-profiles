//
//  BackupManager.swift
//  Claude Profiles
//
//  Backup management with automatic scheduling and file rotation
//

import Foundation
import BackgroundTasks
import Compression

/// Manages backup operations including automatic scheduling and file rotation
@MainActor
class BackupManager: ObservableObject {
    // MARK: - Properties

    private let fileManager = FileManager.default
    private let backupTaskIdentifier = "com.claudeprofiles.backup"

    @Published var lastBackupDate: Date?
    @Published var isBackingUp = false
    @Published var backupError: Error?

    private var configDirectoryURL: URL {
        guard let configPath = UserDefaults.standard.string(forKey: "ClaudeConfigPath") else {
            return URL(fileURLWithPath: "~/.claude".expandingTilde())
        }
        return URL(fileURLWithPath: configPath.expandingTilde())
    }

    private var backupsDirectoryURL: URL {
        configDirectoryURL.appendingPathComponent(".claude-profiles/backups")
    }

    // MARK: - Initialization

    init() {
        setupBackupsDirectory()
        registerBackgroundTask()
        loadBackupMetadata()
    }

    // MARK: - Public Methods

    /// Perform an immediate backup
    func performBackup() async throws {
        isBackingUp = true
        backupError = nil
        defer { isBackingUp = false }

        let backupURL = try await createBackup()

        await MainActor.run {
            lastBackupDate = Date()
            saveBackupMetadata()
            cleanupOldBackups()
        }

        // Schedule next backup based on settings
        scheduleNextBackup()
    }

    /// Restore from a backup file
    func restoreFromBackup(at url: URL) async throws {
        // Validate backup file
        guard fileManager.fileExists(atPath: url.path) else {
            throw BackupError.fileNotFound(url.path)
        }

        // Decompress and restore
        let destinationURL = configDirectoryURL

        // Create a restore point before restoring
        _ = try await createBackup(nameSuffix: "pre-restore")

        // Extract backup
        try await extractBackup(from: url, to: destinationURL)
    }

    /// Get all available backups sorted by date (newest first)
    func getAvailableBackups() -> [BackupInfo] {
        guard fileManager.fileExists(atPath: backupsDirectoryURL.path) else {
            return []
        }

        var backups: [BackupInfo] = []

        guard let enumerator = fileManager.enumerator(
            at: backupsDirectoryURL,
            includingPropertiesForKeys: [.creationDateKey, .fileSizeKey],
            options: [.skipsSubdirectoryDescendants]
        ) else {
            return []
        }

        for case let fileURL as URL in enumerator {
            guard fileURL.pathExtension == "zip" else { continue }

            let attributes = try? fileManager.attributesOfItem(atPath: fileURL.path)
            let creationDate = attributes?[.creationDate] as? Date ?? Date.distantPast
            let fileSize = attributes?[.size] as? Int64 ?? 0

            let info = BackupInfo(
                url: fileURL,
                name: fileURL.deletingPathExtension().lastPathComponent,
                createdAt: creationDate,
                size: fileSize
            )
            backups.append(info)
        }

        return backups.sorted { $0.createdAt > $1.createdAt }
    }

    /// Delete a specific backup
    func deleteBackup(at url: URL) throws {
        try fileManager.removeItem(at: url)
    }

    /// Update backup schedule based on settings
    func updateSchedule(interval: BackupInterval) {
        BGTaskScheduler.shared.cancel(taskRequestWithIdentifier: backupTaskIdentifier)

        guard interval != .off else { return }

        scheduleNextBackup()
    }

    // MARK: - Private Methods - Backup Creation

    private func createBackup(nameSuffix: String? = nil) async throws -> URL {
        // Ensure backups directory exists
        setupBackupsDirectory()

        // Generate backup filename with timestamp
        let timestamp = ISO8601DateFormatter().string(from: Date())
        let suffix = nameSuffix.map { "-\($0)" } ?? ""
        let filename = "claude-profiles-\(timestamp)\(suffix).zip"
        let backupURL = backupsDirectoryURL.appendingPathComponent(filename)

        // Create temporary directory for backup contents
        let tempDir = fileManager.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try fileManager.createDirectory(at: tempDir, withIntermediateDirectories: true)

        defer {
            // Clean up temp directory
            try? fileManager.removeItem(at: tempDir)
        }

        // Copy config directory contents to temp directory
        let configContents = try fileManager.contentsOfDirectory(
            at: configDirectoryURL,
            includingPropertiesForKeys: nil
        )

        for sourceURL in configContents {
            // Skip the backups directory itself
            if sourceURL.lastPathComponent == ".claude-profiles" {
                // Copy metadata but exclude existing backups
                let metadataSource = sourceURL.appendingPathComponent("metadata.json")
                let metadataDest = tempDir.appendingPathComponent("metadata.json")

                if fileManager.fileExists(atPath: metadataSource.path) {
                    try fileManager.copyItem(at: metadataSource, to: metadataDest)
                }
                continue
            }

            let destinationURL = tempDir.appendingPathComponent(sourceURL.lastPathComponent)
            try fileManager.copyItem(at: sourceURL, to: destinationURL)
        }

        // Create backup manifest
        let manifest = BackupManifest(
            version: "1.0",
            createdAt: Date(),
            profileCount: configContents.count,
            configPath: configDirectoryURL.path
        )

        let manifestData = try JSONEncoder().encode(manifest)
        let manifestURL = tempDir.appendingPathComponent("manifest.json")
        try manifestData.write(to: manifestURL)

        // Create ZIP archive
        try await createZipArchive(from: tempDir, to: backupURL)

        return backupURL
    }

    private func createZipArchive(from sourceDirectory: URL, to destinationURL: URL) async throws {
        // Use ZIPFoundation-style compression with system tools
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/zip")
        task.arguments = [
            "-r",          // Recursive
            "-q",          // Quiet
            destinationURL.path,  // Destination
            ".",           // Current directory (source)
            "-i", "*"      // Include all files
        ]

        task.currentDirectoryURL = sourceDirectory

        try task.run()
        task.waitUntilExit()

        guard task.terminationStatus == 0 else {
            throw BackupError.compressionFailed
        }
    }

    private func extractBackup(from sourceURL: URL, to destinationURL: URL) async throws {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/unzip")
        task.arguments = [
            "-o",          // Overwrite existing files
            sourceURL.path,
            "-d", destinationURL.path
        ]

        try task.run()
        task.waitUntilExit()

        guard task.terminationStatus == 0 else {
            throw BackupError.extractionFailed
        }
    }

    // MARK: - Private Methods - Backup Rotation

    private func cleanupOldBackups() {
        let maxBackups = 10  // Keep maximum 10 backups
        let maxAge: TimeInterval = 30 * 24 * 3600  // 30 days

        let backups = getAvailableBackups()

        // Remove backups older than max age
        for backup in backups {
            let age = Date().timeIntervalSince(backup.createdAt)
            if age > maxAge {
                try? deleteBackup(at: backup.url)
            }
        }

        // If we still have too many, remove oldest ones
        let remainingBackups = getAvailableBackups()
        if remainingBackups.count > maxBackups {
            let toDelete = remainingBackups.suffix(from: maxBackups)
            for backup in toDelete {
                try? deleteBackup(at: backup.url)
            }
        }
    }

    // MARK: - Private Methods - Background Tasks

    private func registerBackgroundTask() {
        BGTaskScheduler.shared.register(
            forTaskWithIdentifier: backupTaskIdentifier,
            using: nil
        ) { [weak self] task in
            Task {
                do {
                    try await self?.performBackup()
                    task.setTaskCompleted(success: true)
                } catch {
                    task.setTaskCompleted(success: false)
                }
            }
        }
    }

    private func scheduleNextBackup() {
        guard let interval = BackupInterval(
            rawValue: UserDefaults.standard.string(forKey: "AutoBackupInterval") ?? "daily"
        ) else {
            return
        }

        guard interval != .off else { return }

        let timeInterval = interval.timeInterval ?? 86400  // Default to daily
        let deadline = Date().addingTimeInterval(timeInterval)

        let request = BGProcessingTaskRequest(identifier: backupTaskIdentifier)
        request.requiresNetworkConnectivity = false
        request.requiresExternalPower = false

        do {
            try BGTaskScheduler.shared.submit(request)
        } catch {
            print("Failed to schedule backup: \(error)")
        }
    }

    // MARK: - Private Methods - Metadata

    private func setupBackupsDirectory() {
        let backupsPath = backupsDirectoryURL.path

        if !fileManager.fileExists(atPath: backupsPath) {
            try? fileManager.createDirectory(
                atPath: backupsPath,
                withIntermediateDirectories: true
            )
        }
    }

    private func loadBackupMetadata() {
        if let lastBackupTimestamp = UserDefaults.standard.object(forKey: "LastBackupDate") as? Date {
            lastBackupDate = lastBackupTimestamp
        }
    }

    private func saveBackupMetadata() {
        if let lastBackup = lastBackupDate {
            UserDefaults.standard.set(lastBackup, forKey: "LastBackupDate")
        }
    }
}

// MARK: - Supporting Types

struct BackupInfo {
    let url: URL
    let name: String
    let createdAt: Date
    let size: Int64

    var formattedSize: String {
        ByteCountFormatter.string(fromByteCount: size, countStyle: .file)
    }
}

struct BackupManifest: Codable {
    let version: String
    let createdAt: Date
    let profileCount: Int
    let configPath: String
}

enum BackupError: LocalizedError {
    case fileNotFound(String)
    case compressionFailed
    case extractionFailed
    case invalidBackup

    var errorDescription: String? {
        switch self {
        case .fileNotFound(let path):
            return "Backup file not found: \(path)"
        case .compressionFailed:
            return "Failed to compress backup"
        case .extractionFailed:
            return "Failed to extract backup"
        case .invalidBackup:
            return "Invalid backup file"
        }
    }
}
