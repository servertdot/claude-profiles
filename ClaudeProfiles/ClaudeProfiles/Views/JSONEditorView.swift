//
//  JSONEditorView.swift
//  Claude Profiles
//
//  JSON configuration editor with validation
//  Design: Tactical Utilitarian / Sovereign Grid
//

import SwiftUI

struct EditorView: View {
    @ObservedObject var profileManager: ProfileManager
    @State private var selectedProfileName: String?
    @State private var jsonText: String = ""
    @State private var formattedJson: String = ""
    @State private var validationError: String?
    @State private var isValidJSON = true
    @State private var lineCount = 1
    @State private var showingSaveAlert = false
    @State private var showingRevertAlert = false
    @State private var lastSavedHash: String = ""

    var body: some View {
        VStack(spacing: 0) {
            // Toolbar
            editorToolbar

            // Editor content
            HSplitView {
                // Line numbers
                lineNumbersView

                // Text editor
                textEditorView
            }
        }
        .background(TacticalColors.canvasPrimary)
        .onChange(of: selectedProfileName) { _, newName in
            loadProfile(newName)
        }
        .onChange(of: jsonText) { _, newValue in
            validateJSON(newValue)
            updateLineCount()
        }
        .onAppear {
            // Load active profile by default
            if let activeName = profileManager.appState.activeProfileName {
                selectedProfileName = activeName
                loadProfile(activeName)
            }
        }
    }

    // MARK: - Toolbar

