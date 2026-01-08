//
//  SettingsView.swift
//  Claude Profiles
//
//  Application settings and preferences
//  Design: Tactical Utilitarian / Sovereign Grid
//

import SwiftUI
import UniformTypeIdentifiers
import AppKit

struct SettingsView: View {
    @ObservedObject var profileManager: ProfileManager
    @StateObject private var backupManager = BackupManager()
    @State private var showingDirectoryPicker = false
    @State private var showingBackupExport = false
    @State private var showingBackupImport = false
    @State private var backupInProgress = false
    @State private var backupMessage: String?
    @State private var showingBackupsList = false
    @State private var configPathInput: String = ""

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Config Directory Section
                configDirectorySection

                // Notifications Section
                notificationsSection

                // Backup Section
                backupSection

                // About Section
                aboutSection
            }
            .padding(24)
        }
        .background(TacticalColors.canvasPrimary)
        .fileExporter(
            isPresented: $showingBackupExport,
            document: BackupDocument(profiles: profileManager.appState.profiles),
            contentType: .zip,
            defaultFilename: "claude-profiles-backup-\(Date().ISO8601Format())"
        ) { result in
            handleBackupExport(result)
        }
        .fileImporter(
            isPresented: $showingBackupImport,
            allowedContentTypes: [UTType.zip],
            allowsMultipleSelection: false
        ) { result in
            handleBackupImport(result)
        }
        .sheet(isPresented: $showingDirectoryPicker) {
            DirectoryPickerView { url in
                configPathInput = url.path
                profileManager.updateConfigDirectory(url)
                showingDirectoryPicker = false
            }
        }
    }

    // MARK: - Config Directory Section

    private var configDirectorySection: some View {
        TacticalSection("CONFIG_DIRECTORY") {
            VStack(spacing: 0) {
                // Path input
                HStack(spacing: 0) {
                    HStack(spacing: 8) {
                        Image(systemName: "folder")
                            .font(.system(size: 10))
                            .foregroundColor(TacticalColors.inkLight)

                        TextField("", text: $configPathInput)
                            .font(TacticalTypography.Body.regular)
                            .textFieldStyle(.plain)
                            .onSubmit {
                                applyConfigPath()
                            }

                        Spacer()

                        TacticalButton(title: "BROWSE", style: .secondary) {
                            showingDirectoryPicker = true
                        }
                    }
                    .padding(12)
                }

                TacticalGridRow("STATUS", directoryStatus)
                TacticalGridRow("PROFILES", "\(profileManager.appState.profiles.count) profiles")
            }
        }
        .onAppear {
            configPathInput = profileManager.appState.configPath
        }
    }

    private var directoryStatus: String {
        let path = configPathInput.expandingTilde()
        return FileManager.default.fileExists(atPath: path) ? "EXISTS" : "NOT FOUND"
    }

    private func applyConfigPath() {
        profileManager.appState.configPath = configPathInput
        profileManager.loadState()
    }

    // MARK: - Notifications Section

    private var notificationsSection: some View {
        TacticalSection("NOTIFICATIONS") {
            VStack(spacing: 0) {
                SettingsToggleRow(
                    label: "Show on switch",
                    description: "Display notification when switching profiles",
                    isOn: Binding(
                        get: { profileManager.appState.settings.showNotifications },
                        set: {
                            var settings = profileManager.appState.settings
                            settings.showNotifications = $0
                            profileManager.updateSettings(settings)
                        }
                    )
                )

                TacticalDivider()

                SettingsToggleRow(
                    label: "Play sound",
                    description: "Play sound effect on profile switch",
                    isOn: Binding(
                        get: { profileManager.appState.settings.playSound },
                        set: {
                            var settings = profileManager.appState.settings
                            settings.playSound = $0
                            profileManager.updateSettings(settings)
                        }
                    )
                )
            }
        }
    }

    // MARK: - Backup Section

    private var backupSection: some View {
        TacticalSection("BACKUP_RESTORE") {
            VStack(spacing: 0) {
                // Auto-backup interval
                HStack(spacing: 0) {
                    Text("Auto-backup")
                        .font(TacticalTypography.Body.regular)
                        .foregroundColor(TacticalColors.textPrimary)
                        .frame(width: 180, alignment: .leading)

                    Rectangle()
                        .fill(TacticalColors.border)
                        .frame(width: 1)

                    Picker("", selection: Binding(
                        get: { profileManager.appState.settings.autoBackupInterval },
                        set: { newValue in
                            var settings = profileManager.appState.settings
                            settings.autoBackupInterval = newValue
                            profileManager.updateSettings(settings)
                            backupManager.updateSchedule(interval: newValue)
                            UserDefaults.standard.set(newValue.rawValue, forKey: "AutoBackupInterval")
                        }
                    )) {
                        ForEach(BackupInterval.allCases, id: \.self) { interval in
                            Text(interval.displayName).tag(interval)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.leading, 12)
                }
                .padding(.vertical, 10)
                .border(width: 1, edges: [.bottom], color: TacticalColors.border)

                // Last backup info
                if let lastBackup = backupManager.lastBackupDate {
                    HStack(spacing: 0) {
                        Text("Last backup")
                            .font(TacticalTypography.Body.regular)
                            .foregroundColor(TacticalColors.textPrimary)
                            .frame(width: 180, alignment: .leading)

                        Rectangle()
                            .fill(TacticalColors.border)
                            .frame(width: 1)

                        Text(lastBackup, style: .relative)
                            .font(TacticalTypography.Body.small)
                            .foregroundColor(TacticalColors.inkLight)
                            .padding(.leading, 12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.vertical, 10)
                    .border(width: 1, edges: [.bottom], color: TacticalColors.border)
                }

                // Actions
                HStack(spacing: 12) {
                    TacticalButton(title: "BACKUP NOW", style: .secondary) {
                        performBackup()
                    }
                    .disabled(backupInProgress)

                    TacticalButton(title: "VIEW BACKUPS", style: .secondary) {
                        showingBackupsList = true
                    }

                    TacticalButton(title: "EXPORT", style: .secondary) {
                        showingBackupExport = true
                    }

                    TacticalButton(title: "IMPORT", style: .secondary) {
                        showingBackupImport = true
                    }

                    if let message = backupMessage {
                        Text(message)
                            .font(TacticalTypography.Body.small)
                            .foregroundColor(message.contains("Error") ? TacticalColors.statusError : TacticalColors.statusSuccess)
                    }

                    Spacer()
                }
                .padding(12)
                .background(TacticalColors.canvasSecondary)
                .border(width: 1, edges: [.top], color: TacticalColors.border)
            }
        }
        .sheet(isPresented: $showingBackupsList) {
            BackupsListView(backupManager: backupManager)
        }
    }

    // MARK: - About Section

    private var aboutSection: some View {
        TacticalSection("ABOUT") {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 0) {
                    Text("VERSION")
                        .tacticalMicro()
                    Spacer()
                    Text("1.0.0")
                        .font(TacticalTypography.Body.regular)
                }

                HStack(spacing: 0) {
                    Text("BUILD")
                        .tacticalMicro()
                    Spacer()
                    Text("1")
                        .font(TacticalTypography.Body.regular)
                }

                TacticalDivider()

                HStack(spacing: 12) {
                    TacticalButton(title: "CHECK FOR UPDATES", style: .text) {
                        // TODO: Implement update check
                    }

                    Spacer()

                    TacticalButton(title: "VIEW ON GITHUB", style: .text) {
                        if let url = URL(string: "https://github.com/servertdot/claude-profiles") {
                            NSWorkspace.shared.open(url)
                        }
                    }
                }
            }
            .padding(12)
        }
    }

    // MARK: - Helper Methods

    private func performBackup() {
        backupInProgress = true
        backupMessage = nil

        Task {
            do {
                try await backupManager.performBackup()
                await MainActor.run {
                    backupInProgress = false
                    backupMessage = "Backup completed successfully"
                    // Clear message after delay
                    DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                        backupMessage = nil
                    }
                }
            } catch {
                await MainActor.run {
                    backupInProgress = false
                    backupMessage = "Backup error: \(error.localizedDescription)"
                }
            }
        }
    }

    private func handleBackupExport(_ result: Result<URL, Error>) {
        switch result {
        case .success:
            backupMessage = "Backup exported successfully"
        case .failure(let error):
            backupMessage = "Export error: \(error.localizedDescription)"
        }
    }

    private func handleBackupImport(_ result: Result<[URL], Error>) {
        switch result {
        case .success:
            backupMessage = "Backup imported successfully"
        case .failure(let error):
            backupMessage = "Import error: \(error.localizedDescription)"
        }
    }
}

