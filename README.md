# Loki: Location Simulator for iPhone

Loki lets you pick any place on Earth and make your iPhone act as if it is there. You can do that
inside Loki only, or for the **whole iPhone** (Maps, Weather and every other app) through
Apple's own developer location service, the same one Xcode uses.

This README walks through everything from a brand-new setup to a working app. You don't need to
know how to code.

> **Use it only on your own iPhone.** Whole-iPhone mode uses Developer Mode and a pairing file
> that works like a key to your phone. Never share that file.

---

## Contents

1. [What Loki does](#1-what-loki-does)
2. [What you need](#2-what-you-need)
3. [Install with a Mac (recommended)](#3-install-with-a-mac-recommended)
4. [Install from Windows (no Mac)](#4-install-from-windows-no-mac)
5. [Turn on whole-iPhone mode](#5-turn-on-whole-iphone-mode)
6. [Using Loki](#6-using-loki)
7. [Every 7 days: renew the app](#7-every-7-days-renew-the-app)
8. [After the iPhone restarts](#8-after-the-iphone-restarts)
9. [Getting a new version](#9-getting-a-new-version)
10. [Troubleshooting](#10-troubleshooting)
11. [Removing Xcode from a borrowed Mac](#11-removing-xcode-from-a-borrowed-mac)
12. [Limits](#12-limits)
13. [For developers](#13-for-developers)

---

## 1. What Loki does

- **World map** with standard, hybrid and satellite styles, 3D, compass and scale.
- **Search with autocomplete** for countries, cities, streets, addresses and places. You can also
  paste coordinates or a Google/Apple Maps link into the search bar.
- **Drop a pin** by tapping the map. It shows latitude, longitude and the address.
- **Type coordinates** by hand, in formats like `37.33, -122.03` or `40°41'21"N 74°2'40"W`.
- **Saved places**: save, rename, reorder and delete. One tap jumps the simulation there.
- **Start / Stop Simulation** at a fixed spot, and **Move Here** to jump while running.
- **Routes**: import a GPX file, use one of the 4 built-in samples, or build a route from saved
  places. Play it at walking, running, cycling, driving or highway speed, with pause and loop.
- **Dynamic Island and Lock Screen**: while simulating, a Live Activity shows the place, how long
  it has been running, and whether it is Active, Paused or Reconnecting.
- **Expiry reminder**: shows when your free install expires and notifies you a day before.
- **GPX export** for Xcode, and a developer panel with live feeds and logs.

### Three modes

| Mode | What sees the fake location | What it needs |
|---|---|---|
| **Loki only** | Loki's own map and panels | Nothing |
| **Whole iPhone** | Every app on the iPhone | Developer Mode, a pairing file, and the free LocalDevVPN app |
| **Xcode / Simulator** | An app you are debugging, or the iOS Simulator | A Mac with Xcode |

---

## 2. What you need

- An **iPhone on iOS 17.4 or later** (built and tested on iOS 27).
- A **USB cable** for the iPhone.
- A **free Apple ID**. A paid developer account is not needed.
- **Either** a Mac (section 3) **or** a Windows PC (section 4). The Mac route is simpler, and you
  only need it for setup and renewing every 7 days.
- On the iPhone, the free **LocalDevVPN** app from the App Store, for whole-iPhone mode.

---

## 3. Install with a Mac (recommended)

### 3.1 Install Xcode

1. Install the Xcode version that matches your iPhone's iOS version. Get it from the Mac App
   Store, or for beta iOS versions from
   [developer.apple.com/download/applications](https://developer.apple.com/download/applications/)
   (sign in with any Apple ID). Example: iOS 27.3 needs Xcode 27.3.
2. Open Xcode once. Let it install its extra components, including the **iOS** platform.
3. Go to **Xcode ▸ Settings ▸ Accounts**, press **+**, choose **Apple ID** and sign in. You type
   your password into Xcode; it goes to Apple only.

The Mac's own Apple ID doesn't matter. Xcode keeps its own account list.

### 3.2 Download Loki

Open **Terminal** (press ⌘-Space and type Terminal) and paste:

```bash
cd ~
git clone https://github.com/aryasingh2385-bit/loki.git
cd loki
./scripts/fetch-idevice.sh
```

- If the Mac asks to install **Command Line Developer Tools**, click Install, then run the
  commands again.
- No git? On the GitHub page click **Code ▸ Download ZIP**, unzip it into your home folder,
  rename the folder to `loki`, then in Terminal run `cd ~/loki` and `./scripts/fetch-idevice.sh`.
- `fetch-idevice.sh` downloads the library that powers whole-iPhone mode. Without it Loki still
  works, but only in "Loki only" mode.

### 3.3 Set up signing (once)

Still in Terminal, in the `loki` folder (run this line on its own, because it may ask a question):

```bash
./scripts/setup-signing.sh
```

It finds your Team ID from the Apple ID you added to Xcode, and asks for a **bundle ID**. That's
a unique name for your copy of the app, such as `com.yourname.loki` (letters, numbers, dots).
It saves both in `Config/Local.xcconfig`, which only lives on your computer.

If it can't find your Team ID, press Enter to skip, then in Xcode pick your **Personal Team**
under *Signing & Capabilities* for the Loki target.

### 3.4 Prepare the iPhone

1. Plug the iPhone into the Mac, unlock it and tap **Trust**. Enter your passcode if asked.
2. Turn on **Settings ▸ Privacy & Security ▸ Developer Mode**. It appears near the bottom after
   the phone has been connected to Xcode. The phone restarts; tap **Turn On** afterwards.

### 3.5 Build and install

1. Run `open Loki.xcodeproj`, or double-click `Loki.xcodeproj` in Finder.
2. At the top of Xcode, choose your iPhone as the run destination.
3. Press **Run** (the ▶ button, or ⌘R). The first build takes a few minutes.
4. The first time, the phone blocks the app. Go to **Settings ▸ General ▸ VPN & Device
   Management**, tap your Apple ID, tap **Trust**, then press Run again.

Loki is now on your iPhone. When it asks, allow **Location** and **Notifications**.

Continue with [section 5](#5-turn-on-whole-iphone-mode) for whole-iPhone mode.

---

## 4. Install from Windows (no Mac)

Windows can't build iPhone apps, so GitHub builds Loki automatically. You sign and install that
build from Windows.

### 4.1 Install the tools on Windows

- **iTunes** and **iCloud** from apple.com (not the Microsoft Store versions). They provide the
  iPhone USB drivers.
- [**Sideloadly**](https://sideloadly.io), which signs and installs the app.
- [**idevice_pair** for Windows](https://github.com/jkcoxson/idevice_pair/releases), which makes
  the pairing file.

### 4.2 Download and install Loki

1. Download the newest **`loki-x.x.x.ipa`** (for example `loki-1.0.1.ipa`) from
   [Releases ▸ Latest](https://github.com/aryasingh2385-bit/loki/releases/latest).
2. Plug in the iPhone, unlock it and tap **Trust**.
3. Open Sideloadly, drag the `.ipa` in, enter your Apple ID and click **Start**. Your password
   goes to Apple only.
4. On the phone: **Settings ▸ General ▸ VPN & Device Management ▸ your Apple ID ▸ Trust**.
5. Turn on **Settings ▸ Privacy & Security ▸ Developer Mode**. The phone restarts.

Continue with [section 5](#5-turn-on-whole-iphone-mode).

---

## 5. Turn on whole-iPhone mode

Skip this if you only want "Loki only" mode.

### 5.1 Make the pairing file

1. Keep the iPhone plugged in and unlocked.
2. Open **idevice_pair** on the Mac or PC and pick your iPhone. It should show *Developer mode:
   Enabled*.
3. Under **Pairing file**, choose **Remote pairing** (also called RPPairing) and click
   **Create**. Approve any prompt on the phone.
4. Save the file.
5. Send it to the iPhone:
   - **Mac:** AirDrop it to the iPhone and choose **Loki**.
   - **Windows:** save it to iCloud Drive or OneDrive, or email it to yourself. On the iPhone,
     open Loki ▸ **Developer ▸ Whole-iPhone Setup ▸ Import File** and pick it.

Keep this file private. Delete the copy on the computer once Loki has it, or keep it somewhere safe.

### 5.2 Connect LocalDevVPN

1. Install **LocalDevVPN** from the App Store.
2. Open it and tap **Connect**. Allow the VPN configuration the first time.

After that, Loki handles it: when you start a whole-iPhone simulation and the VPN isn't connected,
Loki opens LocalDevVPN, which connects and switches straight back to Loki. You can also tap
**Connect LocalDevVPN** in Loki's Whole-iPhone Setup.

It doesn't send your traffic anywhere. It routes a local address back into the iPhone so Loki
can reach the phone's developer services.

### 5.3 Test and turn it on

1. In Loki, open **Developer ▸ Whole-iPhone Setup**.
2. Check that all steps show as done, then tap **Test Connection**.
3. When the test passes, switch on **Apply simulation to whole iPhone**.
4. On the main screen, the scope picker now offers **Whole iPhone**.

---

## 6. Using Loki

1. **Find a place:** search for it, tap the map to drop a pin, paste coordinates into the search
   bar, or tap **Coordinates** to type them.
2. **Choose the scope:** *Loki only* or *Whole iPhone* in the location card.
3. Tap **Start Simulation**. The banner turns on, and the Dynamic Island and Lock Screen show
   **Loki · Active** with the place and a running timer.
4. Open Apple Maps to check: your blue dot should be at the simulated place (Whole iPhone mode).
5. Pick another place and tap **Move Here** to jump without stopping.
6. **Routes:** tap **Route**, import a GPX file or pick a sample, choose a speed and tap Start.
7. Tap **Stop** to end. Your real location comes back within a few seconds, and Loki has
   LocalDevVPN disconnect and switch back (turn this off in Whole-iPhone Setup if you'd rather keep
   the VPN on).

### On mobile data (no Wi-Fi)

iOS only lets Loki open its connection to the iPhone's developer service when mobile data isn't the
only network. Once connected, the connection keeps working on mobile data. So when you start on
data only, Loki shows **Turn off Mobile Data for a moment**:

1. Swipe down to Control Center and turn **Mobile Data off**. Keep LocalDevVPN connected.
2. Within a few seconds Loki says **Connected. Turn Mobile Data back on**.
3. Turn Mobile Data back on. The simulation keeps running.

If the connection drops later while you're on data only, Loki asks again. On Wi-Fi none of this
is needed.

Tips:
- Keep Loki running in the background (don't swipe it away) while simulating the whole iPhone.
- Keep LocalDevVPN connected. If it drops, Loki reconnects it the next time you open Loki.
- Whole-iPhone mode affects every app, including Apple Maps and Google Maps. There is no way to keep
  your real location in some apps only. Tap Stop when you need real navigation.
- Save places you use often with the ☆ button on the location card; find them under **Saved**.

---

## 7. Every 7 days: renew the app

With a free Apple ID, iPhone apps you install yourself stop opening after **7 days**. Loki shows
the exact time under **Developer ▸ App signature**, and the Lock Screen card shows it as well.
It also notifies you **1 day** and **2 hours** before.

To renew:
- **Mac:** plug in the iPhone, open `Loki.xcodeproj` and press **Run**.
- **Windows:** run Sideloadly again with the newest `loki-x.x.x.ipa`. If you first installed from a Mac,
  open Sideloadly's **Advanced Options** and set the **Bundle ID** to the one you used there
  (e.g. `com.yourname.loki`). Otherwise you get a second copy of Loki without your pairing file and
  saved places. Sideloadly can also renew automatically over Wi-Fi while your PC is on.

Your saved places and pairing file are kept. With a paid Apple Developer account ($99/year),
installs last a year.

---

## 8. After the iPhone restarts

A restart clears the simulated location. To start again:

1. Open Loki and start a simulation. Loki opens LocalDevVPN to connect, and it switches back.

If **Test Connection** says Apple's location service isn't available, the phone's Developer Disk
Image needs mounting again after the restart:
- **Mac:** plug the iPhone in with Xcode open for a moment.
- **Windows:** install Python, then run
  `python -m pip install pymobiledevice3` and `pymobiledevice3 mounter auto-mount`.

---

## 9. Getting a new version

**Mac:** close Xcode, then in Terminal:

```bash
cd ~/loki
git pull
./scripts/fetch-idevice.sh
open Loki.xcodeproj
```

Plug in the iPhone and press Run. Your settings in `Config/Local.xcconfig` are kept.

> **Upgrading from a version before the Live Activity update?** You probably set Team and Bundle
> ID in Xcode, and `git pull` will refuse to overwrite that. Run these instead. `setup-signing.sh`
> reads your old values back:
> ```bash
> cd ~/loki
> git stash
> git pull
> ./scripts/setup-signing.sh
> ./scripts/fetch-idevice.sh
> open Loki.xcodeproj
> ```

**Windows:** download the newest `loki-x.x.x.ipa` from Releases and install it with Sideloadly.

From now on, don't change Team or Bundle Identifier in Xcode's *Signing & Capabilities*. Run
`./scripts/setup-signing.sh` instead.

---

## 10. Troubleshooting

| Problem | Fix |
|---|---|
| Xcode: *Signing for "Loki" requires a development team* | Add your Apple ID in Xcode ▸ Settings ▸ Accounts, then run `./scripts/setup-signing.sh`. |
| Xcode: *bundle identifier is not available* | Someone else uses that ID. Run `./scripts/setup-signing.sh` and choose a more unique bundle ID. |
| Xcode: *iOS xx is not installed* / phone shows as unsupported | Your Xcode is older than your iOS. Install the matching Xcode. |
| Phone says *Untrusted Developer* | Settings ▸ General ▸ VPN & Device Management ▸ your Apple ID ▸ Trust. |
| Loki won't open after a week | The 7-day signature expired. See section 7. |
| Developer Mode isn't in Settings | Plug the phone into the Mac with Xcode open, or install once with Sideloadly. It then appears. |
| Whole iPhone is greyed out | Import the pairing file (5.1). The build must also include the engine: run `./scripts/fetch-idevice.sh` before building. |
| Test Connection: tunnel not reachable | Open LocalDevVPN and tap Connect. |
| Test Connection: pairing rejected | Make a new **Remote pairing** file with idevice_pair and import it again. Resetting the phone or turning off Developer Mode invalidates the old one. |
| Test Connection: location service not available | Remount the Developer Disk Image (section 8). |
| No Dynamic Island / Lock Screen card | Settings ▸ Loki ▸ Live Activities must be on. iOS ends a Live Activity after about 8 hours; open Loki to bring it back. |
| On mobile data: *Turn off Mobile Data for a moment* | Normal. iOS won't open the connection on data only. Turn Mobile Data off in Control Center, wait for *Connected*, then turn it back on (section 6). |
| An app ignores the fake location | Some apps detect simulated locations. See section 12. |

---

## 11. Removing Xcode from a borrowed Mac

Once Loki is on your iPhone you don't need the Mac day to day. To clean up:

1. In Xcode, open **Settings ▸ Accounts**, select your Apple ID and press **−**.
2. Quit Xcode, then drag **Xcode** and **idevice_pair** from Applications to the Trash.
3. In Finder press ⇧⌘G, go to `~/Library/Developer` and delete that folder. It holds simulators
   and build files, often 20 GB or more.
4. Delete the `~/loki` folder and any saved pairing file, then empty the Trash.

To renew after that, use the Windows route (section 4), or reinstall Xcode.

---

## 12. Limits

- **Not an official iOS feature.** Whole-iPhone mode depends on Developer Mode and Apple's
  developer services. An iOS update can break it until Loki is updated.
- **Apps can tell.** Every simulated fix is marked by iOS as simulated by software. Apps that
  check (many games, some banking and delivery apps) can refuse it. Loki doesn't hide this.
- **Loki must stay running** in the background, with LocalDevVPN connected, for the whole-iPhone
  location to keep updating. A phone restart clears it.
- **Free Apple ID:** 7-day installs, at most 3 sideloaded apps at once, and 10 new app IDs per
  week. Loki uses 2 app IDs: the app and its Live Activity.
- **Not for the App Store.** Apple wouldn't allow whole-iPhone mode there.
- Use it on your own device, and respect the rules of the apps and services you use.

More detail: [docs/CAPABILITIES.md](docs/CAPABILITIES.md). Signing explained:
[docs/SIGNING.md](docs/SIGNING.md). GPX testing: [docs/GPX.md](docs/GPX.md).

---

## 13. For developers

- **Stack:** SwiftUI, MapKit, CoreLocation, ActivityKit/WidgetKit. iOS 17+, Swift 5 mode, no
  package dependencies. Whole-iPhone mode links the MIT-licensed
  [idevice](https://github.com/jkcoxson/idevice) Rust library (v0.1.68) as a static library.
- **CI:** [.github/workflows/build.yml](.github/workflows/build.yml) runs on every push to a
  macOS runner. It builds idevice for iPhone and the Simulator, runs the unit tests in the iOS
  Simulator, builds an unsigned `loki-<version>.ipa`, and on `main` publishes it with `idevice-vendor.zip`
  as release `v<version>`. The version lives in `Config/Version.xcconfig`.
- **Build idevice yourself** (needs Rust): `./scripts/build-idevice.sh`.
- **Regenerate the Xcode project** (needs `gem install xcodeproj`):
  `ruby scripts/generate-project.rb .`
- **iOS Simulator locations:** `./scripts/simulate.sh` wraps `xcrun simctl location`.

### Project layout

| Folder | What's in it |
|---|---|
| `Loki/Core` | Pure Swift: coordinate parsing, GPX, route timing, update policy, profile expiry (unit tested) |
| `Loki/App`, `Loki/Views`, `Loki/Services`, `Loki/Models`, `Loki/Support` | The SwiftUI app |
| `Loki/Device` | Whole-iPhone engine: pairing store, tunnel check, idevice bridge, controller |
| `Loki/Shared` | Live Activity data, compiled into the app and the widget |
| `LokiWidgets` | The Live Activity UI (Dynamic Island and Lock Screen) |
| `LokiTests` | Unit tests |
| `Config` | `Signing.xcconfig` defaults; your own `Local.xcconfig` (git-ignored) |
| `Vendor/idevice` | Where the idevice library goes (downloaded, not committed) |
| `scripts` | Fetch/build idevice, signing setup, project generator, simctl helper |
| `docs` | Setup guides, signing, GPX, capabilities |

---

## Related notes
Opening this folder in Obsidian? Start at [[Loki]]. Also: [[CHANGELOG]] · [[ARCHITECTURE]] ·
[[Whole iPhone mode]] · [[Loki only mode]] · [[Live Activity]] · [[Mobile data]] · [[LocalDevVPN]] ·
[[Pairing file]] · [[Updating Loki]] · [[SETUP-MAC]] · [[SETUP-WINDOWS]] · [[SIGNING]] · [[GPX]] · [[CAPABILITIES]]
