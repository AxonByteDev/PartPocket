#!/usr/bin/env bash
# Baut die Release-APK in einem neutralen Ordner, damit keine lokalen Pfade
# (Benutzername, Ordnernamen) in der APK landen. Ergebnis:
#   build/app/outputs/flutter-apk/app-release.apk
set -euo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
work="${TMPDIR:-/tmp}/partpocket-build"
mkdir -p "$work"
rsync -a --delete --exclude build --exclude .dart_tool --exclude ios/Pods \
  --exclude .git "$here/" "$work/PartPocket/"
export PUB_CACHE="$work/pub-cache"
cd "$work/PartPocket"
flutter pub get
flutter build apk --release --obfuscate --split-debug-info="$work/symbols"
mkdir -p "$here/build/app/outputs/flutter-apk"
cp build/app/outputs/flutter-apk/app-release.apk \
  "$here/build/app/outputs/flutter-apk/app-release.apk"
echo "APK: $here/build/app/outputs/flutter-apk/app-release.apk"
