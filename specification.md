# Claude Profiles - Technical Specification

## Overview
A native macOS application for managing and switching between multiple Claude Code CLI configurations. The app provides an intuitive interface to create, manage, and quickly switch between config profiles with different API keys, URLs, and settings.

**App Name:** Claude Profiles
**Platform:** macOS (native)
**Tech Stack:** SwiftUI
**Target Audience:** Personal use → Future: Open Source

---

## Core Functionality

### Primary Use Case
Users who need to switch between different Claude Code CLI configurations (e.g., different API keys, API URLs, or other settings) without manually renaming files.

### Core Mechanism
Config switching works via file renaming:
- Active config: Always named `settings.json`
- Inactive configs: Stored with unique profile names (e.g., `work-profile.json`, `personal.json`)
- On switch: Current `settings.json` → previous profile name, Selected profile → `settings.json`

---

## Architecture

### Storage Strategy

#### Config Directory Structure
```
~/.claude/
├── settings.json              # Active config (always exists)
├── work-profile.json          # Inactive profile
├── personal.json              # Inactive profile
├── .claude-profiles/          # App metadata directory
│   ├── metadata.json          # App state & profile metadata
│   └── state.json             # Current active profile tracker
```

**Key Points:**
- User can specify custom config path (default: `~/.claude/settings.json`)
- All profile files stored in same directory as `settings.json`
- App metadata stored in hidden `.claude-profiles/` subdirectory

#### Metadata Structure

**`state.json`** - Tracks active profile
```json
{
  "activeProfile": "work-profile",
  "lastModified": "2026-01-08T10:30:00Z",
  "configPath": "/Users/user/.claude"
}
```

**`metadata.json`** - Profile information
```json
{
  "profiles": [
    {
      "name": "default",
      "displayName": "Default",
      "description": "Main configuration",
      "color": "#007AFF",
      "createdAt": "2026-01-08T10:00:00Z",
      "lastModified": "2026-01-08T10:30:00Z",
      "fileName": "settings.json"
    },
    {
      "name": "work-profile",
      "displayName": "Work",
      "description": "Work API configuration",
      "color": "#FF9500",
      "createdAt": "2026-01-08T09:00:00Z",
      "lastModified": "2026-01-08T10:15:00Z",
      "fileName": "work-profile.json"
    }
  ]
}
```

### Active Profile Detection
**Dual mechanism for reliability:**
1. **Primary:** Check `state.json` for `activeProfile` field
2. **Fallback:** Scan directory for `settings.json` and match to metadata

On app launch:
- Load `state.json` → identify active profile
- Validate `settings.json` exists and is valid JSON
- If mismatch detected, reconcile using metadata + file system scan

---

## Features

### 1. Profile Management

#### Create Profile
- **From scratch:** Empty template with default Claude Code settings
- **Clone existing:** Copy settings from current or another profile
- **Required fields:** Name (unique), Display name
- **Optional:** Description, Color label

#### Edit Profile
- Rename (display name only, internal name stays)
- Edit description
- Change color label
- **Direct JSON editing:** Built-in JSON editor with validation
- Delete profile (with confirmation, prevents deleting active profile)

#### Import/Export
- **Import:** Load config from any `.json` file
- **Export:** Save profile to custom location
- **Backup:** Export all profiles as zip
- **Restore:** Import from backup zip

### 2. Config Switching

#### Switch Flow
1. User selects profile in UI
2. App validates target profile exists and is valid JSON
3. **File rename operation:**
   - Current `settings.json` → `{old-profile-name}.json`
   - Target `{new-profile-name}.json` → `settings.json`
4. Update `state.json` with new active profile
5. Show success notification
6. Menu bar updates to reflect current profile

#### Error Handling
- **Invalid JSON in target:** Show error, prevent switch
- **File operation failure:** Rollback and show error
- **Missing target file:** Refresh profile list, show warning
- **Settings.json doesn't exist on launch:**
  - Option A: Auto-create with Claude Code defaults
  - Option B: Prompt user to select existing config or create new

