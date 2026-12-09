#!/usr/bin/env bash
# App-Store-Screenshots im iOS-Simulator aufnehmen (Demo-Daten).
#
# Aufruf:
#   tool/take_screenshots.sh                # 6,9" und 6,3", Deutsch und Englisch
#   tool/take_screenshots.sh 6.9 de         # nur eine Größe / Sprache
#
# Die App läuft mit --dart-define=SCREENSHOT_TOUR=true: Sie startet die Demo,
# zeigt nacheinander die wichtigsten Seiten und meldet jede fertige Seite mit
# „SCREENSHOT_TOUR <Nr> <Name>“. Das Skript fotografiert dann den Simulator.
# Ergebnis: docs/app-store/screenshots-<Größe>/<Sprache>-<Nr>-<Name>.png
# und verkleinerte Bilder für die Webseite in docs/assets/img/.

set -euo pipefail
cd "$(dirname "$0")/.."

SIZES="${1:-6.9 6.3}"
LANGS="${2:-de en}"
BUNDLE_ID="dev.axonbyte.partpocket"
APP="build/ios/screenshots/Build/Products/Debug-iphonesimulator/Runner.app"
SHOTS=8

device_for() {
  case "$1" in
    6.9) echo "iPhone 17 Pro Max" ;; # 1320 × 2868
    6.3) echo "iPhone 17 Pro" ;;     # 1206 × 2622
    *) echo "Unbekannte Größe: $1" >&2; exit 1 ;;
  esac
}

udid_for() {
  xcrun simctl list devices available -j | python3 -I -c '
import json, sys
name = sys.argv[1]
for runtime, devices in sorted(json.load(sys.stdin)["devices"].items(), reverse=True):
    if "iOS" in runtime:
        for d in devices:
            if d["name"] == name:
                print(d["udid"]); sys.exit()
' "$1"
}

echo "▶ App bauen (Debug, Screenshot-Tour) …"
# „flutter build ios --simulator“ baut für alle Simulator-Architekturen und
# scheitert mit neueren Xcode-Versionen. Deshalb nur die Konfiguration von
# Flutter erzeugen und mit xcodebuild gezielt für ein Simulator-Gerät bauen.
flutter build ios --simulator --debug --config-only \
  --dart-define=SCREENSHOT_TOUR=true >/dev/null
first_udid="$(udid_for "$(device_for "${SIZES%% *}")")"
if ! xcodebuild -workspace ios/Runner.xcworkspace -scheme Runner \
  -configuration Debug -sdk iphonesimulator \
  -destination "id=$first_udid" -derivedDataPath build/ios/screenshots \
  ONLY_ACTIVE_ARCH=YES build >build/ios/screenshots.log 2>&1; then
  echo "Build fehlgeschlagen, siehe build/ios/screenshots.log" >&2
  exit 1
fi
# Konfiguration ohne Screenshot-Tour zurücksetzen (für „flutter run“).
trap 'flutter build ios --simulator --debug --config-only >/dev/null 2>&1 || true' EXIT

for size in $SIZES; do
  name="$(device_for "$size")"
  udid="$(udid_for "$name")"
  [[ -n "$udid" ]] || { echo "Simulator \"$name\" fehlt." >&2; exit 1; }
  out="docs/app-store/screenshots-$size"
  mkdir -p "$out"

  echo "▶ $name ($size\")"
  xcrun simctl boot "$udid" 2>/dev/null || true
  xcrun simctl bootstatus "$udid" -b >/dev/null
  xcrun simctl ui "$udid" appearance light
  xcrun simctl status_bar "$udid" override --time "09:41" \
    --dataNetwork wifi --wifiMode active --wifiBars 3 \
    --cellularMode active --cellularBars 4 \
    --batteryState charged --batteryLevel 100
  xcrun simctl uninstall "$udid" "$BUNDLE_ID" 2>/dev/null || true
  xcrun simctl install "$udid" "$APP"

  for lang in $LANGS; do
    locale="de_DE"; [[ "$lang" == "en" ]] && locale="en_US"
    echo "  ▶ Sprache $lang"
    rm -f "$out/$lang-"*.png
    taken=0
    # Meldungen der App kommen über das System-Log des Simulators.
    log="$(mktemp)"
    xcrun simctl spawn "$udid" log stream --style compact \
      --predicate 'eventMessage CONTAINS "SCREENSHOT_TOUR"' >"$log" 2>&1 &
    logpid=$!
    sleep 2
    xcrun simctl launch --terminate-running-process "$udid" "$BUNDLE_ID" \
      -AppleLanguages "($lang)" -AppleLocale "$locale" >/dev/null
    deadline=$((SECONDS + 300))
    while (( taken < SHOTS && SECONDS < deadline )); do
      line="$(grep -E "SCREENSHOT_TOUR $((taken + 1)) " "$log" | head -1 || true)"
      if [[ "$line" =~ SCREENSHOT_TOUR\ ([0-9]+)\ ([a-z]+) ]]; then
        no="${BASH_REMATCH[1]}"; page="${BASH_REMATCH[2]}"
        sleep 3 # Animationen und Bilder fertig laden lassen
        xcrun simctl io "$udid" screenshot --type=png "$out/$lang-$no-$page.png" >/dev/null 2>&1
        echo "    ✓ $lang-$no-$page.png"
        taken=$((taken + 1))
      else
        sleep 0.5
      fi
    done
    kill "$logpid" 2>/dev/null || true
    rm -f "$log"
    xcrun simctl terminate "$udid" "$BUNDLE_ID" 2>/dev/null || true
    (( taken == SHOTS )) || { echo "Nur $taken von $SHOTS Bildern." >&2; exit 1; }
  done
  xcrun simctl status_bar "$udid" clear
done

echo "▶ Bilder für die Webseite (460 × 1000, JPEG) …"
src="docs/app-store/screenshots-6.9"
if ls "$src"/*.png >/dev/null 2>&1; then
  rm -f docs/assets/img/de-*.jpg docs/assets/img/en-*.jpg
  for f in "$src"/*.png; do
    base="$(basename "$f" .png)"
    sips -s format jpeg -s formatOptions 80 -z 1000 460 "$f" \
      --out "docs/assets/img/$base.jpg" >/dev/null
  done
fi
echo "✓ Fertig."
