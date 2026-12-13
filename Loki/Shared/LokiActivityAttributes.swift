import ActivityKit
import Foundation

/// Shared between the app and the LokiWidgets extension: what the Live Activity
/// (Dynamic Island + Lock Screen) shows while a simulation runs.
struct LokiActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        enum Status: String, Codable, Hashable {
            case active, paused, finished, connecting, reconnecting, needsDataOff

            var label: String {
                switch self {
                case .active: return "Active"
                case .paused: return "Paused"
                case .finished: return "Route finished"
                case .connecting: return "Connecting"
                case .reconnecting: return "Reconnecting"
                case .needsDataOff: return "Mobile data off to connect"
                }
            }
        }

        /// Place name, e.g. "Shibuya, Tokyo".
        var place: String
        /// Second line: coordinates, or route progress.
        var detail: String
        var status: Status
        /// True when the location is applied to the whole iPhone, false for Loki only.
        var wholeIPhone: Bool
        /// When this simulation session started; the timer counts up from here.
        var startedAt: Date
        /// When the app's signature expires (free Apple ID: 7 days), if known.
        var expiresAt: Date?
    }
}
