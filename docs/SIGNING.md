# Signing and provisioning

Every app on an iPhone has to be signed with a certificate Apple trusts for that device.

| | Free Apple ID | Apple Developer Program ($99/year) |
|---|---|---|
| App lifetime | 7 days, then reinstall | 1 year |
| Apps at once | 3 sideloaded apps | Unlimited |
| New app IDs | 10 per 7 days | Unlimited |
| Distribution | Your own devices only | TestFlight, App Store, ad hoc |

With Loci, Xcode or Sideloadly creates a development certificate and a provisioning profile for
your bundle identifier and your iPhone. The profile lists the devices allowed to run the app.

The bundle identifier has to be unique to your account, so use something like `com.yourname.loci`. On a Mac,
`./scripts/setup-signing.sh` sets it; on Windows it's under Sideloadly's Advanced Options. Keep using the same one afterwards, or a reinstall becomes a second copy
of the app.

You trust the developer on the phone once, in *Settings ▸ General ▸ VPN & Device Management*.
Developer Mode (iOS 16+) has to be on to run development-signed apps, and whole-iPhone mode needs
it too.

Loci needs no entitlements beyond `get-task-allow`, which development signing adds automatically.
It uses no private or restricted entitlements.

Loci can't go on the App Store with whole-iPhone mode, because that feature relies on developer
pairing and Developer Mode, which App Store apps can't use.

## Related
- [[Expiry reminders]] · [[Updating Loci]]
- [[SETUP-MAC]] · [[SETUP-WINDOWS]]
- Up: [[Loci]]
