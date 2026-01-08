#!/bin/bash

# Release Build Script for Claude Profiles
# Handles code signing, notarization, and distribution

set -e  # Exit on error

# Configuration
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_NAME="ClaudeProfiles"
WORKSPACE="$PROJECT_NAME.xcodeproj"  # Change to .xcworkspace if using one
SCHEME="$PROJECT_NAME"
ARCHIVE_PATH="$PROJECT_DIR/build/$PROJECT_NAME.xcarchive"
EXPORT_PATH="$PROJECT_DIR/build/Release"
APP_NAME="$PROJECT_NAME.app"
VERSION="1.0.0"
BUILD_NUMBER=$(git rev-list --count HEAD 2>/dev/null || echo "1")

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Logging functions
log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check required tools
check_dependencies() {
    log_info "Checking dependencies..."

    if ! command -v xcodebuild &> /dev/null; then
        log_error "xcodebuild not found. Please install Xcode."
        exit 1
    fi

    if ! command -v xcrun &> /dev/null; then
        log_error "xcrun not found. Please install Xcode Command Line Tools."
        exit 1
    fi

    log_info "All dependencies OK."
}

# Check code signing certificate
check_certificate() {
    log_info "Checking code signing certificate..."

    if [ -z "$DEVELOPMENT_TEAM" ] && [ -z "$CODE_SIGN_IDENTITY" ]; then
        log_warn "No DEVELOPMENT_TEAM or CODE_SIGN_IDENTITY set."
        log_warn "Using automatic signing (requires valid Apple Developer account)."
        return 0
    fi

    if security find-identity -v -p codesigning | grep -q "$CODE_SIGN_IDENTITY"; then
        log_info "Code signing certificate found."
        return 0
    else
        log_error "Code signing certificate not found: $CODE_SIGN_IDENTITY"
        return 1
    fi
}

# Clean previous builds
clean_build() {
    log_info "Cleaning previous builds..."
    xcodebuild clean \
        -project "$WORKSPACE" \
        -scheme "$SCHEME" \
        -configuration Release
}

# Build archive
build_archive() {
    log_info "Building archive..."

    xcodebuild archive \
        -project "$WORKSPACE" \
        -scheme "$SCHEME" \
        -configuration Release \
        -archivePath "$ARCHIVE_PATH" \
        -derivedDataPath "$PROJECT_DIR/build" \
        ONLY_ACTIVE_ARCH=NO \
        CODE_SIGN_IDENTITY="${CODE_SIGN_IDENTITY:-Apple Distribution}" \
        DEVELOPMENT_TEAM="${DEVELOPMENT_TEAM}" \
        CURRENT_PROJECT_VERSION="$BUILD_NUMBER" \
        MARKETING_VERSION="$VERSION"

    if [ $? -eq 0 ]; then
        log_info "Archive created successfully at: $ARCHIVE_PATH"
    else
        log_error "Archive creation failed."
        exit 1
    fi
}

# Export application
export_app() {
    log_info "Exporting application..."

    # Create export options plist
    EXPORT_OPTIONS_PLIST="$PROJECT_DIR/build/ExportOptions.plist"

    cat > "$EXPORT_OPTIONS_PLIST" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>method</key>
    <string>${EXPORT_METHOD:-developer-id}</string>
    <key>teamID</key>
    <string>${DEVELOPMENT_TEAM}</string>
    <key>signingStyle</key>
    <string>manual</string>
    <key>signingCertificate</key>
    <string>${CODE_SIGN_IDENTITY:-Apple Distribution}</string>
    <key>provisioningProfiles</key>
    <dict>
        <key>$(/usr/libexec/PlistBuddy -c "Print :CFBundleIdentifier" "$PROJECT_DIR/ClaudeProfiles/Info.plist")</key>
        <string>${PROVISIONING_PROFILE:-}</string>
    </dict>
</dict>
</plist>
EOF

    mkdir -p "$EXPORT_PATH"

    xcodebuild -exportArchive \
        -archivePath "$ARCHIVE_PATH" \
        -exportPath "$EXPORT_PATH" \
        -exportOptionsPlist "$EXPORT_OPTIONS_PLIST"

    if [ $? -eq 0 ]; then
        log_info "Application exported successfully to: $EXPORT_PATH"
    else
        log_error "Export failed."
        exit 1
    fi
}