// MARK: - Backups List View

struct BackupsListView: View {
    @ObservedObject var backupManager: BackupManager
    @Environment(\.dismiss) private var dismiss
    @State private var backups: [BackupInfo] = []
    @State private var showingRestoreConfirmation = false
    @State private var backupToRestore: BackupInfo?

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack(spacing: 0) {
                Text("BACKUPS")
                    .font(TacticalTypography.Heading.title)
                    .foregroundColor(TacticalColors.textPrimary)

                Spacer()

                TacticalButton(title: "CLOSE", style: .text) {
                    dismiss()
                }
            }
            .padding(16)
            .background(TacticalColors.canvasSecondary)
            .border(width: 1, edges: [.bottom], color: TacticalColors.border)

            // List
            ScrollView {
                VStack(spacing: 0) {
                    if backups.isEmpty {
                        Text("No backups found")
                            .font(TacticalTypography.Body.regular)
                            .foregroundColor(TacticalColors.inkLight)
                            .padding(40)
                    } else {
                        ForEach(backups) { backup in
                            BackupRowView(backup: backup) {
                                backupToRestore = backup
                                showingRestoreConfirmation = true
                            }
                        }
                    }
                }
            }

            // Footer
            HStack(spacing: 12) {
                Text("\(backups.count) backups")
                    .font(TacticalTypography.Body.small)
                    .foregroundColor(TacticalColors.inkLight)

                Spacer()

                TacticalButton(title: "REFRESH", style: .secondary) {
                    loadBackups()
                }
            }
            .padding(12)
            .background(TacticalColors.canvasSecondary)
            .border(width: 1, edges: [.top], color: TacticalColors.border)
        }
        .frame(width: 700, height: 500)
        .background(TacticalColors.canvasPrimary)
        .onAppear {
            loadBackups()
        }
        .alert("Restore Backup", isPresented: $showingRestoreConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Restore") {
                if let backup = backupToRestore {
                    restoreBackup(backup)
                }
            }
        } message: {
            Text("Are you sure you want to restore from this backup? A pre-restore backup will be created automatically.")
        }
    }

    private func loadBackups() {
        backups = backupManager.getAvailableBackups()
    }

    private func restoreBackup(_ backup: BackupInfo) {
        Task {
            do {
                try await backupManager.restoreFromBackup(at: backup.url)
                dismiss()
            } catch {
                print("Restore error: \(error)")
            }
        }
    }
}

