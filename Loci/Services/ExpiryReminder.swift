import Foundation
import UserNotifications

/// Reminds the person to reinstall Loci before its free-Apple-ID signature expires.
///
/// Schedules local notifications 1 day and 2 hours before the expiry date in the
/// app's provisioning profile. Re-run on every launch, so a fresh install
/// (new 7-day profile) replaces the old reminders.
enum ExpiryReminder {
    static let expiry: Date? = ProvisioningProfile.appExpirationDate()

    private static let identifiers = ["loci.expiry.1d", "loci.expiry.2h"]

    static func schedule() {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: identifiers)
        guard let expiry, expiry > Date() else { return }

        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
            guard granted else { return }
            let reminders: [(String, TimeInterval, String)] = [
                (identifiers[0], 24 * 3600, "Loci expires tomorrow"),
                (identifiers[1], 2 * 3600, "Loci expires in 2 hours"),
            ]
            for (id, before, title) in reminders {
                let fireAt = expiry.addingTimeInterval(-before)
                guard fireAt > Date() else { continue }
                let content = UNMutableNotificationContent()
                content.title = title
                content.body = "Plug your iPhone into the Mac and press Run in Xcode (or re-sign with Sideloadly) to renew it for another 7 days."
                content.sound = .default
                let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fireAt)
                let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
                center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
            }
        }
    }
}
