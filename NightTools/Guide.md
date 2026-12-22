# ALoco 2 setup and recovery

## Which part do I need?

| What you see | What to do |
| --- | --- |
| Map with a white dot on the owl | A record is saved. Tap the owl and test the connection. |
| Orange dot | Pairing is missing. Import a record for this phone or run the Mac helper below. |
| Local tunnel refused | Check the selected profile and the port under Advanced. Keep the pairing file. |
| Developer services error | Reconnect by cable, unlock the phone and let Xcode prepare it. |
| Location service ready | Return to the map. The check opened and closed a test session without setting a point. |
| CHECK GPS | A previous session has no confirmed restore. Reconnect and tap Restore GPS. |

## Pair once

An RP record is private and device-specific. Do not post it in an issue, send it to a web converter, add it to Git, or put it in a publicly shared folder. A normal computer trust record is a different format. Use a trusted Mac you control. The app validates the native record structure before storing it. A successful connection is the test of whether the phone accepts it.

### Already have an RP file

1. Open the owl menu, choose **Import from Files** and select the record. The app reads the file locally and places the validated record in Keychain. The original you selected remains where you stored it.
2. If replacing a record, restore GPS first, then choose **Advanced → Replace pairing file**. Keep your original private backup until the new connection is working.
3. If the record is rejected, use the [StikDebug pairing guidance](https://github.com/StikDebug/StikDebug#readme) to generate a fresh RP file on your own Mac. Use the RP option if the generator offers multiple types.

### Have a pymobiledevice3 remote record on the Mac

1. Run ALoco 2 once and leave the owl sheet open. With the iPhone attached, open Terminal in the downloaded repository. Type `cd ` with a space, drag the project folder into Terminal, and press Return.
2. Run `xcrun devicectl list devices`. If more than one iPhone is listed, use the Identifier for the intended device. The helper resolves that identifier to a hardware UDID. It will never choose a different record just because it is newer.
3. Run the command below. Replace the two example values. If you kept the bundled identifier and only one phone is listed, just run `bash NightTools/Pair.command`.

```bash
ALoco_DEVICE_ID="YOUR_DEVICE_IDENTIFIER" ALoco_BUNDLE_ID="YOUR_BUNDLE_ID" bash NightTools/Pair.command
```

4. The helper looks for the exact file at `~/.pymobiledevice3/remote_<UDID>.plist`. If absent, use the RP import option above. The helper does not create a new trust relationship.
5. It fetches the app’s public setup code, converts the record inside a private temporary directory, encrypts it with CryptoKit and copies the sealed file to the app. The temporary directory is removed at exit. The phone discards its transfer key after successful import. An encrypted transfer is specific to the installation that requested it.
6. Return to ALoco. Tap **Check Mac transfer** if needed. Wait for **Pairing saved** before testing. If you see a read error, keep the phone unlocked and try again. An old installer targeting `local.aloco.prototype` cannot set up ALoco 2.

### Alternate encrypted transfer through Xcode

If Device Control cannot copy into the container, go to **Advanced → Mac setup code** on an unpaired installation. With the same app still installed, create an encrypted resource on the Mac. Use the public code from that phone only. The second argument below must be an idevice-compatible RP record.

```bash
swift NightTools/Seal.swift 'PUBLIC_SETUP_CODE' '/private/path/to/record.plist' ALoco2/Setup.alocosealed
```

Press ⌘R. Check for **Pairing saved**. Remove only the generated Setup.alocosealed file from ALoco2, clean the build folder and run again. Keep this encrypted file out of source control. If the app already has a saved record it skips bundled setup.

## Connection and VPN

ALoco hands off VPN control to Clash Mi. The profile is pinned to a reviewed Git revision. It names 10.7.0.1 for loopback and uses direct routing without a remote proxy server. Like other VPN apps, the helper has network privileges. Review its permissions and disable it when finished. Avoid another active VPN or a competing developer session.

The local service may use a different port after an iOS update or restart. **Advanced** shows the endpoint of the last attempt. Automatic mode checks Bonjour for up to 4.5 seconds and accepts only loopback or an address belonging to this phone, then falls back to 49152. A manual port overrides that choice. Use a known port for your own device, then clear it to return to automatic mode. There is no port sweep.

- **Local Network denied** — In Settings, find ALoco 2 and enable Local Network if you want discovery. Check the Clash Mi profile, then run the connection test.
- **Refused / error 61** — The endpoint rejected a connection. Confirm Clash Mi says Connected and ALoco.yaml is selected. Reconnect it, return to ALoco, choose automatic port and retry on Wi-Fi. Rebooting can change the advertised port.
- **Timeout** — Unlock the phone. Check the VPN and local network permission. Close other developer clients. If a native call hangs, relaunch and check GPS before continuing.
- **Developer services unavailable** — This version uses Xcode to prepare the developer image. Reattach the phone, open Device Hub and wait for preparation to finish. Run with ⌘R again. Repeat after a reboot or iOS update if needed.
- **Signing expired** — Rebuild with the same team and bundle ID before the provisioning profile expires. No Apple account password is entered into ALoco. A free profile can expire in about a week.
- **Background stopped** — Check the background switch and location permission. Keep the VPN connected. Lock-screen and network transitions are separate tests. A moving marker alone does not verify a system location change.

## Mac fallback and safe recovery

With current Xcode installed, run `bash NightTools/Location.command` on a trusted Mac. It uses Apple’s devicectl location commands. Use the same ALoco_DEVICE_ID prefix for multiple devices. This path needs the Mac connection but no ALoco pairing import or VPN. Enter a coordinate pair and press Return again to clear. Run it again with **restore** if interrupted. Check Maps after clearing. If the phone still shows a simulated position, stop all developer sessions and restart the phone.

## Test checklist

1. Build with the physical iPhone selected. Verify the owl icon, pin drop, coordinate search, favorite and relaunch.
2. Test the tunnel, then set a public landmark and compare with Maps. Restore and confirm actual GPS before continuing.
3. Repeat with the cable removed. Test a second pin, a short route, pause, resume, screen lock and app switching separately.
4. With user approval, test a Wi-Fi to cellular transition, then a fresh connection starting on cellular. Record those as different outcomes.
5. Restore GPS after each run. Do not share developer identifiers, private records or personal coordinates with a bug report.

## Local automated checks

```bash
python3 NightTools/test-setup.py
swiftc ALoco2/Flight.swift NightTools/Tests.swift -o /tmp/aloco-flight-tests
/tmp/aloco-flight-tests
xcodebuild -project ALoco2.xcodeproj -scheme ALoco2 -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
```

These checks cover device matching, ambiguous-device rejection, synthetic record conversion, coordinate validation, route interpolation, antimeridian crossing and error messages. A signed physical device is required to verify the developer service.


## Live map and flyover

Allow location while using ALoco. The map starts on the position iOS reports, including a simulated position if one is already in effect. Tap the arrow to recenter after exploring. The arrow opens Settings if location permission was denied. A search or favorite flies to a preview pin. Only **Set location** or **Move here** asks iOS to change position. The landing rings signal that the service accepted the request. Verify in Maps. Reduce Motion skips the animated flight. Use **Restore GPS** before leaving a session.

## Connection reset by peer (54)

1. Turn on Local Network for ALoco 2 in iPhone Settings. Open Clash Mi and verify that ALoco.yaml is connected. Return to ALoco and tap **Test connection**. Testing leaves GPS unchanged.
2. If the error persists, tap **Refresh pairing with Mac** on the error sheet. Keep the app open and the VPN connected. Unlock your phone and connect by USB. The Mac must already be trusted.
3. From the repository root, run `bash NightTools/Refresh.command`. It uses the ALoco Installer Python environment if present or the current python3. It requires pymobiledevice3 with the lockdown remotepairing command. For a custom bundle ID, use `ALoco_BUNDLE_ID=your.bundle.id bash NightTools/Refresh.command`.
4. Enter the number beside the correct model and device ID suffix. The helper checks that ALoco has published a setup code, then uses the selected device's USB pairing service. It requests pairing if validation fails and reuses a valid Mac record. It does not delete the existing record to force a reset. The Mac record may be updated.
5. Tap **Check transfer**. ALoco tests the candidate against the location service before replacing a saved Keychain record. A failure preserves the previous app record. If the app closed, reopen the error sheet and prepare the refresh again. If USB copy fails, check the selected device, trust, app bundle ID and the setup code step. An idevice RP file can also be selected in Advanced → Replace pairing file.
6. A reset alone does not prove that the record is wrong. If a verified pairing still fails, keep your record and use the Mac fallback while diagnosing the tunnel. Do not share private pairing files.
