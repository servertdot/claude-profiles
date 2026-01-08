# Claude Profiles

**Tactical Utilitarian Design** – Native macOS app for managing Claude Code CLI configurations.

## Design Philosophy

This app follows the **Tactical Utilitarian / Sovereign Grid** design language:
- **High contrast** monochromatic with restrained Safety Orange accents
- **Classic serif headlines** paired with **technical monospace** body text
- **Visible grid lines** and sharp borders (border-radius: 0)
- **Wireframe aesthetic** with technical data displays
- **Editorial layout** with clear information hierarchy

## Project Structure

```
ClaudeProfiles/
├── ClaudeProfilesApp.swift       # App entry point
├── Info.plist                     # App metadata
├── Models/
│   └── Models.swift               # Core data models
├── Utils/
│   └── ProfileManager.swift       # State & file operations
├── Views/
│   ├── MainView.swift             # Main window with tabs
│   ├── MenuBarView.swift          # Menu bar interface
│   ├── JSONEditorView.swift       # JSON config editor
│   ├── SettingsView.swift         # App settings
│   ├── CreateProfileSheet.swift   # Profile creation/editing
│   └── ErrorHandling.swift        # Error dialogs & alerts
└── DesignSystem/
    ├── TacticalColors.swift       # Color palette
    ├── TacticalTypography.swift   # Typography system
    └── TacticalComponents.swift   # Reusable UI components
```

## Implementation Status

### ✅ Completed

- [x] **Design System** – Complete tactical utilitarian design system
  - Color palette (canvas, ink, accent colors)
  - Typography (serif headlines + monospace body)
  - UI components (buttons, cards, grids, inputs, status indicators)

- [x] **Core Models** – Data structures and state management
  - `ProfileMetadata` – Profile information
  - `AppState` – Main application state
  - `AppSettings` – User preferences
  - `FileState` – Persistent state tracking
  - Supporting enums and types

- [x] **ProfileManager** – File system operations
  - Load/save state from disk
  - Switch profiles (file rename mechanism)
  - Create new profiles
  - Delete profiles
  - JSON validation
  - Auto-discovery of existing configs

- [x] **Main Window UI** – Primary interface
  - Tab bar (Profiles, Editor, Settings)
  - List view and card view toggle
  - Search and sort functionality
  - Profile list with tactical styling
  - Active profile indicators

- [x] **Menu Bar Interface** – Compact view
  - Current profile display
  - Quick switch dropdown
  - Color indicators
  - Active profile highlighting
  - Recent profiles first option

- [x] **JSON Editor** – Direct config editing
  - Profile selector dropdown
  - Line numbers
  - Real-time JSON validation
  - Format/beautify functionality
  - Save/revert functionality
  - Visual error feedback

- [x] **Settings Window** – App preferences
  - Config directory selection with browser
  - Menu bar options (show name, color, recent)
  - Notification preferences
  - Backup settings (auto-backup interval)
  - Export/import backup functionality
  - About section

- [x] **Create Profile Sheet** – Profile management
  - Name input with auto-sanitization
  - Display name and description fields
  - Color picker grid
  - Clone from existing profile option
  - Real-time validation

- [x] **Edit Profile Sheet** – Profile editing
  - Update display name and description
  - Change color indicator
  - Save changes to metadata

- [x] **Error Handling** – Comprehensive error management
  - Error alerts with recovery suggestions
  - Safe mode for corrupted configs
  - Rollback on failed operations
  - User-friendly error messages
  - Toast notifications system

### 🚧 Remaining Tasks

- [ ] **Xcode Project Setup** – Build configuration
  - [ ] Create proper .xcodeproj structure
  - [ ] Configure build settings
  - [ ] Add entitlements (file system access)
  - [ ] Code signing configuration

- [ ] **Integration & Polish**
  - [ ] Connect toasts to profile switch operations
  - [ ] Add sound effects option
  - [ ] Implement auto-backup scheduler
  - [ ] Add keyboard shortcuts

## Color Palette Reference

```
Canvas (Background):
- Primary:   #F4F4F1 (Off-white paper)
- Secondary: #EFEFEF (Light grey)
- Dark:      #D9D9D9

Ink (Text & Lines):
- Primary:   #111111 (Deep black)
- Secondary: #0A0A0A (Very dark)
- Muted:     #333333
- Light:     #666666

Accent (Action):
- Primary:   #FF4D00 (Safety Orange)
- Secondary: #CC4422 (Rust)
```

## Building the Project

```bash
# Open in Xcode
open ClaudeProfiles.xcodeproj

# Or build from command line
xcodebuild -project ClaudeProfiles.xcodeproj -scheme ClaudeProfiles build
```

## Required Capabilities

- **File System Access** – Read/write to `~/.claude/` directory
- **App Sandbox** – Configure with file access entitlements
- **File Picker** – For config directory and backup import/export

## Roadmap

### Phase 1: Core Functionality ✅
- ✅ Design system
- ✅ Data models
- ✅ File operations
- ✅ Main UI
- ✅ Menu bar

### Phase 2: Enhanced Features ✅
- ✅ JSON editor
- ✅ Settings window
- ✅ Create/edit sheets
- ✅ Error handling

### Phase 3: Polish 🚧
- [ ] Xcode project setup
- [ ] Notifications integration
- [ ] Keyboard shortcuts
- [ ] Auto-backup scheduler

### Phase 4: Release
- [ ] Code signing
- [ ] Notarization
- [ ] App distribution
- [ ] Documentation

## Contributing

This is currently a personal project with plans for open-source release.

---

*Built with SwiftUI – Tactical Utilitarian Design Language*
