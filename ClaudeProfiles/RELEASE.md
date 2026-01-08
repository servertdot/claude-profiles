# Claude Profiles - Release Documentation

## Overview

Claude Profiles is a native macOS application for managing Claude Code CLI configurations. This document covers the complete release process including code signing, notarization, and distribution.

## Table of Contents

1. [Prerequisites](#prerequisites)
2. [Code Signing](#code-signing)
3. [Notarization](#notarization)
4. [Building for Release](#building-for-release)
5. [Distribution](#distribution)
6. [Troubleshooting](#troubleshooting)

---

## Prerequisites

### Apple Developer Account

To distribute signed applications outside the Mac App Store, you need:
- **Apple Developer Program membership** ($99/year)
- **Developer ID Certificate** for signing
- **Developer ID** for notarization

### Required Tools

- Xcode (latest version recommended)
- Command Line Tools for Xcode
- Valid Apple Developer account

### Environment Setup

Install Xcode Command Line Tools:
```bash
xcode-select --install
```

---

## Code Signing

### What is Code Signing?

Code signing is the process of digitally signing your application to verify its origin and ensure it hasn't been tampered with. macOS requires code signing for distributed applications.

### Setting Up Code Signing

#### 1. Create a Developer ID Certificate

1. Go to [Apple Developer - Certificates](https://developer.apple.com/account/resources/certificates/list)
2. Click the "+" button
3. Select "Developer ID Application" under "Software"
4. Follow the instructions to create a certificate signing request (CSR)
5. Download and install the certificate in your Keychain

#### 2. Configure Xcode Project

The project uses automatic code signing. To configure manually:

1. Open `ClaudeProfiles.xcodeproj` in Xcode
2. Select the project in the navigator
3. Choose the "ClaudeProfiles" target
4. Go to the "Signing & Capabilities" tab
5. Set:
   - **Team**: Your development team
   - **Signing Certificate**: "Developer ID Application"

#### 3. Environment Variables

For automated builds, set these environment variables:

```bash
export DEVELOPMENT_TEAM="YOUR_TEAM_ID"  # e.g., ABC123XYZ
export CODE_SIGN_IDENTITY="Developer ID Application: Your Name (TEAM_ID)"
export PROVISIONING_PROFILE=""  # Leave empty for Developer ID
```

To find your Team ID:
```bash
# List all available teams
xcrun altool --list-providers -u "YOUR_APPLE_ID" -p "YOUR_APP_SPECIFIC_PASSWORD"
```

---

## Notarization

### What is Notarization?

Notarization is an Apple security service that scans your application for malware and issues a ticket that macOS can verify. **Required for macOS 10.15+** when distributing outside the App Store.

### Setting Up Notarization

#### 1. Generate App-Specific Password

1. Go to [appleid.apple.com](https://appleid.apple.com)
2. Sign in with your Apple ID
3. Go to "Security" → "App-Specific Passwords"
4. Generate a new password for notarization
5. **Save this password securely** - you won't see it again

#### 2. Configure Notarization Credentials

Add to your environment or `~/.zshrc`:

```bash
export APPLE_ID="your-apple-id@example.com"
export APPLE_ID_PASSWORD="your-app-specific-password"
export DEVELOPMENT_TEAM="YOUR_TEAM_ID"
```

**⚠️ SECURITY WARNING**: Never commit these credentials to version control!

---

## Building for Release

### Quick Start

The easiest way to build for release:

```bash
cd ClaudeProfiles
./release.sh
```

This will:
1. Clean previous builds
2. Build the archive
3. Export the application
4. Notarize the application (if credentials are set)
5. Verify the signature

### Build Options

```bash
# Skip notarization (useful for testing)
./release.sh --skip-notarize

# Create DMG distribution file
./release.sh --create-dmg

# Set custom version
./release.sh --version "1.0.1"

# Combine options
./release.sh --skip-notarize --create-dmg --version "1.0.1"
```

### Manual Build Process

If you need more control, you can build manually:

#### Step 1: Build Archive

```bash
xcodebuild archive \
    -project ClaudeProfiles.xcodeproj \
    -scheme ClaudeProfiles \
    -configuration Release \
    -archivePath build/ClaudeProfiles.xcarchive \
    CODE_SIGN_IDENTITY="Developer ID Application" \
    DEVELOPMENT_TEAM="YOUR_TEAM_ID"
```

#### Step 2: Export Application

Create `ExportOptions.plist`:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>method</key>
    <string>developer-id</string>
    <key>teamID</key>
    <string>YOUR_TEAM_ID</string>
    <key>signingStyle</key>
    <string>manual</string>
    <key>signingCertificate</key>
    <string>Developer ID Application</string>
</dict>
</plist>
```

Export the app:

```bash
xcodebuild -exportArchive \
    -archivePath build/ClaudeProfiles.xcarchive \
    -exportPath build/Release \
    -exportOptionsPlist ExportOptions.plist
```

#### Step 3: Notarize (Required for Distribution)

```bash
xcrun notarytool submit "build/Release/ClaudeProfiles.app" \
    --apple-id "your-apple-id@example.com" \
    --password "your-app-specific-password" \
    --team-id "YOUR_TEAM_ID" \
    --wait
```

#### Step 4: Staple Notarization Ticket

```bash
xcrun stapler staple "build/Release/ClaudeProfiles.app"
```

#### Step 5: Verify

```bash
# Check notarization
xcrun stapler validate "build/Release/ClaudeProfiles.app"

# Check code signature
codesign -dv --verbose=4 "build/Release/ClaudeProfiles.app"

# Test launch (checks Gatekeeper)
spctl -a -vv "build/Release/ClaudeProfiles.app"
```

---

## Distribution

### Pre-Distribution Checklist

Before distributing, verify:

- [ ] Code signing certificate is valid
- [ ] Application is notarized
- [ ] Notarization ticket is stapled
- [ ] Application launches without Gatekeeper warnings
- [ ] All features work correctly
- [ ] Documentation is up to date
- [ ] Version number is updated

### Distribution Methods

#### 1. Direct Download

Host the `.app` bundle on your website or file sharing service:
- GitHub Releases
- Your own website
- Cloud storage (Dropbox, Google Drive, etc.)

**Important**: Always distribute the signed and notarized `.app` bundle.

#### 2. DMG Disk Image (Recommended)

Create a DMG for better user experience:

```bash
# Using the release script
./release.sh --create-dmg

# Or manually
hdiutil create -volname "Claude Profiles" \
    -srcfolder build/Release/ClaudeProfiles.app \
    -ov -format UDZO \
    ClaudeProfiles-1.0.0.dmg
```

#### 3. Homebrew Cask (Advanced)

Create a Homebrew cask for easy installation:

```ruby
# claude-profiles.rb
cask "claude-profiles" do
  version "1.0.0"
  sha256 "YOUR_DMG_SHA256"

  url "https://github.com/yourusername/claude-profiles/releases/download/v#{version}/ClaudeProfiles-#{version}.dmg"
  name "Claude Profiles"
  desc "Profile manager for Claude Code CLI"
  homepage "https://github.com/yourusername/claude-profiles"

  app "ClaudeProfiles.app"
end
```

### Versioning

Update version numbers in:
- `Info.plist`: `CFBundleShortVersionString` and `CFBundleVersion`
- `release.sh`: `VERSION` variable
- Git tags: `git tag v1.0.0`

---

## Troubleshooting

### Code Signing Issues

#### "No signing certificate found"

**Problem**: Xcode can't find your Developer ID certificate.

**Solution**:
```bash
# List available certificates
security find-identity -v -p codesigning

# If missing, download from Apple Developer portal and install:
# Double-click the .cer file or use:
security import certificate.cer -k ~/Library/Keychains/login.keychain
```

#### "Code signing failed"

**Problem**: Certificate mismatch or expired certificate.

**Solution**:
1. Check certificate expiration in Keychain Access
2. Verify Team ID matches your certificate
3. Update Xcode project settings

### Notarization Issues

#### "App-specific password required"

**Problem**: Missing or invalid `APPLE_ID_PASSWORD`.

**Solution**:
1. Generate new app-specific password at appleid.apple.com
2. Set environment variable: `export APPLE_ID_PASSWORD="new-password"`

#### "Notarization failed - software notarized but staples are invalid"

**Problem**: Notarization ticket not properly stapled.

**Solution**:
```bash
# Remove existing staples
xcrun stapler staple -r ClaudeProfiles.app

# Re-staple
xcrun stapler staple ClaudeProfiles.app

# Verify
xcrun stapler validate ClaudeProfiles.app
```

### Gatekeeper Warnings

#### "App can't be opened because it is from an unidentified developer"

**Problem**: Application not signed or notarized.

**Solution**:
1. Verify code signing: `codesign -dv -v ClaudeProfiles.app`
2. Check notarization: `spctl -a -vv ClaudeProfiles.app`
3. If issues found, re-sign and re-notarize

### Build Errors

#### "Provisioning profile doesn't include signing certificate"

**Problem**: Wrong certificate type or provisioning profile.

**Solution**:
- Use "Developer ID Application" certificate (not "Apple Distribution")
- For direct distribution, provisioning profile is not needed
- Check Xcode project settings

---

## Best Practices

### Security

1. **Never commit credentials** to version control
2. **Use environment variables** for sensitive data
3. **Rotate app-specific passwords** regularly
4. **Keep certificates** in secure Keychain

### Release Process

1. **Test thoroughly** before release
2. **Use version tags** in Git
3. **Create GitHub Releases** with release notes
4. **Maintain changelog** for users

### Automation

Consider setting up CI/CD for automated releases:
- GitHub Actions
- GitLab CI
- Jenkins

Example GitHub Actions workflow:

```yaml
name: Release

on:
  push:
    tags:
      - 'v*'

jobs:
  release:
    runs-on: macos-latest
    steps:
      - uses: actions/checkout@v3
      - name: Build and Release
        env:
          APPLE_ID: ${{ secrets.APPLE_ID }}
          APPLE_ID_PASSWORD: ${{ secrets.APPLE_ID_PASSWORD }}
          DEVELOPMENT_TEAM: ${{ secrets.DEVELOPMENT_TEAM }}
        run: |
          ./release.sh --create-dmg
      - name: Create Release
        uses: softprops/action-gh-release@v1
        with:
          files: build/Release/ClaudeProfiles-*.dmg
```

---

## Additional Resources

- [Apple Developer Documentation](https://developer.apple.com/documentation/xcode/distributing-your-app-for-beta-testing-and-releases)
- [Notarizing macOS Software](https://developer.apple.com/documentation/security/notarizing_macos_software_before_distribution)
- [Code Signing Guide](https://developer.apple.com/support/code-signing/)
- [Homebrew Cask Cookbook](https://github.com/Homebrew/homebrew-cask/blob/master/CONTRIBUTING.md)

---

## Support

For issues or questions:
- GitHub Issues: [github.com/yourusername/claude-profiles/issues](https://github.com/yourusername/claude-profiles/issues)
- Documentation: [See README.md](README.md)
