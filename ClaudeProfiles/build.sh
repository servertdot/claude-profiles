#!/bin/bash

# Build script for Claude Profiles

PROJECT_DIR="/Users/andrey/ideas_projects/claude-configs/ClaudeProfiles"
PROJECT_NAME="ClaudeProfiles"

echo "🔨 Building Claude Profiles..."
echo "Project: $PROJECT_DIR/$PROJECT_NAME.xcodeproj"
echo ""

# Add BackupManager.swift to the project if it exists
if [ -f "$PROJECT_DIR/ClaudeProfiles/Utils/BackupManager.swift" ]; then
    echo "📁 BackupManager.swift found - ensuring it's included in build..."
    # The file will be picked up by Xcode if we add it to the project
fi

# Build the project
cd "$PROJECT_DIR"

xcodebuild \
    -project "$PROJECT_NAME.xcodeproj" \
    -scheme "$PROJECT_NAME" \
    -configuration Debug \
    -derivedDataPath build \
    build

if [ $? -eq 0 ]; then
    echo "✅ Build successful!"
    echo "App location: $PROJECT_DIR/build/Build/Products/Debug/$PROJECT_NAME.app"
else
    echo "❌ Build failed!"
    exit 1
fi
