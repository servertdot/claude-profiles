//
//  MainView.swift
//  Claude Profiles
//
//  Main application window
//  Design: Tactical Utilitarian / Sovereign Grid
//

import SwiftUI

struct MainView: View {
    @StateObject private var profileManager = ProfileManager()
    @State private var selectedTab: AppTab = .profiles
    @State private var searchText = ""
    @State private var selectedProfile: ProfileMetadata?

    enum AppTab: String, CaseIterable {
        case profiles = "PROFILES"
        case editor = "EDITOR"
        case settings = "SETTINGS"
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            header

            // Tab bar
            tabBar

            // Content
            Group {
                switch selectedTab {
                case .profiles:
                    ProfilesView(
                        profileManager: profileManager,
                        searchText: $searchText,
                        selectedProfile: $selectedProfile
                    )
                case .editor:
                    EditorView(profileManager: profileManager)
                case .settings:
                    SettingsView(profileManager: profileManager)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(TacticalColors.canvasPrimary)
        .frame(minWidth: 800, minHeight: 600)
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 0) {
            // App title with serif font
            Text("CLAUDE PROFILES")
                .font(.system(size: 14, weight: .regular, design: .serif))
                .foregroundColor(TacticalColors.textPrimary)
                .tracking(1)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)

            Spacer()

            // Status indicator
            if let activeProfile = profileManager.appState.activeProfile {
                HStack(spacing: 6) {
                    Text("ACTIVE")
                        .tacticalMicro()
                    TacticalStatusIndicator(status: .active, label: activeProfile.displayName)
                }
                .padding(.trailing, 16)
            }
        }
        .background(TacticalColors.canvasSecondary)
        .border(width: 1, edges: [.bottom], color: TacticalColors.border)
    }

    // MARK: - Tab Bar

    private var tabBar: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases, id: \.self) { tab in
                Button {
                    selectedTab = tab
                } label: {
                    Text(tab.rawValue)
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundColor(selectedTab == tab ? TacticalColors.textPrimary : TacticalColors.inkLight)
                        .frame(maxWidth: .infinity)
                        .frame(height: 28)
                        .background(selectedTab == tab ? TacticalColors.canvasPrimary : TacticalColors.canvasSecondary)
                }
                .buttonStyle(.plain)

                if tab != AppTab.allCases.last {
                    Rectangle()
                        .fill(TacticalColors.border)
                        .frame(width: 1)
                }
            }
        }
        .frame(height: 28)
        .border(width: 1, edges: [.bottom], color: TacticalColors.border)
    }
}

// MARK: - Profiles View

struct ProfilesView: View {
    @ObservedObject var profileManager: ProfileManager
    @Binding var searchText: String
    @Binding var selectedProfile: ProfileMetadata?
    @State private var showingCreateSheet = false
    @State private var showingEditSheet = false
    @State private var showingDeleteAlert = false

    var filteredProfiles: [ProfileMetadata] {
        let profiles = profileManager.appState.profiles
        if searchText.isEmpty {
            return profiles
        }
        return profiles.filter { profile in
            profile.displayName.localizedCaseInsensitiveContains(searchText) ||
            profile.description?.localizedCaseInsensitiveContains(searchText) == true
        }
    }

