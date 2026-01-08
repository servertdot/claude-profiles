//
//  ProfileManager.swift
//  Claude Profiles
//
//  File system operations for profile management
//

import Foundation
import SwiftUI
import OSLog

/// Manages profile file operations
@MainActor
class ProfileManager: ObservableObject {
    @Published var appState: AppState
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let fileManager = FileManager.default
    private lazy var backupManager = BackupManager()
    private let logger = Logger(subsystem: "com.claudeprofiles.app", category: "ProfileManager")
    private var metadataURL: URL {
        getMetadataURL(for: self.appState.configPath)
    }

    private var stateURL: URL {
        getStateURL(for: self.appState.configPath)
    }

    private var configDirectoryURL: URL {
        URL(fileURLWithPath: self.appState.configPath.expandingTilde())
    }

    // MARK: - Initialization

    init(initialState: AppState = AppState()) {
        self.appState = initialState
        logger.debug("🚀 ProfileManager.init() called")
        logger.debug("🚀 Initial configPath: \(self.appState.configPath)")

        // Restore config path from UserDefaults
        if let bookmarkData = UserDefaults.standard.data(forKey: "ClaudeConfigBookmark") {
            logger.debug("🚀 Found bookmark in UserDefaults, restoring...")
            restoreBookmark(from: bookmarkData)
        } else if let savedPath = UserDefaults.standard.string(forKey: "ClaudeConfigPath") {
            // Fallback for legacy string paths (though likely won't work for sandboxed access without bookmark)
            logger.debug("🚀 No bookmark found, using saved path from UserDefaults: \(savedPath)")
            self.self.appState.configPath = savedPath
        } else {
            logger.debug("🚀 No bookmark or saved path found, using default: \(self.appState.configPath)")
        }

        logger.debug("🚀 ConfigPath after restore: \(self.appState.configPath)")

        // Restore UI settings from UserDefaults
        if let viewModeString = UserDefaults.standard.string(forKey: "ViewMode"),
           let viewMode = ViewMode(rawValue: viewModeString) {
            self.appState.settings.viewMode = viewMode
        }

        if let sortOptionString = UserDefaults.standard.string(forKey: "SortOption"),
           let sortOption = SortOption(rawValue: sortOptionString) {
            self.appState.settings.sortOption = sortOption
        }

        // Restore sound setting
        self.appState.settings.playSound = UserDefaults.standard.bool(forKey: "PlaySound")

        logger.debug("🚀 About to call loadState() with configPath: \(self.appState.configPath)")
        loadState()
    }

    private func restoreBookmark(from data: Data) {
        do {
            var isStale = false
            let url = try URL(resolvingBookmarkData: data,
                              options: .withSecurityScope,
                              relativeTo: nil,
                              bookmarkDataIsStale: &isStale)

            logger.debug("🔗 Bookmark resolved to URL: \(url.path)")

            if isStale {
                // Bookmark is stale, might need to ask user to re-select,
                // but for now we'll just try to use the path
                logger.warning("⚠️ Bookmark is stale")
            }

            if url.startAccessingSecurityScopedResource() {
                self.self.appState.configPath = url.path
                logger.debug("✅ Security-scoped access started for bookmark, configPath: \(self.self.appState.configPath)")
                // Note: We're not calling stopAccessingSecurityScopedResource() immediately
                // because we need ongoing access. In a real app, manage this lifecycle carefully.
            } else {
                logger.warning("⚠️ Failed to start security-scoped access for bookmark")
            }
        } catch {
            logger.error("❌ Failed to restore bookmark: \(error.localizedDescription)")
        }
    }

