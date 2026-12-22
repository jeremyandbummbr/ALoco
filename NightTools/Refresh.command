#!/bin/bash
set -euo pipefail
umask 077
cd "$(dirname "$0")"
p="$HOME/Library/Application Support/ALoco Installer/pairing-tools/bin/python3"
if [[ ! -x "$p" ]]; then p="$(command -v python3)"; fi
"$p" -m pymobiledevice3 lockdown remotepairing --help >/dev/null || {
  echo 'Install pymobiledevice3 with lockdown remotepairing support first.'
  exit 1
}
echo 'Connect the unlocked phone and choose Refresh pairing with Mac in ALoco 2.'
temp="$(mktemp -d)"
trap 'rm -rf "$temp"' EXIT
xcrun devicectl list devices --json-output "$temp/list" >/dev/null
device="$(python3 - "$temp/list" <<'PY'
import json,runpy,sys
choose=runpy.run_path("select-device.py")["select"]
devices=json.load(open(sys.argv[1]))["result"]["devices"]
options=[]
for item in devices:
    try:
        udid=choose({"result":{"devices":[item]}})
    except ValueError:
        continue
    label=item.get("hardwareProperties",{}).get("marketingName","iPhone")
    options.append(udid)
    print(f"{len(options)}. {label} ending {udid[-4:]}",file=sys.stderr)
if not options: sys.exit("No physical iPhone available.")
print("Enter your iPhone number from the list above.",file=sys.stderr)
with open("/dev/tty") as tty: index=tty.readline().strip()
if not index.isdecimal() or not 1<=int(index)<=len(options): sys.exit("Stopped. No device selected.")
print(options[int(index)-1])
PY
)"
container=(--device "$device" --domain-type appDataContainer --domain-identifier "${ALoco_BUNDLE_ID:-local.aloco.flight}")
xcrun devicectl device copy from "${container[@]}" --source Documents/ALocoSetup.txt --destination "$temp/code" >/dev/null || {
  echo 'Select Refresh pairing with Mac and check your bundle ID first.'
  exit 1
}
echo 'Checking the selected iPhone over USB…'
"$p" -m pymobiledevice3 lockdown remotepairing --udid "$device" --pair >/dev/null
ALoco_DEVICE_ID="$device" bash Pair.command
echo 'Tap Check transfer on the phone to test and save the record.'
