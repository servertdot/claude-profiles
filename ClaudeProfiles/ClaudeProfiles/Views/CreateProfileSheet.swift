//
//  CreateProfileSheet.swift
//  Claude Profiles
//
//  Profile creation and editing sheet
//  Design: Tactical Utilitarian / Sovereign Grid
//

import SwiftUI

struct CreateProfileSheet: View {
    @ObservedObject var profileManager: ProfileManager
    @Environment(\.dismiss) private var dismiss

    @State private var profileName: String = ""
    @State private var displayName: String = ""
    @State private var description: String = ""
    @State private var selectedColor: String = TacticalColors.profileColors[0].toHex()
    @State private var cloneFrom: String?
    @State private var validationError: String?
    @State private var isCreating = false

    private var isEditing: Bool { false }
    private var availableColors: [String] {
        TacticalColors.profileColors.map { $0.toHex() }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            sheetHeader

            // Form content
            ScrollView {
                formContent
            }

            // Actions
            actionBar
        }
        .frame(width: 500, height: 550)
        .background(TacticalColors.canvasPrimary)
        .onAppear {
            selectedColor = availableColors.randomElement() ?? availableColors[0]
        }
    }

    // MARK: - Header

    private var sheetHeader: some View {
        HStack(spacing: 0) {
            Text(isEditing ? "EDIT PROFILE" : "NEW PROFILE")
                .font(.system(size: 16, weight: .semibold, design: .serif))
                .foregroundColor(TacticalColors.textPrimary)

            Spacer()

            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 12))
                    .foregroundColor(TacticalColors.inkLight)
            }
            .buttonStyle(.plain)
        }
        .padding(16)
        .background(TacticalColors.canvasSecondary)
        .border(width: 1, edges: [.bottom], color: TacticalColors.border)
    }

    // MARK: - Form Content

    private var formContent: some View {
        VStack(spacing: 24) {
            // Name input
            formSection(
                label: "PROFILE_NAME",
                description: "Internal identifier (auto-generated from display name)",
                content: {
                    TextField("my-work-profile", text: $profileName)
                        .font(TacticalTypography.Body.regular)
                        .textFieldStyle(.plain)
                        .disabled(true)
                }
            )

            // Display name input
            formSection(
                label: "DISPLAY_NAME",
                description: "User-friendly name shown in the app",
                content: {
                    TextField("Work Profile", text: $displayName)
                        .font(TacticalTypography.Body.regular)
                        .textFieldStyle(.plain)
                        .onChange(of: displayName) { _, newValue in
                            profileName = newValue.sanitizedFileName()
                            validateName()
                        }
                }
            )

            // Description input
            formSection(
                label: "DESCRIPTION",
                description: "Optional notes about this profile",
                content: {
                    TextEditor(text: $description)
                        .font(TacticalTypography.Body.regular)
                        .frame(height: 80)
                        .scrollContentBackground(.hidden)
                }
            )

            // Color picker
            colorSection

            // Clone from (optional)
            cloneSection
        }
        .padding(20)
    }

    private func formSection<Content: View>(
        label: String,
        description: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label)
                .tacticalMicro()

            Text(description)
                .font(TacticalTypography.Body.small)
                .foregroundColor(TacticalColors.inkLight)

            content()
                .padding(10)
                .background(TacticalColors.canvasPrimary)
                .border(width: 1, edges: [.top, .bottom, .leading, .trailing], color: TacticalColors.border)
        }
    }

    // MARK: - Color Section

    private var colorSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("COLOR")
                .tacticalMicro()

            Text("Choose a color to identify this profile")
                .font(TacticalTypography.Body.small)
                .foregroundColor(TacticalColors.inkLight)

            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: 8),
                    GridItem(.flexible(), spacing: 8),
                    GridItem(.flexible(), spacing: 8),
                    GridItem(.flexible(), spacing: 8)
                ],
                spacing: 8
            ) {
                ForEach(availableColors, id: \.self) { colorHex in
                    colorButton(colorHex)
                }
            }
        }
    }

    private func colorButton(_ colorHex: String) -> some View {
        Button {
            selectedColor = colorHex
        } label: {
            ZStack {
                Rectangle()
                    .fill(Color(hex: colorHex) ?? .black)
                    .frame(height: 36)

                if selectedColor == colorHex {
                    Image(systemName: "checkmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white)
                }
            }
            .border(width: 2, edges: [.top, .bottom, .leading, .trailing], color: selectedColor == colorHex ? TacticalColors.inkPrimary : TacticalColors.border)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Clone Section

    private var cloneSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("CLONE_FROM")
                .tacticalMicro()

            Text("Optionally copy settings from an existing profile")
                .font(TacticalTypography.Body.small)
                .foregroundColor(TacticalColors.inkLight)

            HStack(spacing: 0) {
                // None option
                cloneButton(nil, title: "None (Blank)")

                if !profileManager.appState.profiles.isEmpty {
                    Rectangle()
                        .fill(TacticalColors.border)
                        .frame(width: 1)

                    Menu {
                        Button("None") {
                            cloneFrom = nil
                        }

                        ForEach(profileManager.appState.profiles, id: \.name) { profile in
                            Button {
                                cloneFrom = profile.name
                            } label: {
                                HStack {
                                    Circle()
                                        .fill(profile.color)
                                        .frame(width: 8, height: 8)
                                    Text(profile.displayName)
                                }
                            }
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Text(cloneFrom == nil ? "Select profile..." : (profileManager.appState.profiles.first { $0.name == cloneFrom }?.displayName ?? "Select..."))
                                .font(TacticalTypography.Body.regular)
                                .foregroundColor(cloneFrom == nil ? TacticalColors.inkLight : TacticalColors.textPrimary)
                            Image(systemName: "chevron.down")
                                .font(.system(size: 8))
                                .foregroundColor(TacticalColors.inkLight)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                    }
                    .menuStyle(.borderlessButton)
                    .menuIndicator(.hidden)
                }
            }
            .border(width: 1, edges: [.top, .bottom, .leading, .trailing], color: TacticalColors.border)
        }
    }

    private func cloneButton(_ profile: String?, title: String) -> some View {
        Button {
            cloneFrom = profile
        } label: {
            Text(title)
                .font(TacticalTypography.Body.regular)
                .foregroundColor(cloneFrom == nil ? TacticalColors.textPrimary : TacticalColors.inkLight)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
        }
        .buttonStyle(.plain)
        .background(cloneFrom == nil ? TacticalColors.canvasSecondary : TacticalColors.canvasPrimary)
        .border(width: 1, edges: [.top, .bottom, .leading, .trailing], color: TacticalColors.border)
    }

    // MARK: - Action Bar

    private var actionBar: some View {
        HStack(spacing: 12) {
            if let error = validationError {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 10))
                        .foregroundColor(TacticalColors.statusError)

                    Text(error)
                        .font(TacticalTypography.Body.small)
                        .foregroundColor(TacticalColors.statusError)
                }
            }

            Spacer()

            TacticalButton(title: "CANCEL", style: .text) {
                dismiss()
            }

            TacticalButton(
                title: "CREATE",
                style: .primary
            ) {
                Task {
                    await createProfile()
                }
            }
            .disabled(!isValid || isCreating)
        }
        .padding(16)
        .background(TacticalColors.canvasSecondary)
        .border(width: 1, edges: [.top], color: TacticalColors.border)
    }

    // MARK: - Validation

    private var isValid: Bool {
        !displayName.isEmpty &&
        !profileName.isEmpty &&
        validationError == nil
    }

    private func validateName() {
        validationError = nil

        // Check if display name is empty
        if displayName.isEmpty {
            validationError = "Display name is required"
            return
        }

        // Check if profile name already exists
        let sanitizedName = displayName.sanitizedFileName()
        if profileManager.appState.profiles.contains(where: { $0.name == sanitizedName }) {
            validationError = "Profile with this name already exists"
            return
        }

        // Check if name is too short
        if sanitizedName.count < 3 {
            validationError = "Name must be at least 3 characters"
            return
        }
    }

    // MARK: - Actions

    private func createProfile() async {
        isCreating = true
        defer { isCreating = false }

        do {
            try await profileManager.createProfile(
                name: displayName,
                displayName: displayName,
                description: description.isEmpty ? nil : description,
                cloneFrom: cloneFrom
            )

            dismiss()
        } catch {
            validationError = error.localizedDescription
        }
    }
}

