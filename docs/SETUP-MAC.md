# Install Loki from a Mac (recommended)

This is the simplest path. Xcode signs and installs the app, and it also prepares the phone's
developer services every time the iPhone is plugged in.

**You need:** a Mac running macOS 26.6 or later, about 40 GB free, a USB cable, and a free Apple ID.

## 1. Install Xcode

Your Xcode must support your iPhone's iOS version. For iOS 27.3 use **Xcode 27.3**, from
[developer.apple.com/download/applications](https://developer.apple.com/download/applications/)
(sign in with any Apple ID), or the Mac App Store when it reaches 27.3. Open it once and let it
install its components, including the iOS platform.

## 2. Get the project

In Terminal:

```bash
git clone https://github.com/aryasingh2385-bit/loki.git
cd loki
./scripts/fetch-idevice.sh      # downloads the prebuilt whole-iPhone library from the latest release
open Loki.xcodeproj
```

You can skip `fetch-idevice.sh`. Loki still builds, but whole-iPhone mode will say it isn't
included in the build.

## 3. Sign with your Apple ID

1. *Xcode ▸ Settings ▸ Accounts ▸ +* and add your Apple ID.
2. Select the **Loki** project ▸ **Loki** target ▸ *Signing & Capabilities*.
   Tick *Automatically manage signing*, set **Team** to *(Personal Team)*, and change the
   **Bundle Identifier** to something unique such as `com.yourname.loki`.

## 4. Prepare the iPhone

1. Plug it into the Mac, unlock it and tap **Trust**.
2. Turn on **Settings ▸ Privacy & Security ▸ Developer Mode** (it appears after the phone has
   been connected to Xcode). The phone restarts; confirm *Turn On* afterwards.

## 5. Run

Choose your iPhone in Xcode's toolbar and press **Run (⌘R)**. The first launch is blocked until
you trust the developer: **Settings ▸ General ▸ VPN & Device Management ▸ your Apple ID ▸ Trust**.
Press Run again.

## 6. Turn on whole-iPhone mode

1. **Pairing file:** open **idevice_pair** for macOS
   ([download](https://github.com/jkcoxson/idevice_pair/releases)) with the phone plugged in,
   choose **RPPairing**, and save the file. AirDrop it to the iPhone and choose **Loki**, or save
   it to Files and use *Import File* in Loki.
2. **LocalDevVPN:** open it on the iPhone and tap Connect.
3. In Loki: **Developer ▸ Whole-iPhone Setup ▸ Test Connection**, then switch on
   *Apply simulation to whole iPhone*.
4. Pick a place and tap **Start Simulation**. Open Apple Maps to check that it moved.

**After the iPhone restarts**, plug it into the Mac with Xcode open once. Xcode re-mounts the
Developer Disk Image that Apple's location service needs.

## Every 7 days

Apps signed with a free Apple ID expire after 7 days. Plug in and press Run again; your saved
places and pairing file are kept.
