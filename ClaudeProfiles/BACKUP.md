# Auto-Backup Scheduler Documentation

## Overview

Claude Profiles includes an automatic backup scheduler that protects your Claude Code configurations by creating periodic backups. This document explains how the backup system works and how to use it.

## Features

- **Automatic scheduled backups** - Hourly, daily, or weekly
- **Manual backups on demand** - One-click backup creation
- **Backup rotation** - Automatically keeps the 10 most recent backups
- **Age-based cleanup** - Removes backups older than 30 days
- **Background execution** - Uses macOS BackgroundTasks framework
- **Restore functionality** - Easy restoration from any backup
- **Pre-restore safety** - Automatically creates backup before restoring

## How It Works

### Backup Location

Backups are stored in your Claude config directory:
```
~/.claude/.claude-profiles/backups/
```

Each backup is a ZIP archive named with a timestamp:
```
claude-profiles-2024-01-08T12:34:56Z.zip
```

### What Gets Backed Up

Each backup includes:
- All profile JSON files (settings.json, stored profiles)
- Profile metadata (metadata.json)
- Backup manifest with version info

### Backup Schedule

The backup scheduler uses macOS BackgroundTasks framework. When enabled, the system will:
1. Schedule a background task based on your interval
2. Wake the app at the appropriate time
3. Create a backup in the background
4. Clean up old backups automatically

**Note**: macOS BackgroundTasks runs at the system's discretion, not exactly at scheduled times. The system optimizes for power efficiency and may delay backups.

## Using the Backup System

### Configuring Auto-Backup

1. Open Claude Profiles
2. Go to **Settings** tab
3. Find the **Backup & Restore** section
4. Select your preferred interval from the dropdown:
   - **Off** - No automatic backups
   - **Hourly** - Backup every hour
   - **Daily** - Backup once per day (default)
   - **Weekly** - Backup once per week

### Manual Backup

To create an immediate backup:

1. Go to **Settings** → **Backup & Restore**
2. Click **BACKUP NOW**
3. Wait for completion (usually 1-2 seconds)
4. Confirmation message appears when done

### Viewing Backups

1. Go to **Settings** → **Backup & Restore**
2. Click **VIEW BACKUPS**
3. See all available backups sorted by date (newest first)
4. Each backup shows:
   - Timestamp
   - File size
   - Relative time (e.g., "2 hours ago")

### Restoring from Backup

**⚠️ WARNING**: Restoring replaces your current configuration. A pre-restore backup is created automatically.

1. Go to **Settings** → **Backup & Restore**
2. Click **VIEW BACKUPS**
3. Find the backup you want to restore
4. Click **RESTORE**
5. Confirm the restore operation
6. Wait for restore to complete

A backup with `-pre-restore` suffix is created before restoring.

## Backup Management

### Automatic Cleanup

The backup manager automatically:
- Keeps maximum of 10 backups (regardless of age)
- Removes backups older than 30 days
- Cleans up after every backup operation

### Manual Cleanup

To manually delete specific backups:

1. Go to **Settings** → **Backup & Restore**
2. Click **VIEW BACKUPS**
3. Note the backup filename
4. Delete from Finder:
   ```bash
   rm ~/.claude/.claude-profiles/backups/backup-name.zip
   ```

Or use Terminal to manage backups:
```bash
# List all backups
ls -lh ~/.claude/.claude-profiles/backups/

# Delete specific backup
rm ~/.claude/.claude-profiles/backups/claude-profiles-2024-01-08*.zip

# Delete all backups
rm -rf ~/.claude/.claude-profiles/backups/*
```

## Advanced Usage

### Command-Line Backup

Create a backup from the command line:

```bash
# Trigger backup via osascript
osascript -e 'tell application "Claude Profiles" to perform backup'
```

### Backup Verification

Verify a backup's integrity:

```bash
# Test ZIP archive
unzip -t ~/.claude/.claude-profiles/backups/backup-name.zip

# View backup contents
unzip -l ~/.claude/.claude-profiles/backups/backup-name.zip
```

### Custom Backup Location

To store backups on an external drive or cloud storage:

