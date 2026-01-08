#!/bin/bash

# Create Xcode Project for Claude Profiles
# This script sets up a proper macOS SwiftUI project

PROJECT_NAME="ClaudeProfiles"
BUNDLE_ID="com.claudeprofiles.app"
SRCROOT="/Users/andrey/ideas_projects/claude-configs/ClaudeProfiles"
PROJECT_DIR="$SRCROOT/$PROJECT_NAME.xcodeproj"

echo "Creating Xcode project for $PROJECT_NAME..."
echo "Source root: $SRCROOT"
echo "Project dir: $PROJECT_DIR"

# Create project directory structure
mkdir -p "$PROJECT_DIR"
mkdir -p "$SRCROOT/$PROJECT_NAME"

# Use xcodebuild to create a new project
# We'll use the modern approach with xcodebuild -project

echo "✓ Directory structure created"

echo "Project setup complete!"
echo "Next: Configure project.pbxproj with all files"
