#!/usr/bin/env bash
set -euo pipefail

BUNDLE_ID="${ALoco_BUNDLE_ID:-local.aloco.flight}"
DEVICE_ID="${ALoco_DEVICE_ID:-}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
CONVERTER="$SCRIPT_DIR/../tools/convert-pymobiledevice3-pairing.py"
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

DEVICE_LIST="$TEMP_DIR/devices.json"
xcrun devicectl list devices --json-output "$DEVICE_LIST" >/dev/null || fail "Unable to list devices in Xcode."
DEVICE_ID="$(python3 "$SCRIPT_DIR/select-device.py" "$DEVICE_LIST" "$DEVICE_ID")" || fail "Check the iPhone selection."
RAW_PAIRING="$PAIRING_DIR/remote_${DEVICE_ID}.plist"
[ -f "$RAW_PAIRING" ] || fail "No matching remote pairing record. Generate one for this iPhone first. No files were copied."

CONVERTED_PAIRING="$TEMP_DIR/Incoming.plist"
python3 "$CONVERTER" "$RAW_PAIRING" "$CONVERTED_PAIRING" >/dev/null
chmod 600 "$CONVERTED_PAIRING"

container=(--device "$DEVICE_ID" --domain-type appDataContainer --domain-identifier "$BUNDLE_ID")
if ! xcrun devicectl device copy from "${container[@]}" --source Documents/ALocoSetup.txt --destination "$TEMP_DIR/code" >/dev/null; then
    fail "Open ALoco 2 first. If already paired, no transfer is needed. Check your bundle ID."
fi
swift "$SCRIPT_DIR/Seal.swift" "$(cat "$TEMP_DIR/code")" "$CONVERTED_PAIRING" "$TEMP_DIR/Setup.alocosealed"
xcrun devicectl device copy to "${container[@]}" --source "$TEMP_DIR/Setup.alocosealed" --destination Documents/Setup.alocosealed >/dev/null
say_line "Encrypted transfer sent. Open ALoco 2, tap the owl and check for Pairing saved. Then tap Test connection."
