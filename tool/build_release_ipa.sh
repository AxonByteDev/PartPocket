#!/usr/bin/env bash
# Baut das IPA für App Store Connect in einem neutralen Ordner, damit keine
# lokalen Pfade (Benutzername, Ordnernamen) im Build landen. Braucht eine
# Mitgliedschaft im Apple Developer Program (Signierung "App Store").
# Ergebnis: build/ios/ipa/*.ipa (Upload mit der App "Transporter").
set -euo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
work="${TMPDIR:-/tmp}/partpocket-build"
mkdir -p "$work"
rsync -a --delete --exclude build --exclude .dart_tool --exclude ios/Pods \
  --exclude .git "$here/" "$work/PartPocket/"
export PUB_CACHE="$work/pub-cache"
cd "$work/PartPocket"
flutter pub get
flutter build ipa --release --obfuscate --split-debug-info="$work/symbols-ios" "$@"
mkdir -p "$here/build/ios/ipa"
cp build/ios/ipa/*.ipa "$here/build/ios/ipa/"
echo "IPA: $(ls "$here"/build/ios/ipa/*.ipa)"