1. Create a symbolic link:
   ```bash
   ln -s /path/to/external/drive/backups ~/.claude/.claude-profiles/backups
   ```
2. Or move the backups directory and create a symlink:
   ```bash
   mv ~/.claude/.claude-profiles/backups /new/location/
   ln -s /new/location/backups ~/.claude/.claude-profiles/backups
   ```

## Troubleshooting

### Backup Not Running Automatically

**Problem**: Auto-backup is enabled but no backups are created.

**Solutions**:
1. Check system power settings - macOS may suppress background tasks on battery
2. Ensure app has necessary permissions in System Settings → Privacy & Security
3. Try disabling and re-enabling auto-backup
4. Restart your Mac

### Backup Failed

**Problem**: Backup shows error message.

**Solutions**:
1. Verify config directory exists:
   ```bash
   ls -la ~/.claude
   ```
2. Check disk space:
   ```bash
   df -h
   ```
3. Ensure write permissions:
   ```bash
   ls -ld ~/.claude/.claude-profiles/backups
   ```

### Can't Restore from Backup

**Problem**: Restore operation fails.

**Solutions**:
1. Verify backup file exists and is readable:
   ```bash
   unzip -t ~/.claude/.claude-profiles/backups/backup-name.zip
   ```
2. Check that backup contains valid data:
   ```bash
   unzip -l ~/.claude/.claude-profiles/backups/backup-name.zip | grep manifest.json
   ```
3. Ensure you have write permissions to config directory

### Backups Taking Too Much Space

**Problem**: Backup directory is too large.

**Solutions**:
1. Manually delete old backups
2. Reduce backup frequency (e.g., daily → weekly)
3. Move backup directory to external storage (see Custom Backup Location above)

## Technical Details

### Backup Manifest

Each backup includes a `manifest.json` file:

```json
{
  "version": "1.0",
  "createdAt": "2024-01-08T12:34:56Z",
  "profileCount": 5,
  "configPath": "/Users/username/.claude"
}
```

### BackgroundTasks Registration

The app registers with macOS for scheduled tasks:

```swift
let identifier = "com.claudeprofiles.backup"
BGTaskScheduler.shared.register(forTaskWithIdentifier: identifier) { task in
    // Perform backup
    Task {
        try await backupManager.performBackup()
        task.setTaskCompleted(success: true)
    }
}
```

### Compression

Backups use standard ZIP compression via the system `zip` command:
- Compression level: Default (balance speed and size)
- Recursive: Includes all subdirectories
- Quiet mode: No output to logs

## Security Considerations

- **Local storage only** - Backups stored locally, not transmitted
- **No encryption** - ZIP files are not encrypted (config files may contain API keys)
- **Permissions** - Backup directory respects macOS file permissions
- **Sandbox compliance** - App requires appropriate sandbox entitlements

**⚠️ IMPORTANT**: If your Claude configs contain sensitive API keys or credentials:
- Consider encrypting backups manually
- Store backups on encrypted disk
- Be careful with backup distribution

## Best Practices

1. **Test backups regularly** - Verify you can restore from backup
2. **Keep multiple backups** - Don't rely on a single backup
3. **Export important backups** - Use Export feature for archival
4. **Monitor backup age** - Check last backup date in Settings
5. **Pre-update backup** - Create manual backup before updating the app
6. **Secure storage** - Store backups on encrypted volume if sensitive

## Future Enhancements

Planned features for future versions:
- [ ] Encrypted backups with password protection
- [ ] Cloud backup integration (iCloud, Dropbox, etc.)
- [ ] Incremental backups (faster, smaller)
- [ ] Backup scheduling with specific times
- [ ] Backup compression level options
- [ ] Backup verification and integrity checking
- [ ] Export/import backup archives
- [ ] Backup comparison and diff viewer

## Support

For backup-related issues:
1. Check this documentation first
2. Review app logs in Console.app
3. File an issue on GitHub with:
   - Backup filename
   - Error message
   - Console logs
   - Steps to reproduce

---

**Last Updated**: 2024-01-08
**Version**: 1.0.0