struct BackupRowView: View {
    let backup: BackupInfo
    let onRestore: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(backup.name)
                    .font(TacticalTypography.Body.regular)
                    .foregroundColor(TacticalColors.textPrimary)

                HStack(spacing: 8) {
                    Text(backup.createdAt, style: .relative)
                        .font(TacticalTypography.Body.small)
                        .foregroundColor(TacticalColors.inkLight)

                    Text("·")
                        .foregroundColor(TacticalColors.inkLight)

                    Text(backup.formattedSize)
                        .font(TacticalTypography.Body.small)
                        .foregroundColor(TacticalColors.inkLight)
                }
            }

            Spacer()

            TacticalButton(title: "RESTORE", style: .secondary) {
                onRestore()
            }
        }
        .padding(12)
        .background(TacticalColors.canvasSecondary)
        .border(width: 1, edges: [.bottom], color: TacticalColors.border)
    }
}

// Make BackupInfo Identifiable
extension BackupInfo: Identifiable {
    var id: String { url.path }
}

// MARK: - Settings Toggle Row

struct SettingsToggleRow: View {
    let label: String
    let description: String
    @Binding var isOn: Bool

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                Text(label)
                    .font(TacticalTypography.Body.regular)
                    .foregroundColor(TacticalColors.textPrimary)

                Text(description)
                    .font(TacticalTypography.Body.small)
                    .foregroundColor(TacticalColors.inkLight)
            }
            .frame(width: 280, alignment: .leading)

            Rectangle()
                .fill(TacticalColors.border)
                .frame(width: 1)

            Toggle("", isOn: $isOn)
                .toggleStyle(.switch)
                .padding(.leading, 12)
                .frame(maxWidth: .infinity, alignment: .leading)

            Spacer()
        }
        .padding(.vertical, 10)
        .border(width: 1, edges: [.bottom], color: TacticalColors.border)
    }
}

// MARK: - Backup Document

struct BackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.zip] }
    static var writableContentTypes: [UTType] { [.zip] }

    var profiles: [ProfileMetadata]

    init(profiles: [ProfileMetadata]) {
        self.profiles = profiles
    }

    init(configuration: ReadConfiguration) throws {
        self.profiles = []
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        // Create JSON data
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(profiles)
        return FileWrapper(regularFileWithContents: data)
    }
}

// MARK: - Directory Picker View

struct DirectoryPickerView: NSViewRepresentable {
    let onSelect: (URL) -> Void

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async {
            self.showDirectoryPicker()
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {}

    private func showDirectoryPicker() {
        let panel = NSOpenPanel()
        panel.title = "Select Config Directory"
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false

        panel.begin { response in
            if response == .OK, let url = panel.url {
                onSelect(url)
            }
        }
    }
}
