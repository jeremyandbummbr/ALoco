# <img src="assets/tlocation-icon.png" width="48" alt="ALoco app icon"> ALoco

![maintained](https://img.shields.io/badge/maintained-yes-44cc11)
![license](https://img.shields.io/badge/License-AGPL--3.0-blue)
![platform](https://img.shields.io/badge/platform-iPhone-lightgrey)
![status](https://img.shields.io/badge/status-prototype-orange)


> ⚠️ **Connection note:** ALoco NEEDS LocalDevVPN, **Wi-Fi,** and the pairing file to simulate your location. After it is connected, you may turn off the Wifi and use as you please. Please also keep the VPN on. 

---

### What You Need

- A Mac with Xcode installed.
- Plugged iPhone (and trusted)
- Developer Mode turned on - (Privacy, scroll to bottom, developer mode)
- LocalDevVPN (app on the appstore)
- Wi-Fi on and ready

### Step 1: Download ALoco

On the GitHub page, press the green **Code** button, then press **Download ZIP**.

Open the ZIP file and open to "TLocation.Xcodeproj" and open it. Press trust and open and then open it. Xcode will open the project.



**⚠️I know this looks like a lot but trust, with 0 coding skills you'll be fine just follow how I do this.⚠️**



### Step 3: Pick Your iPhone

Full screen, and in the middle top you will see Tlocation. On the right will be choosing a phone and with you already having your phone plugged in choose your iPhone as the device.

If Xcode asks you to sign in, sign in with your Apple Account.

### Step 4: Add Your Apple Team

In Xcode:

1. On the left you'll see a list of things. Press the first one "**TLocation**."
3. Click **Signing & Capabilities** in the middle.
4. Look at first section, press team, and choose your Apple Development Team. ⚠️ Sometimes if you install a few times it will say failed because it already is registered. If you haven't, this issue won't happen, but if it does, press Bundle Identifier and change it from local.aloco.prototype to local.(yourname).
prototype
6. Click **ALOCOActivity** in the targets section and then ALOCOActivity. Same issue, do local.aloco.prototype.activity and make it local.name.prototype.activity


### Step 5: Install The App

Look at the left of The top and you'll see the run button and press it. 

If the iPhone asks whether to trust the computer, tap **Trust**.

When the iPhone blocks ALoco, open this on the iPhone:

```text
Settings → General → VPN & Device Management
```

Tap your developer profile (it will say Jeremy.steinhart@icloud.com), then tap **Trust**.

### Step 6: Add The Pairing File.

Go scroll up on this GitHub and go to releases and go to tags where "v1.0.0" pops up. Download the dmg (first option) and then press it. ⚠️ ITS GOING TO NOT BE ABLE TO WORK BECAUSE ITS NOT TRUSTED, SO GO TO PRIVACY AND SECURITY ON YOUR SETTINGS, SCROLL TO BOTTOM, THEN PRESS "OPEN ANYWAY" ⚠️

When you're at this step, please already have Aloco downloaded. Press on the app and press continue, where the tab that says "Lets connect your phone" will be there. 

When thats done, press "Install ALoco" button and just wait. 

That is it. The pairing file is added to ALoco automatically. You do not need to copy commands, rename files, or import anything by hand.

### Step 7: Connect

On the iPhone:

1. Open **LocalDevVPN**.
2. Make sure it says connected.
3. Open **ALoco**.
4. OFFICAL!!!!!!!!!!!!!!!!


## 🧭 How To Use

### Connect

1. Join Wi-Fi on the iPhone.
2. Open LocalDevVPN and confirm it is connected.
3. Open ALoco.
4. Tap **Connect**.

### Point Teleport

Point Teleport sets one exact location.

1. Open **Point** mode.
2. Search for a place, tap the map, or enter coordinates.
3. Check the pin.
4. Tap **Simulate Location**.
5. Open Maps, Find My, Snapchat, or another location app to confirm.
6. Tap **Stop** when finished. ⚠️**NOTE: ITS A LITTLE BIT GLITCHY ON COMING BACK TO ITS ORIGINAL LOCATION, SO JUST WAIT MAX A MINUTE**⚠️

### Route Playback

Route Playback makes the location move along a driving route.

1. Open **Routes** mode.
2. Enter a start location.
3. Enter a destination.
4. Add stops if needed.
5. Choose automatic speed or set a custom speed.
6. Tap **Start Drive**.
7. Watch elapsed time, miles driven, speed, and ETA.
8. Wait for **Done** or tap **Stop**.

When the drive finishes, ALoco keeps the simulated location at the destination until you press Stop.

---

## ✨ Features

- 📍 **Point Teleport:** set one fixed location from search, map tap, or coordinates.
- 🚗 **Route Playback:** simulate a drive along Apple Maps directions.
- 🧩 **Multi-Stop Routes:** move through more than two places in one drive.
- ⚡ **Speed Controls:** use route-estimated speed or set a custom speed.
- 🗺️ **Address Suggestions:** search suggestions while typing locations.
- 📊 **Live Trip Stats:** elapsed time, distance, speed, ETA, and destination.
- 🔔 **Drive Done Notification:** local alert when the route finishes.
- 📱 **Lock Screen Activity:** Live Activity for active location and drive status.
- 🎨 **Apple-Inspired UI:** clean map-first design with liquid-glass style panels.
- 🔒 **Local Device Flow:** pairing and location actions stay local to your setup.

---

## 🛠️ Troubleshooting

### Could Not Simulate Location, Error 3

Try this:

1. Turn Wi-Fi on.
2. Reconnect LocalDevVPN.
3. Wake and unlock the iPhone.
4. Reopen ALoco.
5. Tap **Connect** again.

### Address Search Is Empty

Search and route planning use Apple's MapKit services. The iPhone needs internet access for suggestions and directions.

### The App Expired

Personal Apple development builds expire. Reinstall ALoco from Xcode to refresh signing.

---

## 💻 Mac Preview

ALoco also includes an early native Mac preview in [Mac](Mac). It shows the laptop version of the liquid-glass ALoco interface, including Point and Routes modes.

The Mac preview is visual only. It does not connect to an iPhone or change iPhone location yet.

---

## 🧪 Development

Requirements:

- macOS with full Xcode installed.
- iOS platform support in Xcode.
- A physical iPhone for the main app.

Compile without signing:

```sh
bash build-unsigned.sh
```

Build the Mac preview:

```sh
cd Mac
zsh build-mac.sh
```

The bundled `idevice` static library targets physical iOS devices. Do not assume the main iPhone app links for the simulator.

---

## ⚖️ Legal And License

ALoco is licensed under **AGPL-3.0** because it is based on AGPL-licensed upstream work.

Upstream projects:

- [TLocation](https://github.com/truongkma/t-location)
- [StikDebug](https://github.com/StikDebug/StikDebug)
- [`idevice`](https://github.com/jkcoxson/idevice)

LocalDevVPN is separate and is not embedded in this project.

Use ALoco responsibly. Do not use it to mislead people, bypass consent, violate another app's terms, or create unsafe situations.
