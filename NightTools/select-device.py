"""Resolve a single physical iPhone to its USB UDID, never a CoreDevice UUID."""
import json
import sys


def select(payload, requested=""):
    matches = []
    for entry in payload["result"]["devices"]:
        props = entry.get("properties", {})
        hw = props.get("hardware") or entry.get("hardwareProperties", {})
        if hw.get("reality") != "physical" or hw.get("deviceType", "").lower() != "iphone":
            continue
        udid = hw.get("udid")
        if not udid or (requested and requested not in (udid, entry.get("identifier"))):
            continue
        matches.append(udid)
    if len(matches) != 1:
        raise ValueError("Select exactly one physical iPhone with ALoco_DEVICE_ID from devicectl list devices.")
    return matches[0]


if __name__ == "__main__":
    try:
        with open(sys.argv[1], encoding="utf-8") as source:
            print(select(json.load(source), sys.argv[2]))
    except (KeyError, ValueError, OSError) as exc:
        sys.exit(str(exc))
