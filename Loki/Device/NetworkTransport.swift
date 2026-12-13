import Foundation
import Network

/// Watches which real networks the iPhone has (Wi-Fi, mobile data), ignoring VPNs.
///
/// Why it matters: iOS's remote-pairing service refuses NEW connections when mobile
/// data is the only network. A session that is already open keeps working when
/// mobile data comes back. So on data only, Loki asks the person to turn mobile
/// data off for a moment, connects, and then says to turn it back on.
@MainActor
final class NetworkTransport: ObservableObject {
    @Published private(set) var wifiAvailable = false
    @Published private(set) var cellularAvailable = false

    /// Called on the main actor whenever either value changes.
    var onChange: (() -> Void)?

    /// Mobile data is the only real network, so a new developer session can't open.
    var isCellularOnly: Bool { cellularAvailable && !wifiAvailable }

    private let wifi = NWPathMonitor(requiredInterfaceType: .wifi)
    private let cellular = NWPathMonitor(requiredInterfaceType: .cellular)
    private let queue = DispatchQueue(label: "loki.network-transport")

    init() {
        wifi.pathUpdateHandler = { [weak self] path in
            let up = path.status == .satisfied
            Task { @MainActor in self?.update(wifi: up) }
        }
        cellular.pathUpdateHandler = { [weak self] path in
            let up = path.status == .satisfied
            Task { @MainActor in self?.update(cellular: up) }
        }
        wifi.start(queue: queue)
        cellular.start(queue: queue)
    }

    deinit {
        wifi.cancel()
        cellular.cancel()
    }

    private func update(wifi: Bool? = nil, cellular: Bool? = nil) {
        var changed = false
        if let wifi, wifi != wifiAvailable { wifiAvailable = wifi; changed = true }
        if let cellular, cellular != cellularAvailable { cellularAvailable = cellular; changed = true }
        if changed { onChange?() }
    }
}
