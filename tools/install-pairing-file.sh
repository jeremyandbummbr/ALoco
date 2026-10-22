#!/usr/bin/env bash
set -euo pipefail

BUNDLE_ID="${ALoco_BUNDLE_ID:-local.aloco.prototype}"
DEVICE_ID="${ALoco_DEVICE_ID:-}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
CONVERTER="$SCRIPT_DIR/convert-pymobiledevice3-pairing.py"
PAIRING_DIR="$HOME/.pymobiledevice3"
TEMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/aloco-pairing.XXXXXX")"
trap 'rm -rf "$TEMP_DIR"' EXIT

say_line() { printf '%s\n' "$*"; }
fail() { printf '\nALoco setup stopped: %s\n' "$*" >&2; exit 1; }

say_line "ALoco Pairing Setup"
say_line "This adds this iPhone's private pairing file to the ALoco app."
say_line "The file stays on this Mac and this iPhone. It is not uploaded."
say_line ""

command -v xcrun >/dev/null 2>&1 || fail "Xcode command line tools were not found. Open Xcode once, then try again."
command -v python3 >/dev/null 2>&1 || fail "Python 3 was not found on this Mac."
[ -f "$CONVERTER" ] || fail "The pairing converter is missing from tools/."

if [ -z "$DEVICE_ID" ]; then
    DEVICE_LIST="$TEMP_DIR/devices.json"
    if xcrun devicectl list devices --json-output "$DEVICE_LIST" >/dev/null 2>&1 && [ -s "$DEVICE_LIST" ]; then
        DEVICE_ID="$(python3 - "$DEVICE_LIST" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as device_file:
    payload = json.load(device_file)

devices = payload.get("result", {}).get("devices", [])
physical = []
for device in devices:
    properties = device.get("properties", {})
    hardware = properties.get("hardware", {})
    connection = properties.get("connection", {})
    # Keep compatibility with Xcode versions that still include the older fields.
    hardware = hardware or device.get("hardwareProperties", {})
    connection = connection or device.get("connectionProperties", {})
    if hardware.get("reality") != "physical":
        continue
    state = connection.get("state") or connection.get("tunnelState") or ""
    if state in {"connected", "available"}:
        physical.append(device.get("identifier", ""))

physical = [identifier for identifier in physical if identifier]
if len(physical) == 1:
    print(physical[0])
PY
)"
    fi
fi

[ -n "$DEVICE_ID" ] || fail "No available physical iPhone was found. Plug it into this Mac, unlock it, and tap Trust if asked. Then try again."

say_line "Found iPhone: $DEVICE_ID"

RAW_PAIRING="$PAIRING_DIR/remote_${DEVICE_ID}.plist"
if [ ! -f "$RAW_PAIRING" ]; then
    RAW_PAIRING="$(find "$PAIRING_DIR" -maxdepth 1 -name 'remote_*.plist' -type f -print 2>/dev/null | sort -r | head -n 1 || true)"
fi

[ -n "$RAW_PAIRING" ] && [ -f "$RAW_PAIRING" ] || fail "No Mac pairing record was found. Open ALoco's pairing guide once for this iPhone, then run this setup again."

CONVERTED_PAIRING="$TEMP_DIR/pairingFile.plist"
python3 "$CONVERTER" "$RAW_PAIRING" "$CONVERTED_PAIRING" >/dev/null
chmod 600 "$CONVERTED_PAIRING"

say_line "Prepared the pairing file for ALoco."

if ! xcrun devicectl device info apps --device "$DEVICE_ID" 2>/dev/null | grep -q "$BUNDLE_ID"; then
    fail "ALoco is not installed on this iPhone yet. Install it from Xcode first, open it once, then run this setup again."
fi

xcrun devicectl device copy to \
    --device "$DEVICE_ID" \
    --domain-type appDataContainer \
    --domain-identifier "$BUNDLE_ID" \
    --source "$CONVERTED_PAIRING" \
    --destination Documents/pairingFile.plist >/dev/null

# If the app already created its support folder, put a second copy there too. If not,
# ALoco will migrate the Documents copy on launch.
xcrun devicectl device copy to \
    --device "$DEVICE_ID" \
    --domain-type appDataContainer \
    --domain-identifier "$BUNDLE_ID" \
    --source "$CONVERTED_PAIRING" \
    --destination "Library/Application Support/Pairing/pairingFile.plist" >/dev/null 2>&1 || true

say_line "Added the pairing file to ALoco."

if xcrun devicectl device process launch --device "$DEVICE_ID" "$BUNDLE_ID" >/dev/null 2>&1; then
    say_line "Opened ALoco on the iPhone."
else
    say_line "Pairing file added. If ALoco does not open, trust your developer profile in iPhone Settings, then open ALoco manually."
fi

say_line ""
say_line "Done. Open LocalDevVPN, make sure it is connected, then tap Connect in ALoco."