    func updateConfigDirectory(_ url: URL) {
        logger.debug("📁 updateConfigDirectory() called with URL: \(url.path)")
        // Create security-scoped bookmark
        do {
            let bookmarkData = try url.bookmarkData(options: .withSecurityScope,
                                                    includingResourceValuesForKeys: nil,
                                                    relativeTo: nil)
            UserDefaults.standard.set(bookmarkData, forKey: "ClaudeConfigBookmark")
            UserDefaults.standard.set(url.path, forKey: "ClaudeConfigPath")
            logger.debug("✅ Bookmark saved to UserDefaults, path: \(url.path)")

            // Start accessing
            if url.startAccessingSecurityScopedResource() {
                self.appState.configPath = url.path
                logger.debug("✅ Security-scoped access started, configPath updated: \(self.appState.configPath)")
                loadState()
            } else {
                logger.warning("⚠️ Failed to start security-scoped access")
            }
        } catch {
            logger.error("❌ Failed to create bookmark: \(error.localizedDescription)")
            // Fallback to just setting path if bookmark fails (though sandbox will likely block)
            self.appState.configPath = url.path
            loadState()
        }
    }

    private var profilesDirectoryURL: URL {
        configDirectoryURL.appendingPathComponent(".claude-profiles")
    }

    private var storedProfilesDirectoryURL: URL {
        profilesDirectoryURL.appendingPathComponent("stored_profiles")
    }

    // MARK: - File URLs

    /// Get the file URL for a profile's configuration file
    /// - Parameter fileName: The profile's filename (e.g., "settings.json", "default.json")
    /// - Returns: URL to the profile file
    /// - Note: Active profiles (settings.json) are in the root config directory
    ///         Inactive profiles are in stored_profiles/ subdirectory
    func profileFileURL(named fileName: String) -> URL {
        if fileName == "settings.json" {
            // Active profile is always in root
            return configDirectoryURL.appendingPathComponent(fileName)
        } else {
            // Inactive profiles are in storage
            return storedProfilesDirectoryURL.appendingPathComponent(fileName)
        }
    }

    private func getMetadataURL(for path: String) -> URL {
        let dir = URL(fileURLWithPath: path.expandingTilde())
        return dir.appendingPathComponent(".claude-profiles/metadata.json")
    }

    private func getStateURL(for path: String) -> URL {
        let dir = URL(fileURLWithPath: path.expandingTilde())
        return dir.appendingPathComponent(".claude-profiles/state.json")
    }

    // MARK: - State Management

    /// Update app settings
    func updateSettings(_ settings: AppSettings) {
        appState.settings = settings

        // Persist specific settings to UserDefaults
        UserDefaults.standard.set(settings.viewMode.rawValue, forKey: "ViewMode")
        UserDefaults.standard.set(settings.sortOption.rawValue, forKey: "SortOption")
        UserDefaults.standard.set(settings.playSound, forKey: "PlaySound")

        saveState()
    }

    /// Load app state from disk
    func loadState() {
        isLoading = true
        defer { isLoading = false }

        logger.debug("🟢 loadState() called with configPath: \(self.appState.configPath)")
        logger.debug("🟢 metadataURL: \(self.metadataURL.path)")
        logger.debug("🟢 stateURL: \(self.stateURL.path)")

        // Ensure config directory exists
        createConfigDirectoryIfNeeded()

        // Load metadata
        loadMetadata()

        // Load file state to determine active profile
        loadFileState()

        // Save to ensure consistency
        saveState()
    }

    private func createConfigDirectoryIfNeeded() {
        let configDir = configDirectoryURL.path

        if !self.fileManager.fileExists(atPath: configDir) {
            try? fileManager.createDirectory(atPath: configDir, withIntermediateDirectories: true)
        }

        // Create metadata directory (.claude-profiles)
        let metadataDir = profilesDirectoryURL.path
        if !self.fileManager.fileExists(atPath: metadataDir) {
            try? fileManager.createDirectory(atPath: metadataDir, withIntermediateDirectories: true)
        }

        // Create stored profiles directory (.claude-profiles/stored_profiles)
        let storedDir = storedProfilesDirectoryURL.path
        if !self.fileManager.fileExists(atPath: storedDir) {
            try? fileManager.createDirectory(atPath: storedDir, withIntermediateDirectories: true)
        }
    }