### 3. User Interface

#### Menu Bar (Compact View)

**Icon:**
- Claude-like icon
- Shows current profile name (abbreviated to 8-10 chars if long)
- Color indicator matching profile color

**Dropdown Menu:**
```
┌─────────────────────────────┐
│  👤 Work                    │ ← Current profile indicator
│  ─────────────────────────  │
│  Default                    │
│  Personal                   │
│  Testing                    │
│  ─────────────────────────  │
│  Open Claude Profiles...    │
│  Settings...                │
│  Quit                       │
└─────────────────────────────┘
```

**Features:**
- Click profile name to switch
- Visual indicator (●) for active profile
- Color-coded dots matching profile colors
- Show last used profiles at top (optional, in settings)

#### Main Window

**Tab 1: Profiles**
- **View toggle:** List view / Card view
- **Search bar:** Filter profiles by name/description
- **Sort options:** Name, Last modified, Created date

**List View:**
```
┌─────────────────────────────────────────┐
│  🔍 Search profiles...          [⚙️]    │
│  [List] [Card]  ↓ Sort: Last modified   │
│  ─────────────────────────────────────  │
│  ● Default                  #007AFF     │
│     Main configuration                   │
│     Modified: 2 hours ago                │
│  ─────────────────────────────────────  │
│     Work                     #FF9500     │
│     Work API configuration               │
│     Modified: 1 day ago                  │
│  ─────────────────────────────────────  │
│     Personal                 #34C759     │
│     Personal API key                     │
│     Modified: 3 days ago                 │
└─────────────────────────────────────────┘
```

**Card View:**
```
┌─────────────────────────────────────────┐
│  🔍 Search profiles...          [⚙️]    │
│  [List] [Card]  ↓ Sort: Last modified   │
│                                          │
│  ┌───────────────────────────────────┐  │
│  │ ● Default              #007AFF     │  │
│  │                                   │  │
│  │ Main configuration                │  │
│  │                                   │  │
│  │ API: api.anthropic.com            │  │
│  │ Modified: 2 hours ago             │  │
│  │                    [Edit] [Switch]│  │
│  └───────────────────────────────────┘  │
│  ┌───────────────────────────────────┐  │
│  │   Work                 #FF9500     │  │
│  │                                   │  │
│  │ Work API configuration            │  │
│  │                                   │  │
│  │ API: api.work.example.com         │  │
│  │ Modified: 1 day ago               │  │
│  │                    [Edit] [Switch]│  │
│  └───────────────────────────────────┘  │
└─────────────────────────────────────────┘
```

**Actions:**
- Click profile to select
- Double-click or "Switch" button to activate
- Right-click for context menu (Edit, Delete, Export, Duplicate)

**Tab 2: JSON Editor**
- Syntax-highlighted JSON editor
- Real-time validation
- Format/beautify button
- Shows current profile being edited
- Save/Revert buttons

**Tab 3: Settings**
```
┌─────────────────────────────────────────┐
│  Settings                               │
│  ─────────────────────────────────────  │
│                                          │
│  Config Directory                       │
│  ┌─────────────────────────────────┐    │
│  │ ~/.claude/               [Browse]│    │
│  └─────────────────────────────────┘    │
│                                          │
│  Menu Bar Options                        │
│  ☑ Show profile name in menu bar        │
│  ☑ Show color indicator                 │
│  ☑ Show last used profiles first        │
│  Max recent profiles: [5]               │
│                                          │
│  Notifications                           │
│  ☑ Show notification on switch          │
│  ☑ Play sound on switch                 │
│                                          │
│  Backup                                  │
│  Auto-backup interval: [Daily ▾]        │
│  [Backup All Profiles Now]              │
│  [Restore from Backup...]               │
│                                          │
│  About                                   │
│  Version: 1.0.0                          │
│  [Check for Updates]                    │
│  [View on GitHub]                       │
└─────────────────────────────────────────┘
```