# Notarize application
notarize_app() {
    log_info "Notarizing application..."

    if [ -z "$APPLE_ID" ] || [ -z "$APPLE_ID_PASSWORD" ]; then
        log_warn "APPLE_ID or APPLE_ID_PASSWORD not set."
        log_warn "Skipping notarization. For distribution, you must notarize manually."
        return 0
    fi

    APP_PATH="$EXPORT_PATH/$APP_NAME"

    # Upload for notarization
    log_info "Uploading to Apple's notarization service..."

    xcrun notarytool submit "$APP_PATH" \
        --apple-id "$APPLE_ID" \
        --password "$APPLE_ID_PASSWORD" \
        --team-id "${DEVELOPMENT_TEAM}" \
        --wait \
        --output-format plist

    if [ $? -eq 0 ]; then
        log_info "Notarization successful!"
        log_info "Stapling notarization ticket..."

        xcrun stapler staple "$APP_PATH"

        if [ $? -eq 0 ]; then
            log_info "Notarization ticket stapled successfully."
        else
            log_warn "Failed to staple notarization ticket."
        fi
    else
        log_error "Notarization failed."
        return 1
    fi
}

# Create DMG distribution
create_dmg() {
    log_info "Creating DMG distribution..."

    DMG_NAME="$PROJECT_NAME-$VERSION.dmg"
    DMG_PATH="$EXPORT_PATH/$DMG_NAME"

    # Create a temporary DMG
    hdiutil create -volname "$PROJECT_NAME" \
        -srcfolder "$EXPORT_PATH" \
        -ov \
        -format UDZO \
        "$DMG_PATH"

    if [ $? -eq 0 ]; then
        log_info "DMG created successfully: $DMG_PATH"
        log_info "Size: $(du -h "$DMG_PATH" | cut -f1)"
    else
        log_warn "Failed to create DMG."
    fi
}

# Verify signature
verify_signature() {
    log_info "Verifying code signature..."

    APP_PATH="$EXPORT_PATH/$APP_NAME"

    codesign -dv --verbose=4 "$APP_PATH"

    if [ $? -eq 0 ]; then
        log_info "Code signature valid."
    else
        log_error "Code signature verification failed."
        return 1
    fi
}

# Main build process
main() {
    log_info "Starting release build for $PROJECT_NAME v$VERSION (build $BUILD_NUMBER)"
    log_info "Project directory: $PROJECT_DIR"
    echo ""

    # Parse command line arguments
    SKIP_NOTARIZE=false
    CREATE_DMG=false

    while [[ $# -gt 0 ]]; do
        case $1 in
            --skip-notarize)
                SKIP_NOTARIZE=true
                shift
                ;;
            --create-dmg)
                CREATE_DMG=true
                shift
                ;;
            --version)
                VERSION="$2"
                shift 2
                ;;
            -h|--help)
                echo "Usage: $0 [options]"
                echo ""
                echo "Options:"
                echo "  --skip-notarize    Skip notarization step"
                echo "  --create-dmg       Create DMG distribution file"
                echo "  --version VERSION  Set version (default: 1.0.0)"
                echo "  -h, --help         Show this help message"
                echo ""
                echo "Environment Variables:"
                echo "  DEVELOPMENT_TEAM   Apple Development Team ID"
                echo "  CODE_SIGN_IDENTITY Code signing identity (default: Apple Distribution)"
                echo "  APPLE_ID           Apple ID for notarization"
                echo "  APPLE_ID_PASSWORD  App-specific password for notarization"
                echo "  EXPORT_METHOD      Export method (default: developer-id)"
                exit 0
                ;;
            *)
                log_error "Unknown option: $1"
                exit 1
                ;;
        esac
    done

    # Run build steps
    check_dependencies
    check_certificate
    clean_build
    build_archive
    export_app
    verify_signature

    if [ "$SKIP_NOTARIZE" = false ]; then
        notarize_app
    else
        log_warn "Skipping notarization (--skip-notarize flag set)"
    fi

    if [ "$CREATE_DMG" = true ]; then
        create_dmg
    fi

    echo ""
    log_info "Release build complete!"
    log_info "Application: $EXPORT_PATH/$APP_NAME"
    log_info "Archive: $ARCHIVE_PATH"
    echo ""

    # Display next steps
    log_info "Next steps:"
    echo "  1. Test the application thoroughly"
    echo "  2. If notarization was skipped, notarize manually:"
    echo "     xcrun notarytool submit \"$EXPORT_PATH/$APP_NAME\" --apple-id YOUR_APPLE_ID --password YOUR_PASSWORD --team-id YOUR_TEAM_ID --wait"
    echo "     xcrun stapler staple \"$EXPORT_PATH/$APP_NAME\""
    echo "  3. Distribute the application"
}

# Run main function
main "$@"
