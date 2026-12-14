# Signing and provisioning

Every app on an iPhone must be signed by a certificate Apple trusts for that device.

| | Free Apple ID | Apple Developer Program ($99/year) |
|---|---|---|
| App lifetime | 7 days, then reinstall | 1 year |
| Apps at once | 3 sideloaded apps | Unlimited |
| New app IDs | 10 per 7 days | Unlimited |
| Distribution | Your own devices only | TestFlight, App Store, ad hoc |

How it works with Loki:

1. **Xcode or Sideloadly** creates a development certificate and a provisioning profile for
   your bundle identifier and your iPhone. The profile lists which devices may run the app.
2. **Bundle identifier** must be unique to your account: change `com.example.loki` to
   something like `com.yourname.loki`.
3. **Trust** the developer on the phone once: *Settings ▸ General ▸ VPN & Device Management*.
4. **Developer Mode** (iOS 16+) must be on to run development-signed apps. Whole-iPhone mode
   also depends on it.
5. **Entitlements:** Loki needs none beyond what development signing adds automatically
   (`get-task-allow`). It uses no private or restricted entitlements.

Loki cannot be published on the App Store with whole-iPhone mode: that feature relies on
developer pairing and Developer Mode, which App Store apps can't use.

## Related
- [[Expiry reminders]] · [[Updating Loki]]
- [[SETUP-MAC]] · [[SETUP-WINDOWS]]
- Up: [[Loki]]