    private var editorToolbar: some View {
        HStack(spacing: 12) {
            // Profile selector
            HStack(spacing: 0) {
                Text("PROFILE")
                    .tacticalMicro()

                Menu {
                    ForEach(profileManager.appState.profiles, id: \.name) { profile in
                        Button {
                            selectedProfileName = profile.name
                        } label: {
                            HStack {
                                Circle()
                                    .fill(profile.color)
                                    .frame(width: 6, height: 6)
                                Text(profile.displayName)
                                if profile.name == selectedProfileName {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 6) {
                        if let profile = profileManager.appState.profiles.first(where: { $0.name == selectedProfileName }) {
                            Circle()
                                .fill(profile.color)
                                .frame(width: 6, height: 6)
                            Text(profile.displayName)
                                .font(TacticalTypography.Body.regular)
                        } else {
                            Text("Select profile...")
                                .font(TacticalTypography.Body.small)
                                .foregroundColor(TacticalColors.inkLight)
                        }
                        Image(systemName: "chevron.down")
                            .font(.system(size: 8))
                    }
                    .foregroundColor(TacticalColors.textPrimary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .frame(width: 200)
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
            }

            Spacer()

            // Validation status
            HStack(spacing: 8) {
                if isValidJSON {
                    TacticalStatusIndicator(status: .success, label: "VALID JSON")
                } else if let error = validationError {
                    TacticalStatusIndicator(status: .error, label: "INVALID")
                    Text(error)
                        .font(TacticalTypography.Body.small)
                        .foregroundColor(TacticalColors.statusError)
                }
            }

            Spacer()

            // Format button
            TacticalButton(title: "FORMAT", style: .secondary) {
                formatJSON()
            }
            .disabled(!isValidJSON)

            // Revert button
            TacticalButton(title: "REVERT", style: .secondary) {
                showingRevertAlert = true
            }
            .disabled(hasUnsavedChanges)

            // Save button
            TacticalButton(title: "SAVE", style: .primary) {
                saveChanges()
            }
            .disabled(!isValidJSON || !hasUnsavedChanges)
        }
        .padding(16)
        .background(TacticalColors.canvasSecondary)
        .border(width: 1, edges: [.bottom], color: TacticalColors.border)
    }

    // MARK: - Line Numbers

    private var lineNumbersView: some View {
        ScrollViewReader { proxy in
            ScrollView {
                Text(generateLineNumbers())
                    .font(TacticalTypography.Body.regular)
                    .foregroundColor(TacticalColors.inkLight)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .padding(.trailing, 12)
                    .padding(.vertical, 12)
            }
            .frame(width: 50)
            .background(TacticalColors.canvasDark)
            .border(width: 1, edges: [.trailing], color: TacticalColors.border)
        }
    }

    // MARK: - Text Editor

    private var textEditorView: some View {
        ZStack(alignment: .topLeading) {
            // Editor background
            TacticalColors.canvasPrimary

            // Text editor
            TextEditor(text: $jsonText)
                .font(TacticalTypography.Body.regular)
                .foregroundColor(TacticalColors.textPrimary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(12)
                .scrollContentBackground(.hidden)
                .background(TacticalColors.canvasPrimary)
                .disabled(selectedProfileName == nil)
        }
    }

    // MARK: - Helper Methods

    private var hasUnsavedChanges: Bool {
        jsonText.sha256() != lastSavedHash
    }

    private func loadProfile(_ profileName: String?) {
        guard let profileName = profileName,
              let profile = profileManager.appState.profiles.first(where: { $0.name == profileName }) else {
            jsonText = ""
            lastSavedHash = ""
            return
        }

        // Use ProfileManager's profileFileURL to correctly resolve the path
        // Active profiles (fileName = "settings.json") are in root config dir
        // Inactive profiles (fileName = "default.json", etc.) are in stored_profiles/
        let configPath = profileManager.profileFileURL(named: profile.fileName)

        guard let data = try? Data(contentsOf: configPath),
              let json = try? JSONSerialization.jsonObject(with: data),
              let jsonData = try? JSONSerialization.data(withJSONObject: json, options: [.prettyPrinted]),
              let jsonString = String(data: jsonData, encoding: .utf8) else {
            jsonText = "{\n  \n}"
            lastSavedHash = ""
            return
        }

        jsonText = jsonString
        lastSavedHash = jsonText.sha256()
        validateJSON(jsonText)
        updateLineCount()
    }

    private func validateJSON(_ text: String) {
        guard !text.isEmpty else {
            isValidJSON = false
            validationError = "Empty content"
            return
        }

        do {
            _ = try JSONSerialization.jsonObject(with: text.data(using: .utf8) ?? Data())
            isValidJSON = true
            validationError = nil
        } catch {
            isValidJSON = false
            validationError = parseJSONError(error)
        }
    }

    private func parseJSONError(_ error: Error) -> String {
        let errorString = error.localizedDescription
        // Extract line number if available
        if let range = errorString.range(of: "line \\d+", options: .regularExpression) {
            return "Error at \(errorString[range])"
        }
        return "Invalid JSON syntax"
    }

    private func formatJSON() {
        guard isValidJSON, let data = jsonText.data(using: .utf8) else { return }

        do {
            let json = try JSONSerialization.jsonObject(with: data, options: [.allowFragments])
            let formattedData = try JSONSerialization.data(withJSONObject: json, options: [.prettyPrinted])
            if let formattedString = String(data: formattedData, encoding: .utf8) {
                jsonText = formattedString
            }
        } catch {
            validationError = error.localizedDescription
        }
    }

    private func saveChanges() {
        guard isValidJSON,
              let profileName = selectedProfileName,
              let profile = profileManager.appState.profiles.first(where: { $0.name == profileName }) else {
            return
        }

        // Use ProfileManager's profileFileURL to correctly resolve the path
        let configPath = profileManager.profileFileURL(named: profile.fileName)

        do {
            try jsonText.write(to: configPath, atomically: true, encoding: .utf8)
            lastSavedHash = jsonText.sha256()

            // Update metadata timestamp
            var updatedProfile = profile
            updatedProfile.lastModified = Date()
            try profileManager.updateProfile(updatedProfile)

            showingSaveAlert = true
        } catch {
            validationError = "Failed to save: \(error.localizedDescription)"
        }
    }

    private func revertChanges() {
        loadProfile(selectedProfileName)
    }

    private func updateLineCount() {
        lineCount = jsonText.components(separatedBy: .newlines).count
    }

    private func generateLineNumbers() -> String {
        return (1...lineCount).map { "\($0)" }.joined(separator: "\n")
    }
}

// MARK: - String Hash Extension

extension String {
    func sha256() -> String {
        return self
    }
}

// MARK: - Save Alert

struct SaveAlert: ViewModifier {
    let isShowing: Binding<Bool>
    let message: String

    func body(content: Content) -> some View {
        content
            .alert("Changes Saved", isPresented: isShowing) {
                Button("OK") { }
            } message: {
                Text(message)
            }
    }
}

extension View {
    func saveAlert(isShowing: Binding<Bool>, message: String = "Profile updated successfully") -> some View {
        self.modifier(SaveAlert(isShowing: isShowing, message: message))
    }
}

// MARK: - Revert Confirmation Dialog

extension View {
    func revertConfirmation(isShowing: Binding<Bool>, action: @escaping () -> Void) -> some View {
        self.confirmationDialog(
            "Revert Changes",
            isPresented: isShowing,
            titleVisibility: .visible
        ) {
            Button("Revert", role: .destructive) {
                action()
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("Are you sure you want to revert to the last saved version? All unsaved changes will be lost.")
        }
    }
}

#Preview {
    EditorView(profileManager: ProfileManager())
        .frame(width: 900, height: 700)
}