### 4. Smart Features

#### Automatic Detection
- Detects if `settings.json` is manually edited outside app
- Offers to update profile metadata or create new profile
- Detects new `.json` files in config directory
- Prompts to import as new profile

#### Safe Mode
If `settings.json` is corrupted:
- Show error with details
- Offer to:
  - Restore from last known good backup
  - Create new default config
  - Select different profile to activate
- Keep corrupted file as `{name}-corrupted-{timestamp}.json`

#### Validation
- JSON syntax validation before switch
- Schema validation (optional, against Claude Code config schema)
- Warning if unknown fields detected
- Prevent deletion of active profile

---

## Technical Specifications

### File System Operations

#### Switch Profile Operation
```swift
func switchProfile(to profileName: String) throws {
    // 1. Load current state
    let state = loadState()
    let currentProfile = state.activeProfile

    // 2. Validate target exists
    guard profileExists(profileName) else {
        throw ProfileError.notFound
    }

    // 3. Validate target JSON
    guard validateJSON(at: profileFileName(profileName)) else {
        throw ProfileError.invalidJSON
    }

    // 4. Rename current settings.json to old profile name
    let oldPath = configPath + "settings.json"
    let newPath = configPath + profileFileName(currentProfile)

    try FileManager.default.moveItem(atPath: oldPath, toPath: newPath)

    // 5. Rename target profile to settings.json
    let targetPath = configPath + profileFileName(profileName)
    try FileManager.default.moveItem(atPath: targetPath, toPath: oldPath)

    // 6. Update state
    state.activeProfile = profileName
    state.lastModified = Date()
    saveState(state)

    // 7. Update metadata timestamps
    updateMetadata(profileName)
}
```

#### Profile Creation
```swift
func createProfile(name: String, cloneFrom: String? = nil) throws {
    // 1. Validate name is unique
    guard !profileExists(name) else {
        throw ProfileError.alreadyExists
    }

    // 2. Generate content
    let content: [String: Any]
    if let cloneFrom = cloneFrom {
        content = loadProfileJSON(cloneFrom)
    } else {
        content = defaultClaudeConfig()
    }

    // 3. Write file
    let fileName = profileFileName(name)
    let filePath = configPath + fileName
    try writeJSON(content, to: filePath)

    // 4. Update metadata
    addProfileMetadata(name: name, displayName: name)
}
```

### State Management

#### App State
```swift
struct AppState: Codable {
    var configPath: String
    var activeProfile: String
    var profiles: [ProfileMetadata]
    var settings: AppSettings
    var lastBackupDate: Date?
}

struct ProfileMetadata: Codable, Identifiable {
    var id: UUID
    var name: String              // Internal unique name
    var displayName: String        // User-friendly name
    var description: String?
    var color: HexColor
    var createdAt: Date
    var lastModified: Date
    var fileName: String           // Actual filename
}

struct AppSettings: Codable {
    var configDirectory: String
    var showProfileNameInMenuBar: Bool
    var showColorIndicator: Bool
    var showRecentFirst: Bool
    var maxRecentProfiles: Int
    var showNotifications: Bool
    var playSound: Bool
    var autoBackupInterval: BackupInterval
    var viewMode: ViewMode
    var sortOption: SortOption
}

enum BackupInterval: String, CaseIterable, Codable {
    case off, hourly, daily, weekly
}

enum ViewMode: String, CaseIterable, Codable {
    case list, card
}

enum SortOption: String, CaseIterable, Codable {
    case name, lastModified, createdDate
}
```

### UI Components (SwiftUI)

#### Main App Structure
```swift
@main
struct ClaudeProfilesApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var stateManager = StateManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(stateManager)
        }
        .windowStyle(.hiddenTitleBar)

        MenuBarExtra("Claude Profiles", systemImage: "person.crop.circle") {
            MenuBarView()
                .environmentObject(stateManager)
        }
    }
}
```

