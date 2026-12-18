import Darwin
import Foundation
import UIKit

/// Detects the loopback tunnel, which routes the tunnel address (10.7.0.1 by
/// default) back into this iPhone so Loci can reach the phone's own developer
/// services. LocalDevVPN or Clash Mi (with the loopback profile) provides it.
enum LoopbackTunnel {
    static let defaultHost = "10.7.0.1"
    /// Loci's own URL scheme, which LocalDevVPN calls after connecting.
    static let returnScheme = "loci"
    @MainActor private static var lastAutoConnect: Date = .distantPast

    /// The VPN apps Loci can switch on and off. Both schemes must be listed in
    /// LSApplicationQueriesSchemes.
    enum App {
        case localDevVPN, clashMi

        var name: String {
            switch self {
            case .localDevVPN: return "LocalDevVPN"
            case .clashMi: return "Clash Mi"
            }
        }

        var appStoreURL: URL {
            switch self {
            case .localDevVPN: return URL(string: "https://apps.apple.com/app/localdevvpn/id6755608044")!
            case .clashMi: return URL(string: "https://apps.apple.com/app/clash-mi/id6744321968")!
            }
        }

        fileprivate var probeURL: URL {
            switch self {
            case .localDevVPN: return URL(string: "localdevvpn://")!
            case .clashMi: return URL(string: "clashmi://")!
            }
        }

        /// LocalDevVPN connects, then opens `loci://` to bring the person back.
        /// Clash Mi connects and stays on screen; the person taps back to Loci.
        var connectURL: URL {
            switch self {
            case .localDevVPN: return URL(string: "localdevvpn://enable?scheme=\(LoopbackTunnel.returnScheme)")!
            case .clashMi: return URL(string: "clashmi://connect?background=true")!
            }
        }

        var disconnectURL: URL {
            switch self {
            case .localDevVPN: return URL(string: "localdevvpn://disable?scheme=\(LoopbackTunnel.returnScheme)")!
            case .clashMi: return URL(string: "clashmi://disconnect?background=true")!
            }
        }

        /// Imports StikDebug's loopback profile (tun loopback-address 10.7.0.1) into Clash Mi.
        static let clashMiProfileURL = URL(string: "clashmi://install-config?url=https%3A%2F%2Fraw.githubusercontent.com%2FStikDebug%2FStikDebug%2Frefs%2Fheads%2Fmain%2Floopback.yaml&name=loopback.yaml")!
    }

    /// The installed VPN app Loci drives: LocalDevVPN first, then Clash Mi.
    @MainActor static var installedApp: App? {
        [App.localDevVPN, .clashMi].first { UIApplication.shared.canOpenURL($0.probeURL) }
    }

    @MainActor static var isAppInstalled: Bool { installedApp != nil }

    /// Opens the installed VPN app so it connects, or LocalDevVPN's App Store page.
    @MainActor static func openApp() {
        UIApplication.shared.open(installedApp?.connectURL ?? App.localDevVPN.appStoreURL)
    }

    /// If the tunnel is down and Loci is on screen, opens the VPN app to connect it.
    /// At most once every 30 seconds, so a failing VPN can't bounce the person
    /// between apps. Returns true when the VPN app was opened.
    @MainActor @discardableResult
    static func connectIfNeeded(host: String) -> Bool {
        guard UIApplication.shared.applicationState == .active,
              let app = installedApp,
              !isRouted(to: host),
              Date().timeIntervalSince(lastAutoConnect) > 30 else { return false }
        lastAutoConnect = Date()
        UIApplication.shared.open(app.connectURL)
        return true
    }

    /// If the tunnel is up and Loci is on screen, opens the VPN app to disconnect it.
    /// Returns true when it was opened.
    @MainActor @discardableResult
    static func disconnectIfConnected(host: String) -> Bool {
        guard UIApplication.shared.applicationState == .active,
              let app = installedApp,
              isRouted(to: host) else { return false }
        UIApplication.shared.open(app.disconnectURL)
        return true
    }

    /// True when traffic to `host` would leave through a VPN (utun/ipsec) interface.
    static func isRouted(to host: String) -> Bool {
        guard let source = sourceAddress(towards: host) else { return false }
        return tunnelInterfaceNames(owning: source).contains { $0.hasPrefix("utun") || $0.hasPrefix("ipsec") }
    }

    /// Asks the kernel which local address it would use to reach `host`.
    /// A UDP `connect` only selects a route; no packet is sent.
    private static func sourceAddress(towards host: String) -> String? {
        let fd = socket(AF_INET, SOCK_DGRAM, IPPROTO_UDP)
        guard fd >= 0 else { return nil }
        defer { close(fd) }

        var remote = sockaddr_in()
        remote.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        remote.sin_family = sa_family_t(AF_INET)
        remote.sin_port = in_port_t(9).bigEndian
        guard host.withCString({ inet_pton(AF_INET, $0, &remote.sin_addr) }) == 1 else { return nil }

        let connected = withUnsafePointer(to: &remote) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                connect(fd, $0, socklen_t(MemoryLayout<sockaddr_in>.size))
            }
        }
        guard connected == 0 else { return nil }

        var local = sockaddr_in()
        var length = socklen_t(MemoryLayout<sockaddr_in>.size)
        let named = withUnsafeMutablePointer(to: &local) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { getsockname(fd, $0, &length) }
        }
        guard named == 0 else { return nil }
        return ipv4String(local.sin_addr)
    }

    private static func tunnelInterfaceNames(owning address: String) -> [String] {
        var head: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&head) == 0, let first = head else { return [] }
        defer { freeifaddrs(head) }
        var names: [String] = []
        var cursor: UnsafeMutablePointer<ifaddrs>? = first
        while let entry = cursor {
            defer { cursor = entry.pointee.ifa_next }
            guard let addr = entry.pointee.ifa_addr, addr.pointee.sa_family == sa_family_t(AF_INET) else { continue }
            let ipv4 = addr.withMemoryRebound(to: sockaddr_in.self, capacity: 1) { $0.pointee.sin_addr }
            if ipv4String(ipv4) == address {
                names.append(String(cString: entry.pointee.ifa_name))
            }
        }
        return names
    }

    private static func ipv4String(_ address: in_addr) -> String? {
        var copy = address
        var buffer = [CChar](repeating: 0, count: Int(INET_ADDRSTRLEN))
        guard inet_ntop(AF_INET, &copy, &buffer, socklen_t(INET_ADDRSTRLEN)) != nil else { return nil }
        return String(cString: buffer)
    }
}
