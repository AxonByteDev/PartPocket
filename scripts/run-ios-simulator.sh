#!/usr/bin/env bash
# Startet PartPocket im iOS-Simulator.
#
# Aufruf:
#   scripts/run-ios-simulator.sh                 # Standard: "iPhone 17"
#   scripts/run-ios-simulator.sh "iPhone 17 Pro" # anderes Gerät
#   scripts/run-ios-simulator.sh --list          # verfügbare iPhones anzeigen
#   scripts/run-ios-simulator.sh "iPhone 17" --release   # weitere Argumente gehen an "flutter run"
#
# Während die App läuft:  r = Hot Reload,  R = Hot Restart,  q = Beenden

set -euo pipefail

DEFAULT_DEVICE="iPhone 17"

# In den Projektordner wechseln (egal, von wo das Skript aufgerufen wird).
cd "$(dirname "$0")/.."

for tool in xcrun flutter python3; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    echo "Fehler: '$tool' nicht gefunden. Ist Xcode bzw. Flutter installiert?" >&2
    exit 1
  fi
done

# Gibt "UDID<TAB>Name<TAB>Zustand<TAB>Runtime" für alle verfügbaren iPhones aus,
# neueste iOS-Version zuerst.
list_iphones() {
  xcrun simctl list devices available -j | python3 -I -c '
import json, sys
data = json.load(sys.stdin)["devices"]
rows = []
for runtime, devices in data.items():
    if "iOS" not in runtime:
        continue
    version = runtime.rsplit("iOS-", 1)[-1]
    key = tuple(int(p) for p in version.split("-") if p.isdigit())
    for d in devices:
        if d["name"].startswith("iPhone"):
            rows.append((key, d["udid"], d["name"], d["state"], "iOS " + version.replace("-", ".")))
for key, udid, name, state, rt in sorted(rows, key=lambda r: r[0], reverse=True):
    print(f"{udid}\t{name}\t{state}\t{rt}")
'
}

if [[ "${1:-}" == "--list" || "${1:-}" == "-l" ]]; then
  echo "Verfügbare iPhone-Simulatoren:"
  list_iphones | awk -F'\t' '{ printf "  %-22s %-10s %s\n", $2, $4, $3 }'
  exit 0
fi

DEVICE="${1:-$DEFAULT_DEVICE}"
[[ $# -gt 0 ]] && shift

UDID="$(list_iphones | awk -F'\t' -v n="$DEVICE" '$2 == n { print $1; exit }')"
if [[ -z "$UDID" ]]; then
  echo "Fehler: Simulator \"$DEVICE\" nicht gefunden." >&2
  echo "Verfügbare Geräte:  $0 --list" >&2
  exit 1
fi

echo "▶ Simulator: $DEVICE ($UDID)"

STATE="$(list_iphones | awk -F'\t' -v u="$UDID" '$1 == u { print $3 }')"
if [[ "$STATE" != "Booted" ]]; then
  echo "▶ Simulator wird gestartet …"
  xcrun simctl boot "$UDID"
fi

# Simulator-Fenster anzeigen. Bis Xcode 26 heißt die App „Simulator“, in
# neueren Xcode-Versionen liegt stattdessen „DeviceHub“ im Xcode-Paket.
XCODE_APPS="$(xcode-select -p)/../Applications"
if open -a Simulator --args -CurrentDeviceUDID "$UDID" 2>/dev/null; then
  :
elif [[ -d "$XCODE_APPS/DeviceHub.app" ]]; then
  open -a "$XCODE_APPS/DeviceHub.app"
else
  echo "Hinweis: Keine Simulator-App gefunden. In Xcode über das Menü" >&2
  echo "„Xcode → Open Developer Tool“ das Simulator-Fenster öffnen." >&2
fi
# Warten, bis iOS fertig gebootet ist.
xcrun simctl bootstatus "$UDID" -b >/dev/null

echo "▶ Abhängigkeiten prüfen …"
if ! PUB_OUT="$(flutter pub get 2>&1)"; then
  echo "$PUB_OUT" >&2
  exit 1
fi

echo "▶ App wird gebaut und gestartet (r = Hot Reload, R = Restart, q = Beenden)"
exec flutter run -d "$UDID" "$@"