#### Profile List View
```swift
struct ProfileListView: View {
    @EnvironmentObject var stateManager: StateManager
    @State private var searchText = ""
    @State private var selectedProfile: ProfileMetadata?

    var filteredProfiles: [ProfileMetadata] {
        stateManager.profiles.filter { profile in
            searchText.isEmpty ||
            profile.displayName.localizedCaseInsensitiveContains(searchText) ||
            profile.description?.localizedCaseInsensitiveContains(searchText) == true
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            SearchBar(text: $searchText)

            Picker("", selection: $stateManager.viewMode) {
                Text("List").tag(ViewMode.list)
                Text("Card").tag(ViewMode.card)
            }
            .pickerStyle(.segmented)

            if stateManager.viewMode == .list {
                ProfileListRowView(profiles: filteredProfiles)
            } else {
                ProfileCardGridView(profiles: filteredProfiles)
            }
        }
    }
}
```

---

## Edge Cases & Error Handling

### Scenarios

| Scenario | Handling |
|----------|----------|
| `settings.json` doesn't exist on launch | Prompt: Create new default OR select existing config file to import |
| `settings.json` is invalid JSON | Show error, offer safe mode: restore backup, create new, or select different profile |
| Profile file manually deleted | Remove from metadata, refresh UI, show info notification |
| User manually edits `settings.json` | Detect on next launch, ask if update current profile or create new one |
| Two profiles have same name | Prevent creation, show error "Profile name must be unique" |
| Config directory doesn't exist | Auto-create with default structure |
| Switch operation fails mid-way | Rollback: restore original `settings.json`, show error with details |
| Disk full when creating profile | Show error, don't create partial file |
| Concurrent access (app + manual edit) | File coordinator with NSFileCoordinator for safe access |

### Validation Rules
- Profile names: alphanumeric + hyphen/underscore, 3-50 chars
- Display names: 1-100 chars, any Unicode
- JSON validation: strict JSON parsing before any operation
- Path validation: must be valid directory path with write permissions

---

## Implementation Roadmap

### Phase 1: Core Functionality (MVP)
- [ ] File system operations (switch, create, delete)
- [ ] Metadata management
- [ ] Basic list view UI
- [ ] Menu bar interface
- [ ] JSON validation

### Phase 2: Enhanced UI
- [ ] Card view layout
- [ ] Search & sort
- [ ] JSON editor with syntax highlighting
- [ ] Profile colors & descriptions
- [ ] Settings window

### Phase 3: Advanced Features
- [ ] Import/Export
- [ ] Backup & restore
- [ ] Auto-backup scheduling
- [ ] Manual edit detection
- [ ] Safe mode recovery

### Phase 4: Polish
- [ ] Notifications
- [ ] Animations & transitions
- [ ] Keyboard shortcuts
- [ ] Help/documentation
- [ ] Preferences persistence

---

## Future Considerations

### Open Source Preparation
- Modular architecture for easy contributions
- Comprehensive error logging
- Telemetry/opt-in analytics (privacy-focused)
- Documentation for contributors
- Issue templates and contribution guidelines

### Potential Enhancements
- Profile templates (shareable configs)
- Cloud sync (iCloud, Dropbox)
- Team profile sharing
- Integration with Claude Code CLI (if official API available)
- Config validation against Claude Code schema
- Profile groups/categories
- Quick switch via global hotkey
- Apple Watch companion (show current profile)

### Cross-Platform Potential
- If demand exists, consider Tauri/Rust core with SwiftUI-like frontend
- Keep business logic separate from UI for easier porting

---

## Questions for Implementation

1. **Default Claude Code config schema:** What should the "default" template contain?
2. **API detection:** Should we parse and display specific fields (API URL, key) or treat as generic JSON?
3. **Versioning:** Store config versions for rollback capability?
4. **Encryption:** Encrypt sensitive data (API keys) in app metadata?
5. **Auto-update mechanism:** Sparkle framework for updates?

---

*Specification Version: 1.0*
*Last Updated: 2026-01-08*
*Status: Ready for Implementation*
