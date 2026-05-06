#!/bin/sh

set -e

REPO_ROOT="/Volumes/workspace/repository"
APP_DIR="$REPO_ROOT/xecuoiapasspointfrontenddeluxe"

cd "$APP_DIR"

echo "Installing Flutter SDK..."
git clone https://github.com/flutter/flutter.git --depth 1 -b stable "$HOME/flutter"

export PATH="$HOME/flutter/bin:$PATH"
export FLUTTER_ROOT="$HOME/flutter"

flutter --version

echo "Precache iOS artifacts..."
flutter precache --ios

echo "Installing Flutter dependencies..."
flutter pub get

echo "Installing CocoaPods dependencies..."
cd ios

HOMEBREW_NO_AUTO_UPDATE=1 
brew install cocoapods

pod install
