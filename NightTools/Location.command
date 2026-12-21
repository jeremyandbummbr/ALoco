#!/bin/bash
# Optional Mac control with Apple's developer tools. Does not use the VPN.
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
xcrun devicectl list devices --json-output "$tmp/list.json" >/dev/null
phone=$(python3 select-device.py "$tmp/list.json" "${ALoco_DEVICE_ID:-}")
echo "Use only with your own unlocked development iPhone."
echo "Enter latitude, longitude or type restore"
read -r input
if [[ "$input" = restore ]]; then
    xcrun devicectl device simulate location clear --device "$phone"
else
    pair=$(python3 - "$input" <<'PY'
import sys
lat,lon=map(float,sys.argv[1].split(','))
if not (-90 <= lat <= 90 and -180 <= lon <= 180):
    sys.exit("Out of range")
print(lat,lon)
PY
)
    xcrun devicectl device simulate location coordinate --device "$phone" --latitude "${pair% *}" --longitude "${pair#* }"
    echo "Press Return to restore GPS. If disconnected, reconnect and run again with restore."
    read -r _
    xcrun devicectl device simulate location clear --device "$phone"
fi