// MARK: - Edit Profile Sheet (Future)

struct EditProfileSheet: View {
    let profile: ProfileMetadata
    @ObservedObject var profileManager: ProfileManager
    @Environment(\.dismiss) private var dismiss

    @State private var displayName: String
    @State private var profileName: String
    @State private var description: String
    @State private var selectedColor: String
    @State private var validationError: String?

    init(profile: ProfileMetadata, profileManager: ProfileManager) {
        self.profile = profile
        self.profileManager = profileManager
        _displayName = State(initialValue: profile.displayName)
        _profileName = State(initialValue: profile.name)
        _description = State(initialValue: profile.description ?? "")
        _selectedColor = State(initialValue: profile.colorHex)
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack(spacing: 0) {
                Text("EDIT PROFILE")
                    .font(.system(size: 16, weight: .semibold, design: .serif))
                    .foregroundColor(TacticalColors.textPrimary)

                Spacer()

                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 12))
                        .foregroundColor(TacticalColors.inkLight)
                }
                .buttonStyle(.plain)
            }
            .padding(16)
            .background(TacticalColors.canvasSecondary)
            .border(width: 1, edges: [.bottom], color: TacticalColors.border)

            // Form
            ScrollView {
                VStack(spacing: 24) {
                    formSection(
                        label: "DISPLAY_NAME",
                        description: "User-friendly name shown in the app",
                        content: {
                            TextField("", text: $displayName)
                                .font(TacticalTypography.Body.regular)
                                .textFieldStyle(.plain)
                                .onChange(of: displayName) { _, newValue in
                                    // Auto-update internal name only if it hasn't been manually edited heavily
                                    // or just simple sanitization. For simplicity, we won't auto-update internal name in edit mode
                                    // unless we want to force them to match. Let's keep them separate in edit mode,
                                    // or allow editing both.
                                    validate()
                                }
                        }
                    )

                    formSection(
                        label: "PROFILE_NAME",
                        description: "Internal identifier (filename)",
                        content: {
                            TextField("", text: $profileName)
                                .font(TacticalTypography.Body.regular)
                                .textFieldStyle(.plain)
                                .onChange(of: profileName) { _, _ in
                                    validate()
                                }
                        }
                    )

                    formSection(
                        label: "DESCRIPTION",
                        description: "Optional notes about this profile",
                        content: {
                            TextEditor(text: $description)
                                .font(TacticalTypography.Body.regular)
                                .frame(height: 80)
                                .scrollContentBackground(.hidden)
                        }
                    )

                    colorSection
                }
                .padding(20)
            }

            // Actions
            HStack(spacing: 12) {
                if let error = validationError {
                    HStack(spacing: 6) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 10))
                            .foregroundColor(TacticalColors.statusError)

                        Text(error)
                            .font(TacticalTypography.Body.small)
                            .foregroundColor(TacticalColors.statusError)
                    }
                }

                Spacer()

                TacticalButton(title: "CANCEL", style: .text) {
                    dismiss()
                }

                TacticalButton(title: "SAVE", style: .primary) {
                    saveChanges()
                }
                .disabled(displayName.isEmpty || profileName.isEmpty || validationError != nil)
            }
            .padding(16)
            .background(TacticalColors.canvasSecondary)
            .border(width: 1, edges: [.top], color: TacticalColors.border)
        }
        .frame(width: 500, height: 600)
        .background(TacticalColors.canvasPrimary)
    }

    private func formSection<Content: View>(
        label: String,
        description: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label)
                .tacticalMicro()

            Text(description)
                .font(TacticalTypography.Body.small)
                .foregroundColor(TacticalColors.inkLight)

            content()
                .padding(10)
                .background(TacticalColors.canvasPrimary)
                .border(width: 1, edges: [.top, .bottom, .leading, .trailing], color: TacticalColors.border)
        }
    }

    private var colorSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("COLOR")
                .tacticalMicro()

            Text("Choose a color to identify this profile")
                .font(TacticalTypography.Body.small)
                .foregroundColor(TacticalColors.inkLight)

            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: 8),
                    GridItem(.flexible(), spacing: 8),
                    GridItem(.flexible(), spacing: 8),
                    GridItem(.flexible(), spacing: 8)
                ],
                spacing: 8
            ) {
                ForEach(TacticalColors.profileColors.map { $0.toHex() }, id: \.self) { colorHex in
                    Button {
                        selectedColor = colorHex
                    } label: {
                        ZStack {
                            Rectangle()
                                .fill(Color(hex: colorHex) ?? .black)
                                .frame(height: 36)

                            if selectedColor == colorHex {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(.white)
                            }
                        }
                        .border(width: 2, edges: [.top, .bottom, .leading, .trailing], color: selectedColor == colorHex ? TacticalColors.inkPrimary : TacticalColors.border)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func validate() {
        validationError = nil
        let sanitized = profileName.sanitizedFileName()

        if sanitized.isEmpty {
            validationError = "Profile name cannot be empty"
            return
        }

        // Check for duplicates (excluding self)
        if profileManager.appState.profiles.contains(where: { $0.name == sanitized && $0.id != profile.id }) {
            validationError = "Profile name already exists"
        }
    }

    private func saveChanges() {
        var updatedProfile = profile
        updatedProfile.displayName = displayName
        updatedProfile.name = profileName.sanitizedFileName()
        updatedProfile.description = description.isEmpty ? nil : description
        updatedProfile.colorHex = selectedColor

        do {
            try profileManager.updateProfile(updatedProfile)
            dismiss()
        } catch {
            validationError = error.localizedDescription
        }
    }
}

#Preview {
    CreateProfileSheet(profileManager: ProfileManager())
}
