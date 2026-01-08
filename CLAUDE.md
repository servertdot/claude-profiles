# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Claude Profiles is a native macOS application for managing Claude Code CLI configurations. It features a "Tactical Utilitarian / Sovereign Grid" design aesthetic (monochromatic, serif headlines, monospace body, high contrast).

## Architecture

- **Platform**: macOS (AppKit/SwiftUI)
- **Language**: Swift 5.0+
- **Entry Point**: `ClaudeProfilesApp.swift`
- **Core State**: Managed by `ProfileManager.swift` (`ObservableObject`), holding `AppState`.
- **UI Structure**:
    - `MainView.swift`: Root view managing tabs (Profiles, Editor, Settings).
    - `Views/`: Functional screens (Settings, Editor, etc.).
    - `DesignSystem/`: Reusable styling components (`TacticalButton`, `TacticalColors`, etc.).
- **Data Persistence**:
    - Uses `FileManager` to read/write JSON configs in `~/.claude/` (or user-selected dir).
    - `settings.json` represents the **active** profile.
    - Other profiles are stored in `.claude-profiles/stored_profiles/`.
    - Metadata and app state stored in `.claude-profiles/metadata.json` and `.claude-profiles/state.json`.

## Build & Run

### Build Commands

The project uses `xcodebuild`. Run these commands from the `ClaudeProfiles/` directory:

- **Build (Debug)**:
    ```bash
    ./build.sh
    # OR directly:
    xcodebuild -project ClaudeProfiles.xcodeproj -scheme ClaudeProfiles -configuration Debug build
    ```

- **Open in Xcode**:
    ```bash
    open ClaudeProfiles.xcodeproj
    ```

### Running

The built application is located at:
`./build/Build/Products/Debug/ClaudeProfiles.app`

Launch it via:
```bash
open ./build/Build/Products/Debug/ClaudeProfiles.app
```

## Key Components

- **ProfileManager**: Handles all logic for switching, creating, and deleting profiles. It manages the delicate state of renaming files to swap the active `settings.json` with stored profiles.
- **Models**:
    - `ProfileMetadata`: Tracks profile name, display name, colors, and file paths.
    - `AppSettings`: User preferences (e.g., sort order, notifications).
- **Design System**: Always use `TacticalColors`, `TacticalTypography`, and `TacticalComponents` (like `TacticalButton`, `TacticalInput`) instead of raw SwiftUI views to maintain the visual identity.

## Development Notes

- **File System Access**: The app requires Sandbox entitlements to access the user's configuration directory.
- **Safety**: When editing `ProfileManager.swift`, be extremely careful with file operations to avoid data loss, especially during profile switching (renaming `settings.json`).
- **Styling**: New views should strictly adhere to the Tactical Utilitarian design (high contrast, borders, no corner radius).
