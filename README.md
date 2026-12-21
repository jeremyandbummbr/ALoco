# ALoco 2

<img src="ALoco2/Assets.xcassets/Owl.imageset/Mark.png" width="96" alt="Mint owl map pin">

A new native iPhone location simulator for development and testing. Pick a pin, move it, or follow a road route. Use **Restore GPS** when finished. This branch keeps the original project for reference. Open **ALoco2.xcodeproj** for the new app.

[Download this branch](https://github.com/jeremyandbummbr/ALoco/archive/refs/heads/aloco-2.zip) · [Setup and troubleshooting](NightTools/Guide.md) · [License](LICENSE)

## If the app is already on your phone

1. Open **ALoco 2** and tap the owl at the top right.
2. If **Pairing saved** appears, skip importing. If the VPN is off, use **Connect VPN**. Check that Clash Mi shows **ALoco.yaml** and **Connected**, then return.
3. Tap **Test connection**. Allow local network access if you want ALoco to find the phone’s developer service. Wait for **Location service ready**.
4. Tap **Done**, tap a spot on the map and press **Set location**. Open Maps to verify. Tap a different spot and press **Move here** to switch.
5. Tap **Restore GPS** before switching off the VPN. Verify the result in Maps.

## First install

You need a Mac with an Xcode release that supports your phone, an Apple account, an iPhone running iOS 26 or later, and a data cable. Start on Wi-Fi. The app does not require a subscription. The VPN helper is a separate app. Cellular-only startup, screen lock and background persistence need testing on each device.

1. Download and unzip the whole branch. Keep the **TLocation/idevice** folder beside the new project. It supplies the native library.
2. Plug in and unlock the phone. Trust this Mac, enable Developer Mode and complete the restart if requested. Open **ALoco2.xcodeproj**.
3. Select **ALoco2 → Signing & Capabilities**, enable automatic signing, select your team and use a unique bundle identifier. Keep the same identifier when updating. This version has one app target.
4. Choose your physical iPhone at the top of Xcode and press **⌘R**. Wait for Xcode to finish preparing it. If iOS blocks launch, open **Settings → General → VPN & Device Management**, verify the developer identity is yours and trust it. Run again.
5. In ALoco, tap the owl. Install [Clash Mi](https://apps.apple.com/app/clash-mi/id6744321968), open it once and return to ALoco. Tap **Add ALoco profile**. Save with the checkmark, select **ALoco.yaml** and turn it on. Review the iOS VPN prompt before approving.
6. Use **Import from Files** with this device’s RP pairing record, or use the Mac helper described in the [guide](NightTools/Guide.md). The initial pairing is separate from signing the app.
7. Test the connection and follow the steps above. The map and route previews work before the phone is paired.

## Map controls

- Search a name or paste two decimal numbers such as `47.6205, -122.3493`. Tap the result. A star saves the pin locally. Open search with an empty query to see favorites.
- For a drive, tap a starting point, **Route**, a destination, then **Preview route**. Set the speed, press **Start drive**, and pause or resume as needed. The session holds the destination after arrival until restored.
- The globe toggles satellite view. The owl opens connection settings and diagnostics.
- **Continue in background** is optional. With permission it runs location updates during an active session, which uses more battery. iOS may still suspend the app.
- Other apps can see a simulated location and may identify it as simulated. Avoid using this during navigation or when someone needs your actual location.

## How it works

ALoco 2 uses its own SwiftUI interface, a single serial owner for the developer tunnel and location service, a local Bonjour lookup for the pairing port, and a Keychain record restricted to this device. A failed connection check does not automatically trigger a disk-image mount or overwrite pairing.

The lab build targets an actual iPhone. The simulator offers map exploration only. Running the app successfully and saving a pairing record do not prove that the developer service accepted it. No claim of unattended signing renewal or permanent location changes is made.

Based on the existing ALoco repository and its bundled [idevice](https://github.com/jkcoxson/idevice) library. Thanks to [TLocation](https://github.com/truongkma/t-location) and [StikDebug](https://github.com/StikDebug/StikDebug) for the original project and loopback research. The [pinned configuration](https://github.com/StikDebug/StikDebug/blob/a70698fb4d720c8dfcbe98b444e28ebfb8fe2b36/loopback.yaml) is provided by StikDebug. ALoco is independent of Vanish, Apple and Clash Mi.
