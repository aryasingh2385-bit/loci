# Loci Desktop

Loci Desktop is a small app for Windows. It also runs on a Mac if you build it yourself. Plug in your iPhone, click a spot on the map,
click **Go here**, and the whole iPhone moves there. Click **Stop** to get the real location back.
Its **Setup** tab checks each step for you and also walks you through putting Loci on the
iPhone itself.

It looks like the iPhone app: black, white and grey, with search, saved places and a timer.

## Download

- **Windows:** get `Loci-Desktop-<version>-Windows-setup.exe` from the newest
  [Loci Desktop release](https://github.com/aryasingh2385-bit/loci/releases) (tags start with
  `desktop-v`). Also install [iTunes from apple.com](https://www.apple.com/itunes/), not the
  Microsoft Store one. It brings the driver that lets apps talk to an iPhone.
- **Mac:** build it yourself (below). macOS already has the iPhone driver.

## Setup tab

Each step shows a ✓ when it's done.

1. **Apple's phone support.** Windows needs iTunes from apple.com.
2. **Plug in and unlock** the iPhone.
3. **Trust this computer.** Click Trust, then tap Trust on the iPhone and enter the passcode.
4. **Developer Mode.** Click "Show the switch", then on the iPhone go to Settings ▸ Privacy &
   Security ▸ Developer Mode, turn it on and restart.
5. **Location access.** Click "Set up". It downloads Apple's developer image once and loads it onto
   the iPhone. Do this again after every iPhone restart.

The optional part gets the iPhone app going: install the newest Loci .ipa with Sideloadly, set up
[[Clash Mi]], and click **Save pairing file** to make a pairing file. Loci only needs it before iOS 27, or if pairing on the phone fails. Keep that file
private: it works like a key to your iPhone. Changing location from Loci Desktop itself needs neither
Clash Mi nor the pairing file.

## Good to know

- The fake location lasts while Loci Desktop is open and the iPhone stays connected. If the
  cable comes out, the iPhone goes back to its real location.
- Works with iOS 17 and newer through the same engine as the iPhone app
  ([idevice](https://github.com/jkcoxson/idevice)), with no admin rights. iPhones on iOS 16 or
  older need Xcode once to load the developer image.
- Search uses OpenStreetMap. The map is Esri's dark grey map (no key needed), with OpenStreetMap as a backup.

## Build it yourself

You need [Rust](https://rustup.rs) and [Node.js](https://nodejs.org).

```
cd desktop
npx @tauri-apps/cli@2 build
```

The installer ends up in `desktop/src-tauri/target/release/bundle/` (`nsis/` on Windows, `dmg/` on
Mac). GitHub builds the Windows version automatically on every change to `desktop/`.

## How it's made

- `desktop/src-tauri/src/device.rs`: talks to the iPhone (pairing, Developer Mode, developer
  image, location, RPPairing export).
- `desktop/ui/`: the window (plain HTML, CSS and JavaScript with Leaflet).
- Tauri 2 wraps both into one small app.

## Related
- [[README]] · [[Whole iPhone mode]] · [[Pairing file]] · [[CHANGELOG]]
- Up: [[Loci]]
