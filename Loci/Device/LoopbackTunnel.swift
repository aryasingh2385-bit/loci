import Darwin
import Foundation
import UIKit

/// Finds and controls the Clash Mi loopback tunnel. With the loopback profile
/// selected, Clash Mi routes the tunnel address (10.7.0.1 by default) back into
/// this iPhone, so Loci can reach the phone's own developer services.
enum LoopbackTunnel {
    static let defaultHost = "10.7.0.1"
    /// Loci's own URL scheme. Opening `loci://` brings Loci to the front.
    static let returnScheme = "loci"

    static let appStoreURL = URL(string: "https://apps.apple.com/app/clash-mi/id6744321968")!
    private static let appURL = URL(string: "clashmi://")!
    /// Clash Mi connects and stays on screen; it has no way to switch back by itself.
    private static let connectURL = URL(string: "clashmi://connect")!
    private static let disconnectURL = URL(string: "clashmi://disconnect")!
    /// Opens Clash Mi's "add profile" screen with StikDebug's loopback profile
    /// (tun loopback-address 10.7.0.1) filled in. `overwrite=false` asks Clash Mi not to
    /// put its own TUN settings over the profile, which can drop the loopback address.
    static let addProfileURL = URL(string: "clashmi://install-config?url=https%3A%2F%2Fraw.githubusercontent.com%2FStikDebug%2FStikDebug%2Fmain%2Floopback.yaml%3Foverwrite%3Dfalse&name=Loci")!

    /// Requires `clashmi` in LSApplicationQueriesSchemes.
    @MainActor static var isAppInstalled: Bool {
        UIApplication.shared.canOpenURL(appURL)
    }

    /// Opens Clash Mi so it connects, or its App Store page if it isn't installed.
    @MainActor static func openApp() {
        UIApplication.shared.open(isAppInstalled ? connectURL : appStoreURL)
    }

    /// If the tunnel is down and Loci is on screen, opens Clash Mi to connect it.
    /// Returns true when Clash Mi was opened.
    @MainActor
    static func connectIfNeeded(host: String) -> Bool {
        guard UIApplication.shared.applicationState == .active,
              isAppInstalled,
              !isRouted(to: host) else { return false }
        UIApplication.shared.open(connectURL)
        return true
    }

    /// If the tunnel is up and Loci is on screen, opens Clash Mi to disconnect it.
    @MainActor
    static func disconnectIfConnected(host: String) {
        guard UIApplication.shared.applicationState == .active,
              isAppInstalled,
              isRouted(to: host) else { return }
        UIApplication.shared.open(disconnectURL)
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
