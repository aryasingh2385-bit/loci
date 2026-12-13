import Foundation

/// Reads the expiry date from the app's `embedded.mobileprovision`.
///
/// Apps installed from Xcode or Sideloadly carry this file. With a free Apple ID
/// it expires 7 days after signing, and the app stops opening until it is
/// installed again. App Store / TestFlight builds don't have it.
public enum ProvisioningProfile {
    /// The profile is a signed CMS blob with a plain XML property list inside.
    public static func expirationDate(fromProfileData data: Data) -> Date? {
        guard let start = data.range(of: Data("<?xml".utf8)),
              let end = data.range(of: Data("</plist>".utf8), in: start.lowerBound..<data.endIndex)
        else { return nil }
        let plistData = data.subdata(in: start.lowerBound..<end.upperBound)
        guard let plist = try? PropertyListSerialization.propertyList(from: plistData, format: nil) as? [String: Any]
        else { return nil }
        return plist["ExpirationDate"] as? Date
    }

    /// Expiry of the running app's own profile, if it has one.
    public static func appExpirationDate(bundle: Bundle = .main) -> Date? {
        guard let url = bundle.url(forResource: "embedded", withExtension: "mobileprovision"),
              let data = try? Data(contentsOf: url) else { return nil }
        return expirationDate(fromProfileData: data)
    }

    /// "Expires in 5 days", "Expires in 7 hours", "Expired".
    public static func remainingText(until expiry: Date, now: Date = Date()) -> String {
        let seconds = expiry.timeIntervalSince(now)
        if seconds <= 0 { return "Expired" }
        let hours = Int(seconds / 3600)
        if hours < 24 { return hours <= 1 ? "Expires within an hour" : "Expires in \(hours) hours" }
        let days = hours / 24
        return days == 1 ? "Expires in 1 day" : "Expires in \(days) days"
    }
}