    var sortedProfiles: [ProfileMetadata] {
        switch profileManager.appState.settings.sortOption {
        case .name:
            return filteredProfiles.sorted { $0.displayName < $1.displayName }
        case .lastModified:
            return filteredProfiles.sorted { $0.lastModified > $1.lastModified }
        case .createdDate:
            return filteredProfiles.sorted { $0.createdAt > $1.createdAt }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Toolbar
            toolbar

            // Content
            ScrollView {
                if profileManager.appState.settings.viewMode == .list {
                    listView
                } else {
                    cardView
                }
            }
        }
        .sheet(isPresented: $showingCreateSheet) {
            CreateProfileSheet(profileManager: profileManager)
        }
        .sheet(isPresented: $showingEditSheet) {
            if let profile = selectedProfile {
                EditProfileSheet(profile: profile, profileManager: profileManager)
            }
        }
        .alert("Delete Profile?", isPresented: $showingDeleteAlert, presenting: selectedProfile) { profile in
            Button("Delete", role: .destructive) {
                Task {
                    try? await profileManager.deleteProfile(named: profile.name)
                    selectedProfile = nil
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: { profile in
            Text("Are you sure you want to delete '\(profile.displayName)'? This action cannot be undone.")
        }
    }

    private var toolbar: some View {
        HStack(spacing: 12) {
            // Search
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 10))
                    .foregroundColor(TacticalColors.inkLight)

                TextField("Search profiles...", text: $searchText)
                    .font(TacticalTypography.Body.regular)
                    .textFieldStyle(.plain)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(TacticalColors.canvasPrimary)
            .border(width: 1, edges: [.top, .bottom, .leading, .trailing], color: TacticalColors.border)
            .frame(width: 240)

            Spacer()

            // View mode toggle
            HStack(spacing: 0) {
                ForEach(ViewMode.allCases, id: \.self) { mode in
                    Button {
                        var settings = profileManager.appState.settings
                        settings.viewMode = mode
                        profileManager.updateSettings(settings)
                    } label: {
                        Image(systemName: mode.icon)
                            .font(.system(size: 10))
                            .foregroundColor(profileManager.appState.settings.viewMode == mode ? TacticalColors.textPrimary : TacticalColors.inkLight)
                            .frame(width: 32, height: 28)
                            .background(profileManager.appState.settings.viewMode == mode ? TacticalColors.canvasPrimary : TacticalColors.canvasSecondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .border(width: 1, edges: [.top, .bottom, .leading, .trailing], color: TacticalColors.border)

            // Sort
            Menu {
                ForEach(SortOption.allCases, id: \.self) { option in
                    Button {
                        var settings = profileManager.appState.settings
                        settings.sortOption = option
                        profileManager.updateSettings(settings)
                    } label: {
                        HStack {
                            Text(option.displayName)
                            if profileManager.appState.settings.sortOption == option {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Text("SORT")
                        .tacticalMicro()
                    Image(systemName: "chevron.down")
                        .font(.system(size: 8))
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(TacticalColors.canvasPrimary)
                .border(width: 1, edges: [.top, .bottom, .leading, .trailing], color: TacticalColors.border)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)

            // Create profile
            TacticalButton(
                title: "NEW PROFILE",
                style: .primary
            ) {
                showingCreateSheet = true
            }
        }
        .padding(16)
        .background(TacticalColors.canvasSecondary)
        .border(width: 1, edges: [.bottom], color: TacticalColors.border)
    }

    // MARK: - List View

    private var listView: some View {
        VStack(spacing: 0) {
            ForEach(sortedProfiles) { profile in
                ProfileListRow(
                    profile: profile,
                    isActive: profile.name == profileManager.appState.activeProfileName,
                    isSelected: selectedProfile?.id == profile.id,
                    onSelect: { selectedProfile = profile },
                    onSwitch: {
                        Task {
                            _ = await profileManager.switchProfile(to: profile.name)
                        }
                    },
                    onEdit: {
                        selectedProfile = profile
                        showingEditSheet = true
                    },
                    onDelete: {
                        selectedProfile = profile
                        showingDeleteAlert = true
                    }
                )
            }
        }
        .padding(16)
    }

    // MARK: - Card View

    private var cardView: some View {
        LazyVGrid(
            columns: [
                GridItem(.flexible(), spacing: 12),
                GridItem(.flexible(), spacing: 12)
            ],
            spacing: 16
        ) {
            ForEach(sortedProfiles) { profile in
                ProfileCard(
                    profile: profile,
                    isActive: profile.name == profileManager.appState.activeProfileName,
                    onSwitch: {
                        Task {
                            _ = await profileManager.switchProfile(to: profile.name)
                        }
                    },
                    onEdit: {
                        selectedProfile = profile
                        showingEditSheet = true
                    },
                    onDelete: {
                        selectedProfile = profile
                        showingDeleteAlert = true
                    }
                )
            }
        }
        .padding(16)
    }
}

// MARK: - Profile List Row

struct ProfileListRow: View {
    let profile: ProfileMetadata
    let isActive: Bool
    let isSelected: Bool
    let onSelect: () -> Void
    let onSwitch: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void

    var body: some View {
        Button {
            onSelect()
        } label: {
            HStack(spacing: 0) {
                // Active indicator column
                Rectangle()
                    .fill(isActive ? TacticalColors.accentPrimary : Color.clear)
                    .frame(width: 3)

                // Color indicator
                Rectangle()
                    .fill(profile.color)
                    .frame(width: 6)

                // Content
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text(profile.displayName)
                            .font(.system(size: 13, weight: .medium, design: .default))
                            .foregroundColor(TacticalColors.textPrimary)

                        if isActive {
                            Text("ACTIVE")
                                .tacticalMicro()
                        }

                        Spacer()

                        Text(profile.lastModifiedText)
                            .tacticalMicro()
                    }

                    if let description = profile.description {
                        Text(description)
                            .font(TacticalTypography.Body.small)
                            .foregroundColor(TacticalColors.textSecondary)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)

                // Actions
                if isSelected {
                    HStack(spacing: 8) {
                        TacticalButton(title: "SWITCH", style: .secondary, action: onSwitch)
                            .disabled(isActive) // Disable switch if already active

                        Button {
                            onEdit()
                        } label: {
                            Image(systemName: "pencil")
                                .font(.system(size: 12))
                                .foregroundColor(TacticalColors.textPrimary)
                                .frame(width: 28, height: 28)
                                .background(TacticalColors.canvasSecondary)
                                .border(TacticalColors.border, width: 1)
                        }
                        .buttonStyle(.plain)

                        Button {
                            onDelete()
                        } label: {
                            Image(systemName: "trash")
                                .font(.system(size: 12))
                                .foregroundColor(TacticalColors.statusError)
                                .frame(width: 28, height: 28)
                                .background(TacticalColors.canvasSecondary)
                                .border(TacticalColors.border, width: 1)
                        }
                        .buttonStyle(.plain)
                        .disabled(isActive) // Cannot delete active profile
                    }
                    .padding(.trailing, 12)
                }
            }
            .background(isSelected ? TacticalColors.canvasSecondary : TacticalColors.canvasPrimary)
            .border(width: 1, edges: [.top, .bottom, .trailing], color: TacticalColors.border)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Profile Card

struct ProfileCard: View {
    let profile: ProfileMetadata
    let isActive: Bool
    let onSwitch: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            HStack(spacing: 8) {
                if isActive {
                    Text("ACTIVE")
                        .tacticalMicro()
                }

                Spacer()

                Circle()
                    .fill(profile.color)
                    .frame(width: 8, height: 8)
            }
            .padding(12)
            .background(TacticalColors.canvasSecondary)
            .border(width: 1, edges: [.bottom], color: TacticalColors.border)

            // Content
            VStack(alignment: .leading, spacing: 12) {
                Text(profile.displayName)
                    .font(.system(size: 16, weight: .medium, design: .serif))
                    .foregroundColor(TacticalColors.textPrimary)

                if let description = profile.description {
                    Text(description)
                        .font(TacticalTypography.Body.regular)
                        .foregroundColor(TacticalColors.textSecondary)
                }

                // Technical details
                TacticalGridRow("MODIFIED", profile.lastModifiedText)
                TacticalGridRow("FILENAME", profile.fileName)
            }
            .padding(12)

            // Actions
            HStack(spacing: 8) {
                TacticalButton(title: "SWITCH", style: .primary, action: onSwitch)
                    .disabled(isActive)

                TacticalButton(title: "EDIT", style: .secondary, action: onEdit)

                Spacer()

                Button {
                    onDelete()
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 12))
                        .foregroundColor(TacticalColors.statusError)
                        .frame(width: 28, height: 28)
                        .background(TacticalColors.canvasSecondary)
                        .border(TacticalColors.border, width: 1)
                }
                .buttonStyle(.plain)
                .disabled(isActive)
            }
            .padding(12)
            .background(TacticalColors.canvasSecondary)
            .border(width: 1, edges: [.top], color: TacticalColors.border)
        }
        .background(TacticalColors.canvasPrimary)
        .border(width: 1, edges: [.top, .bottom, .leading, .trailing], color: TacticalColors.border)
    }
}

#Preview {
    MainView()
        .frame(width: 900, height: 700)
}
