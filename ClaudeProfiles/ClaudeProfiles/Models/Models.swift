//
//  Models.swift
//  Claude Profiles
//
//  Core data models for profile management
//

import Foundation
import SwiftUI

// MARK: - Profile Metadata

/// Metadata for a single Claude Code configuration profile
struct ProfileMetadata: Codable, Identifiable, Equatable {
    let id: UUID
    var name: String              // Internal unique name (used for filename)
    var displayName: String        // User-friendly display name
    var description: String?       // Optional description
    var colorHex: String           // Color indicator (hex format)
    var createdAt: Date
    var lastModified: Date
    var fileName: String           // Actual filename (e.g., "work-profile.json")

    /// Computed property for SwiftUI Color
    var color: Color {
        Color(hex: colorHex) ?? TacticalColors.profileColors[0]
    }

    /// Check if this profile is currently active
    var isActive: Bool {
        fileName == "settings.json"
    }

    /// Format last modified date for display
    var lastModifiedText: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: lastModified, relativeTo: Date())
    }

    init(
        id: UUID = UUID(),
        name: String,
        displayName: String,
        description: String? = nil,
        colorHex: String,
        createdAt: Date = Date(),
        lastModified: Date = Date(),
        fileName: String
    ) {
        self.id = id
        self.name = name
        self.displayName = displayName
        self.description = description
        self.colorHex = colorHex
        self.createdAt = createdAt
        self.lastModified = lastModified
        self.fileName = fileName
    }

    /// Create profile metadata for a new profile
    static func create(
        name: String,
        displayName: String? = nil,
        description: String? = nil,
        colorHex: String? = nil
    ) -> ProfileMetadata {
        let safeName = name.sanitizedFileName()
        return ProfileMetadata(
            name: safeName,
            displayName: displayName ?? name,
            description: description,
            colorHex: colorHex ?? TacticalColors.profileColors.randomElement()?.toHex() ?? "#000000",
            fileName: "\(safeName).json"
        )
    }
}

// MARK: - App State

/// Main application state
struct AppState: Codable {
    var configPath: String                    // Path to config directory
    var activeProfileName: String?            // Name of currently active profile
    var profiles: [ProfileMetadata]           // All profile metadata
    var settings: AppSettings                 // App settings
    var lastBackupDate: Date?

    /// Get the active profile metadata (if found)
    var activeProfile: ProfileMetadata? {
        guard let activeName = activeProfileName else { return nil }
        return profiles.first { $0.name == activeName }
    }

    /// Get inactive profiles
    var inactiveProfiles: [ProfileMetadata] {
        profiles.filter { !$0.isActive }
    }

    init(
        configPath: String = "~/.claude",
        activeProfileName: String? = nil,
        profiles: [ProfileMetadata] = [],
        settings: AppSettings = AppSettings(),
        lastBackupDate: Date? = nil
    ) {
        self.configPath = configPath
        self.activeProfileName = activeProfileName
        self.profiles = profiles
        self.settings = settings
        self.lastBackupDate = lastBackupDate
    }
}

// MARK: - App Settings

/// User-configurable application settings
struct AppSettings: Codable {
    // Config directory
    var configDirectory: String

    // Notifications
    var showNotifications: Bool
    var playSound: Bool

    // Backup
    var autoBackupInterval: BackupInterval
    var lastAutoBackup: Date?

    // UI preferences
    var viewMode: ViewMode
    var sortOption: SortOption

    // Window state
    var windowPosition: CGPoint?
    var windowSize: CGSize?

    init(
        configDirectory: String = "~/.claude",
        showNotifications: Bool = true,
        playSound: Bool = false,
        autoBackupInterval: BackupInterval = .daily,
        lastAutoBackup: Date? = nil,
        viewMode: ViewMode = .list,
        sortOption: SortOption = .lastModified,
        windowPosition: CGPoint? = nil,
        windowSize: CGSize? = nil
    ) {
        self.configDirectory = configDirectory
        self.showNotifications = showNotifications
        self.playSound = playSound
        self.autoBackupInterval = autoBackupInterval
        self.lastAutoBackup = lastAutoBackup
        self.viewMode = viewMode
        self.sortOption = sortOption
        self.windowPosition = windowPosition
        self.windowSize = windowSize
    }
}