    private func loadMetadata() {
        logger.debug("🟡 loadMetadata() - checking if metadata exists at: \(self.metadataURL.path)")
        logger.debug("🟡 File exists: \(self.fileManager.fileExists(atPath: self.metadataURL.path))")

        guard self.fileManager.fileExists(atPath: self.metadataURL.path) else {
            // Create default metadata if none exists
            // DISABLED: scanExistingConfigs() - Only manual profile creation allowed
            logger.warning("⚠️ No metadata file found, starting with empty profile list")
            self.appState.profiles = []
            return
        }

        do {
            logger.debug("🟡 Reading metadata from: \(self.metadataURL.path)")
            let data = try Data(contentsOf: metadataURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let decoded = try decoder.decode([ProfileMetadata].self, from: data)
            self.appState.profiles = decoded
            logger.debug("✅ Loaded \(self.appState.profiles.count) profiles from metadata")

            // Re-verify that the file system matches our metadata state
            // Specifically, if we think we have a profile, does its file exist?
            // And if we have a file, do we have metadata for it?

            // But we shouldn't fully re-scan here, just rely on metadata.
            // However, the issue described is that after restart (which triggers init -> loadState -> loadMetadata),
            // something is wrong.

            // If the user says: "after restart, I see 2 active profiles, both selected"
            // This suggests that metadata might have duplicates OR we are adding duplicates during load.

            // Let's verify if we have any duplicates in loaded metadata
            let uniqueProfiles = Dictionary(grouping: self.appState.profiles, by: { $0.id })
                .map { $0.value.first! }
                .sorted { $0.name < $1.name }

            if uniqueProfiles.count != self.appState.profiles.count {
                logger.debug("Found duplicate profiles in metadata, cleaning up...")
                self.appState.profiles = uniqueProfiles
                saveState()
            }

        } catch {
            logger.error("❌ Failed to load metadata: \(error)")
            logger.error("❌ self.metadataURL.path: \(self.metadataURL.path)")
            // DISABLED: scanExistingConfigs() - Only manual profile creation allowed
            self.appState.profiles = []
        }
    }

    private func loadFileState() {
        let statePath = self.stateURL.path

        guard self.fileManager.fileExists(atPath: statePath) else {
            // Determine active profile from filesystem
            determineActiveProfileFromFilesystem()
            return
        }

        do {
            let data = try Data(contentsOf: stateURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let fileState = try decoder.decode(FileState.self, from: data)
            appState.activeProfileName = fileState.activeProfile
        } catch {
            determineActiveProfileFromFilesystem()
        }
    }

    private func determineActiveProfileFromFilesystem() {
        // Check which file is named settings.json
        let settingsPath = profileFileURL(named: "settings.json").path

        if self.fileManager.fileExists(atPath: settingsPath) {
            // Find metadata for settings.json
            // IMPORTANT: We need to find which profile THINKS it is "settings.json"
            // OR find which profile corresponds to the active profile name if known.

            // The issue is likely here:
            // 1. We load metadata. It says "Profile A" is "settings.json".
            // 2. We load state. It says active profile is "Profile A".
            // 3. BUT if determineActiveProfileFromFilesystem is called (because state.json is missing or corrupted),
            //    we might be creating a DUPLICATE entry for "settings.json" if we don't match it correctly.

            // Let's try to match by fileName first
            if let profile = self.appState.profiles.first(where: { $0.fileName == "settings.json" }) {
                appState.activeProfileName = profile.name
                return
            }

            // If not found by fileName, maybe the active profile name (if we had one) matches a profile?
            // But if we are here, we probably don't know the active profile name yet or it failed validation.

            // The problem scenario:
            // User had "with-glm" active. Its filename was "settings.json".
            // Restart app.
            // Metadata loads. "with-glm" says filename is "settings.json".
            // loadFileState reads state.json. Active is "with-glm".
            // If state.json READ FAILS, we come here.
            // If we come here, we look for settings.json.
            // We found it.
            // checks self.appState.profiles.first(where: fileName == "settings.json").
            // It SHOULD find "with-glm".

            // BUT, if the metadata was saved with "with-glm" having filename "with-glm.json" (incorrectly?),
            // then we wouldn't find it.

            // Let's assume the metadata is correct (filename is settings.json).
            // Then we set activeProfileName = "with-glm". All good.

            // What if we DON'T find it?
            // Then we create a "Recovered" profile.

            // The user says: "2 active profiles".
            // This implies:
            // 1. One is "with-glm" (which claims to be active/settings.json)
            // 2. Another one is newly created here (also claiming to be active/settings.json)

            // This only happens if `self.appState.profiles.first(where: { $0.fileName == "settings.json" })` returns NIL.
            // Why would it return nil if "with-glm" is active?
            // -> Maybe "with-glm" metadata says its filename is "with-glm.json" even though it is currently active?
            // -> That would happen if we switched profiles but failed to update metadata filename properly?

            // OR: maybe `determineActiveProfileFromFilesystem` is called even when it shouldn't be?
            // It is called if `loadFileState` fails or `state.json` missing.

            // If we are about to create a recovered profile, let's be VERY careful we don't duplicate.

            // Double check: do we have ANY profile that we *think* might be the active one?
            // If we have a profile named "with-glm", and we are recovering, maybe we should assume THAT is the active one?

            // Scan all profiles. If any of them has `isActive` (computed property based on fileName == "settings.json"), we use it.
            if let existingActive = self.appState.profiles.first(where: { $0.isActive }) {
                 appState.activeProfileName = existingActive.name
                 return
            }

             // We have a settings.json but no metadata pointing to it.
             // This usually means we lost state.json or it's out of sync.
             // We need to create a profile entry for it, but we must ensure unique naming.

             let baseName = "default"
             var finalName = baseName
             var counter = 1

             // If "default" already exists (but isn't the active one we found), suffix it
             while self.appState.profiles.contains(where: { $0.name == finalName }) {
                 finalName = "\(baseName)-\(counter)"
                 counter += 1
             }

             let defaultProfile = ProfileMetadata(
                 name: finalName,
                 displayName: finalName.capitalized,
                 description: "Recovered configuration",
                 colorHex: TacticalColors.profileColors[0].toHex(),
                 createdAt: Date(),
                 lastModified: (try? fileManager.attributesOfItem(atPath: settingsPath)[.modificationDate] as? Date) ?? Date(),
                 fileName: "settings.json"
             )
             self.appState.profiles.append(defaultProfile)
             appState.activeProfileName = finalName
        }
    }

    private func scanExistingConfigs() {
        // Migration: check for legacy profiles in root and move them
        migrateLegacyProfiles()

        // Scan stored profiles directory for .json files
        guard let enumerator = fileManager.enumerator(
            at: storedProfilesDirectoryURL,
            includingPropertiesForKeys: [.typeIdentifierKey, .contentModificationDateKey],
            options: [.skipsSubdirectoryDescendants, .skipsHiddenFiles]
        ) else {
            return
        }

        var foundProfiles: [ProfileMetadata] = []

        // Always check for root settings.json (active profile)
        let settingsPath = configDirectoryURL.appendingPathComponent("settings.json").path
        if self.fileManager.fileExists(atPath: settingsPath) {
            let modDate = (try? fileManager.attributesOfItem(atPath: settingsPath)[.modificationDate] as? Date) ?? Date()

            // We use a temporary name, but we should try to recover the real name if possible
            // or ensure we don't collide if we end up using "default"
            foundProfiles.append(ProfileMetadata(
                name: "default", // This might need adjustment if "default" exists in storage
                displayName: "Default",
                description: "Main configuration",
                colorHex: TacticalColors.profileColors[0].toHex(),
                createdAt: modDate,
                lastModified: modDate,
                fileName: "settings.json"
            ))
        }

        var activeName: String? = "default"

        // Track names to prevent collisions
        var existingNames = Set<String>()
        if !foundProfiles.isEmpty {
            existingNames.insert("default")
        }

        for case let fileURL as URL in enumerator {
            // Only process JSON files
            guard fileURL.pathExtension == "json" else { continue }

            let fileName = fileURL.lastPathComponent

            // Validate that the JSON contains "env" key
            guard let data = try? Data(contentsOf: fileURL),
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  json.keys.contains("env") else {
                continue
            }

            // Get file attributes
            var attributes: [FileAttributeKey: Any]?
            try? attributes = fileManager.attributesOfItem(atPath: fileURL.path)

            let modDate = attributes?[.modificationDate] as? Date ?? Date()

            let baseName = fileName.replacingOccurrences(of: ".json", with: "")

            // If we found a collision with the active profile's default name, resolving it
            if existingNames.contains(baseName) {
                // If the stored profile is named "default", but we already used "default" for the active profile
                // we should probably rename the active profile to something else if we can't identify it,
                // OR rename this one.
                //
                // In the specific case mentioned: "with-gemini" became active (settings.json), so it got named "default".
                // But "default.json" might still exist in storage if we just swapped files.

                if baseName == "default" {
                    // We have a stored "default.json".
                    // The active profile is currently claiming the name "default".
                    // We need to disambiguate.
                    // Let's rename the ACTIVE profile to "Active Profile" or something distinct if we can't find its real name.
                    if var activeProfile = foundProfiles.first(where: { $0.fileName == "settings.json" }) {
                        activeProfile.name = "active"
                        activeProfile.displayName = "Active"
                        foundProfiles[0] = activeProfile
                        activeName = "active"
                        existingNames.remove("default")
                        existingNames.insert("active")
                    }
                }
            }

            foundProfiles.append(ProfileMetadata(
                name: baseName,
                displayName: baseName.capitalized,
                description: nil,
                colorHex: TacticalColors.profileColors.randomElement()?.toHex() ?? "#000000",
                createdAt: modDate,
                lastModified: modDate,
                fileName: fileName
            ))
            existingNames.insert(baseName)
        }

        self.appState.profiles = foundProfiles
        appState.activeProfileName = activeName
    }

    private func migrateLegacyProfiles() {
        // Look for JSON files in root that are NOT settings.json and move them to storage
        guard let enumerator = fileManager.enumerator(
            at: configDirectoryURL,
            includingPropertiesForKeys: nil,
            options: [.skipsSubdirectoryDescendants, .skipsHiddenFiles]
        ) else { return }

        for case let fileURL as URL in enumerator {
            if fileURL.pathExtension == "json" && fileURL.lastPathComponent != "settings.json" {
                let destURL = storedProfilesDirectoryURL.appendingPathComponent(fileURL.lastPathComponent)
                try? fileManager.moveItem(at: fileURL, to: destURL)
                print("Migrated \(fileURL.lastPathComponent) to storage")
            }
        }
    }

    private func saveState() {
        // Config path is now saved via updateConfigDirectory/bookmarks
        // UserDefaults.standard.set(self.appState.configPath, forKey: "ClaudeConfigPath")

        logger.debug("🔵 saveState() called with configPath: \(self.appState.configPath)")
        logger.debug("🔵 metadataURL: \(self.metadataURL.path)")
        logger.debug("🔵 stateURL: \(self.stateURL.path)")
        logger.debug("🔵 profiles to save: \(self.appState.profiles.count)")

        // Save metadata
        do {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            encoder.outputFormatting = .prettyPrinted

            let metadataData = try encoder.encode(self.appState.profiles)
            try metadataData.write(to: metadataURL)
            logger.debug("✅ Metadata saved successfully to: \(self.metadataURL.path)")
        } catch {
            logger.error("❌ Failed to save metadata: \(error)")
            logger.error("❌ self.metadataURL.path: \(self.metadataURL.path)")
            logger.error("❌ File exists at path: \(self.self.fileManager.fileExists(atPath: self.self.metadataURL.path))")
        }

        // Save file state
        if let activeName = appState.activeProfileName {
            let fileState = FileState(
                activeProfile: activeName,
                lastModified: Date(),
                configPath: self.appState.configPath
            )

            do {
                let encoder = JSONEncoder()
                encoder.dateEncodingStrategy = .iso8601

                let stateData = try encoder.encode(fileState)
                try stateData.write(to: stateURL)
                logger.debug("✅ State saved successfully to: \(self.self.stateURL.path)")
            } catch {
                logger.error("❌ Failed to save file state: \(error)")
            }
        }
    }

    // MARK: - Profile Operations

    /// Switch to a different profile
    func switchProfile(to profileName: String) async -> ProfileSwitchResult {
        isLoading = true
        defer { isLoading = false }

        logger.debug("🔄 switchProfile(to: \(profileName)) called")

        guard let currentProfile = appState.activeProfile else {
            errorMessage = "No active profile"
            return ProfileSwitchResult(
                success: false,
                previousProfile: nil,
                newProfile: profileName,
                error: .switchFailed("No active profile")
            )
        }

        logger.debug("🔄 Current profile: \(currentProfile.name), fileName: \(currentProfile.fileName)")

        guard let targetProfile = self.appState.profiles.first(where: { $0.name == profileName }) else {
            errorMessage = "Profile not found"
            return ProfileSwitchResult(
                success: false,
                previousProfile: currentProfile.name,
                newProfile: profileName,
                error: .notFound(profileName)
            )
        }

        logger.debug("🔄 Target profile: \(targetProfile.name), fileName: \(targetProfile.fileName)")

        // Validate target file exists and is valid JSON
        let targetPath = profileFileURL(named: targetProfile.fileName).path
        logger.debug("🔄 Target file path: \(targetPath)")

        guard self.fileManager.fileExists(atPath: targetPath) else {
            errorMessage = "Profile file not found"
            return ProfileSwitchResult(
                success: false,
                previousProfile: currentProfile.name,
                newProfile: profileName,
                error: .notFound("File: \(targetProfile.fileName)")
            )
        }

        guard validateJSON(at: targetPath) else {
            errorMessage = "Invalid JSON in target profile"
            return ProfileSwitchResult(
                success: false,
                previousProfile: currentProfile.name,
                newProfile: profileName,
                error: .invalidJSON(targetProfile.fileName)
            )
        }

        do {
            // Step 1: Save current active profile back to its own file
            // We construct the filename based on the profile NAME, not its current fileName (which is settings.json)
            let currentSettingsPath = profileFileURL(named: "settings.json").path
            let safeCurrentName = currentProfile.name.sanitizedFileName()
            let storageFileName = "\(safeCurrentName).json"
            let storagePath = profileFileURL(named: storageFileName).path

            logger.debug("🔄 Step 1: Save current profile")
            logger.debug("🔄   settings.json -> \(storageFileName)")
            logger.debug("🔄   currentSettingsPath: \(currentSettingsPath)")
            logger.debug("🔄   storagePath: \(storagePath)")

            // If a file already exists at storagePath (e.g. default.json), we overwrite it with current settings.json
            // because settings.json has the most up-to-date state of that profile.
            if self.fileManager.fileExists(atPath: storagePath) {
                logger.debug("🔄   Removing existing file at storagePath")
                try fileManager.removeItem(atPath: storagePath)
            }

            // Move settings.json -> [profile_name].json
            try fileManager.moveItem(atPath: currentSettingsPath, toPath: storagePath)
            logger.debug("✅ Moved settings.json -> \(storageFileName)")

            // Step 2: Make target profile active
            // Move [target_profile].json -> settings.json
            logger.debug("🔄 Step 2: Make target profile active")
            logger.debug("🔄   \(targetProfile.fileName) -> settings.json")

            if self.fileManager.fileExists(atPath: currentSettingsPath) {
                try fileManager.removeItem(atPath: currentSettingsPath)
            }
            try fileManager.moveItem(atPath: targetPath, toPath: currentSettingsPath)
            logger.debug("✅ Moved \(targetProfile.fileName) -> settings.json")

            // Step 3: Update state
            let previousName = appState.activeProfileName
            appState.activeProfileName = profileName

            // Update metadata filenames
            if let index = self.appState.profiles.firstIndex(where: { $0.name == currentProfile.name }) {
                self.appState.profiles[index].fileName = storageFileName
                self.appState.profiles[index].lastModified = Date()
                logger.debug("✅ Updated \(currentProfile.name).fileName = \(storageFileName)")
            }

            if let index = self.appState.profiles.firstIndex(where: { $0.name == profileName }) {
                self.appState.profiles[index].fileName = "settings.json"
                self.appState.profiles[index].lastModified = Date()
                logger.debug("✅ Updated \(profileName).fileName = settings.json")
            }

            saveState()

            // Play sound if enabled
            if appState.settings.playSound {
                NSSound(named: "Ping")?.play()
            }

            errorMessage = nil
            return ProfileSwitchResult(
                success: true,
                previousProfile: previousName,
                newProfile: profileName
            )

        } catch {
            errorMessage = "Switch failed: \(error.localizedDescription)"
            return ProfileSwitchResult(
                success: false,
                previousProfile: currentProfile.name,
                newProfile: profileName,
                error: .switchFailed(error.localizedDescription)
            )
        }
    }

    /// Create a new profile
    func createProfile(
        name: String,
        displayName: String? = nil,
        description: String? = nil,
        cloneFrom: String? = nil
    ) async throws {
        logger.debug("🔷 createProfile() called with name: \(name), displayName: \(displayName ?? "nil")")
        logger.debug("🔷 Current configPath: \(self.self.appState.configPath)")

        let sanitizedName = name.sanitizedFileName()
        logger.debug("🔷 Sanitized name: \(sanitizedName)")

        // Check if profile already exists
        guard !self.appState.profiles.contains(where: { $0.name == sanitizedName }) else {
            logger.error("❌ Profile already exists: \(sanitizedName)")
            throw ProfileError.alreadyExists(sanitizedName)
        }

        var profileContent: [String: Any] = [:]

        // Clone from existing profile if specified
        if let cloneFrom = cloneFrom,
           let sourceProfile = self.appState.profiles.first(where: { $0.name == cloneFrom }) {
            logger.debug("🔷 Cloning from: \(cloneFrom)")
            let sourcePath = profileFileURL(named: sourceProfile.fileName).path
            if let data = try? Data(contentsOf: URL(fileURLWithPath: sourcePath)),
               let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                profileContent = json
            }
        } else {
            // Use default Claude Code config
            logger.debug("🔷 Using default Claude config")
            profileContent = defaultClaudeConfig()
        }

        // Create profile file
        let fileName = "\(sanitizedName).json"
        let filePath = profileFileURL(named: fileName).path
        logger.debug("🔷 Writing profile to: \(filePath)")
        logger.debug("🔷 File exists at path: \(self.self.fileManager.fileExists(atPath: filePath))")

        let jsonData = try JSONSerialization.data(withJSONObject: profileContent, options: .prettyPrinted)
        try jsonData.write(to: URL(fileURLWithPath: filePath))
        logger.debug("✅ Profile file written successfully")

        // Create metadata
        let newProfile = ProfileMetadata.create(
            name: sanitizedName,
            displayName: displayName ?? name,
            description: description,
            colorHex: TacticalColors.profileColors.randomElement()?.toHex()
        )
        logger.debug("🔷 Created profile metadata: \(newProfile.name) -> \(newProfile.displayName)")

        self.appState.profiles.append(newProfile)
        logger.debug("🔷 Total profiles after append: \(self.self.appState.profiles.count)")

        saveState()
        logger.debug("✅ createProfile() completed")
    }

    /// Delete a profile
    func deleteProfile(named profileName: String) async throws {
        guard let profile = self.appState.profiles.first(where: { $0.name == profileName }) else {
            throw ProfileError.notFound(profileName)
        }

        // Prevent deleting active profile
        guard profileName != appState.activeProfileName else {
            throw ProfileError.deleteFailed("Cannot delete active profile")
        }

        let filePath = profileFileURL(named: profile.fileName).path

        // Delete file
        try fileManager.removeItem(atPath: filePath)

        // Remove from metadata
        self.appState.profiles.removeAll { $0.name == profileName }
        saveState()
    }

    /// Update profile metadata
    func updateProfile(_ profile: ProfileMetadata) throws {
        if let index = self.appState.profiles.firstIndex(where: { $0.id == profile.id }) {
            let oldProfile = self.appState.profiles[index]

            // If name (identifier) changed, we need to rename the file
            // But NOT if it's the active profile (settings.json), in that case we just update metadata
            if oldProfile.name != profile.name {
                let newFileName = "\(profile.name.sanitizedFileName()).json"

                // Check if target name already exists
                if self.appState.profiles.contains(where: { $0.name == profile.name && $0.id != profile.id }) {
                    throw ProfileError.alreadyExists(profile.name)
                }

                if !oldProfile.isActive {
                    let oldPath = profileFileURL(named: oldProfile.fileName).path
                    let newPath = profileFileURL(named: newFileName).path

                    try fileManager.moveItem(atPath: oldPath, toPath: newPath)

                    // Update filename in profile object
                    var updatedProfile = profile
                    updatedProfile.fileName = newFileName
                    self.appState.profiles[index] = updatedProfile
                } else {
                    // Active profile: just update metadata, file stays as settings.json
                    self.appState.profiles[index] = profile
                    // We also need to update activeProfileName if it changed
                    appState.activeProfileName = profile.name
                }
            } else {
                self.appState.profiles[index] = profile
            }

            saveState()
        }
    }

    /// Validate JSON file
    private func validateJSON(at path: String) -> Bool {
        guard let data = try? Data(contentsOf: URL(fileURLWithPath: path)) else {
            return false
        }

        do {
            _ = try JSONSerialization.jsonObject(with: data)
            return true
        } catch {
            return false
        }
    }

    /// Default Claude Code configuration
    private func defaultClaudeConfig() -> [String: Any] {
        return [
            "apiUrl": "https://api.anthropic.com",
            "maxTokens": 4096,
            "model": "claude-3-5-sonnet-20241022"
        ]
    }
}

// MARK: - BackupManager

/// Manages backup operations including automatic scheduling and file rotation
@MainActor
class BackupManager: ObservableObject {
    // MARK: - Properties

