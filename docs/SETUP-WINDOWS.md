# Install Loki from Windows (no Mac)

Windows can't compile iPhone apps, so GitHub builds Loki on a macOS server every time code is
pushed. You install that build from Windows.

**You need:** Windows 10 or 11, a USB cable, a free Apple ID, and these installs:

- **iTunes** and **iCloud** from Apple's website (not the Microsoft Store versions), for the
  iPhone USB drivers.
- [Sideloadly](https://sideloadly.io) to sign and install the app.
- [idevice_pair for Windows](https://github.com/jkcoxson/idevice_pair/releases) for the pairing file.

## 1. Download the app

Open the repository's **Releases** page and download the newest `loki-x.x.x.ipa` from the release marked *Latest*. It is unsigned; Sideloadly
signs it with your Apple ID.

## 2. Install with Sideloadly

1. Plug in the iPhone, unlock it and tap **Trust**.
2. Open Sideloadly, drag the `.ipa` in, enter your Apple ID and click **Start**. Your password
   goes to Apple, not to Loki or Claude.
3. On the phone: **Settings ▸ General ▸ VPN & Device Management ▸ your Apple ID ▸ Trust**.
4. Turn on **Settings ▸ Privacy & Security ▸ Developer Mode** and restart.

## 3. Whole-iPhone mode

1. Run **idevice_pair**, choose **RPPairing**, save the file and send it to the iPhone (email,
   iCloud Drive or OneDrive). Open it in Loki, or use *Import File* in Loki's setup screen.
2. Connect **LocalDevVPN** on the phone.
3. Loki ▸ **Developer ▸ Whole-iPhone Setup ▸ Test Connection**.

If the test says the location service isn't available, the Developer Disk Image isn't mounted
(this resets when the phone restarts). From Windows you can mount it with
[pymobiledevice3](https://github.com/doronz88/pymobiledevice3):

```powershell
python -m pip install pymobiledevice3
pymobiledevice3 mounter auto-mount
```

## Every 7 days

Free Apple ID installs expire after 7 days. Re-run Sideloadly with the same IPA (or a newer one
from Releases). Data inside Loki is kept when you install over the old copy.

## Changing the code from Windows

Edit with Claude Code, commit and push. The **Build Loki** workflow under the repository's
*Actions* tab compiles it, runs the tests and publishes a new `loki-<version>.ipa` release
when the push is on `main`.

## Related
- [[SIGNING]] · [[Pairing file]] · [[LocalDevVPN]] · [[Updating Loki]]
- Other way: [[SETUP-MAC]]
- Up: [[Loki]]