// MARK: - Supporting Types

enum BackupInterval: String, CaseIterable, Codable {
    case off = "off"
    case hourly = "hourly"
    case daily = "daily"
    case weekly = "weekly"

    var displayName: String {
        switch self {
        case .off: return "Off"
        case .hourly: return "Hourly"
        case .daily: return "Daily"
        case .weekly: return "Weekly"
        }
    }

    var timeInterval: TimeInterval? {
        switch self {
        case .off: return nil
        case .hourly: return 3600
        case .daily: return 86400
        case .weekly: return 604800
        }
    }
}

enum ViewMode: String, CaseIterable, Codable {
    case list = "list"
    case card = "card"

    var displayName: String {
        switch self {
        case .list: return "List"
        case .card: return "Card"
        }
    }

    var icon: String {
        switch self {
        case .list: return "list.bullet"
        case .card: return "square.grid.2x2"
        }
    }
}

enum SortOption: String, CaseIterable, Codable {
    case name = "name"
    case lastModified = "lastModified"
    case createdDate = "createdDate"

    var displayName: String {
        switch self {
        case .name: return "Name"
        case .lastModified: return "Last Modified"
        case .createdDate: return "Created"
        }
    }
}

// MARK: - File State Model

/// Persistent state tracking for active profile
struct FileState: Codable {
    var activeProfile: String
    var lastModified: Date
    var configPath: String

    init(activeProfile: String, lastModified: Date = Date(), configPath: String) {
        self.activeProfile = activeProfile
        self.lastModified = lastModified
        self.configPath = configPath
    }
}

// MARK: - Profile Switch Result

/// Result of a profile switch operation
struct ProfileSwitchResult {
    let success: Bool
    let previousProfile: String?
    let newProfile: String
    let error: ProfileError?

    init(success: Bool, previousProfile: String?, newProfile: String, error: ProfileError? = nil) {
        self.success = success
        self.previousProfile = previousProfile
        self.newProfile = newProfile
        self.error = error
    }
}

// MARK: - Errors

enum ProfileError: LocalizedError {
    case notFound(String)
    case invalidJSON(String)
    case fileOperationFailed(String)
    case alreadyExists(String)
    case deleteFailed(String)
    case switchFailed(String)
    case validationError(String)
    case configDirectoryNotFound(String)

    var errorDescription: String? {
        switch self {
        case .notFound(let profile):
            return "Profile '\(profile)' not found"
        case .invalidJSON(let details):
            return "Invalid JSON: \(details)"
        case .fileOperationFailed(let details):
            return "File operation failed: \(details)"
        case .alreadyExists(let name):
            return "Profile '\(name)' already exists"
        case .deleteFailed(let profile):
            return "Failed to delete profile '\(profile)'"
        case .switchFailed(let details):
            return "Switch failed: \(details)"
        case .validationError(let details):
            return "Validation error: \(details)"
        case .configDirectoryNotFound(let path):
            return "Config directory not found: \(path)"
        }
    }
}

// MARK: - String Extensions

extension String {
    /// Sanitize string for use as filename
    func sanitizedFileName() -> String {
        let invalidCharacters = CharacterSet(charactersIn: "/\\?%*|:\"<>")
        return self
            .components(separatedBy: invalidCharacters)
            .joined(separator: "-")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: "\\s+", with: "-", options: .regularExpression)
    }

    /// Expand tilde in path
    func expandingTilde() -> String {
        NSString(string: self).expandingTildeInPath
    }
}

// MARK: - Color Extensions

extension Color {
    /// Create Color from hex string
    init?(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let r, g, b: UInt64
        switch hex.count {
        case 6: // RGB
            (r, g, b) = ((int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default:
            return nil
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: 1
        )
    }
}