    private let fileManager = FileManager.default
    private var backupTimer: Timer?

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
        loadBackupMetadata()
    }

    deinit {
        // Timer cleanup must happen synchronously in deinit
        backupTimer?.invalidate()
        backupTimer = nil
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
    }

    /// Restore from a backup file
    func restoreFromBackup(at url: URL) async throws {
        // Validate backup file
        guard self.fileManager.fileExists(atPath: url.path) else {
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
        guard self.fileManager.fileExists(atPath: backupsDirectoryURL.path) else {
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
        stopBackupTimer()

        guard interval != .off else { return }

        scheduleNextBackup(interval: interval)
    }

    private func stopBackupTimer() {
        backupTimer?.invalidate()
        backupTimer = nil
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

                if self.fileManager.fileExists(atPath: metadataSource.path) {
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

    // MARK: - Private Methods - Backup Scheduling

    private func scheduleNextBackup(interval: BackupInterval) {
        guard let timeInterval = interval.timeInterval else { return }

        // Use Timer instead of BackgroundTasks for macOS compatibility
        backupTimer = Timer.scheduledTimer(withTimeInterval: timeInterval, repeats: true) { [weak self] _ in
            Task { @MainActor in
                do {
                    try await self?.performBackup()
                } catch {
                    print("Automatic backup failed: \(error)")
                }
            }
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

    // MARK: - Private Methods - Metadata

    private func setupBackupsDirectory() {
        let backupsPath = backupsDirectoryURL.path

        if !self.fileManager.fileExists(atPath: backupsPath) {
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

// MARK: - Color Extension
extension Color {
    /// Convert Color to hex string
    func toHex() -> String {
        #if os(macOS)
        let components = self.cgColor?.components ?? [0, 0, 0]
        let r = components[0]
        let g = components[1]
        let b = components[2]
        return String(format: "#%02X%02X%02X",
                      Int(r * 255),
                      Int(g * 255),
                      Int(b * 255))
        #else
        return "#000000"
        #endif
    }
}
