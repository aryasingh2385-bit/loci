import Dispatch
import Foundation
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif
#if canImport(idevice)
import idevice
#endif

/// Errors from the device-wide engine, written for the person using the app.
enum DeviceEngineError: LocalizedError, Equatable {
    case notInThisBuild
    case noPairingFile
    case invalidAddress(String)
    case pairingUnreadable(String)
    case tunnel(String)
    case developerServices(String)
    case locationService(String)
    case setFailed(String)
    case clearFailed(String)
    /// The iPhone restarted since Apple's developer image was last loaded.
    case imageMissing
    case imageFailed(String)
    case pairingFailed(String)

    var errorDescription: String? {
        switch self {
        case .notInThisBuild:
            return "This build of Loci doesn't include the device engine. Install the IPA from the cloud build."
        case .noPairingFile:
            return "Pair Loci with this iPhone first, in Whole iPhone setup."
        case .invalidAddress(let host):
            return "“\(host)” isn't a valid tunnel address. The loopback profile uses 10.7.0.1."
        case .pairingUnreadable(let detail):
            return "The pairing file couldn't be read. Pair again in Whole iPhone setup. (\(detail))"
        case .tunnel(let detail):
            return "Couldn't open the developer tunnel. Check that Clash Mi is connected with the loopback profile selected, and that Developer Mode is on. On mobile data only, turn Mobile Data off for a moment while Loci connects, then back on. (\(detail))"
        case .developerServices(let detail):
            return "The tunnel opened but developer services didn't answer. (\(detail))"
        case .locationService(let detail):
            return "Apple's location service didn't start. Try again, and restart the iPhone if it keeps happening. (\(detail))"
        case .setFailed(let detail):
            return "The phone rejected the simulated location. (\(detail))"
        case .clearFailed(let detail):
            return "Couldn't clear the simulated location. Restarting the iPhone also clears it. (\(detail))"
        case .imageMissing:
            return "Apple's developer image isn't loaded. Open Whole iPhone setup and test the connection to load it."
        case .imageFailed(let detail):
            return "Couldn't load Apple's developer image. Keep the iPhone unlocked and online, then try again. If it keeps failing, use Loci Desktop, or plug into a Mac with Xcode open once. (\(detail))"
        case .pairingFailed(let detail):
            return "Pairing couldn't start. (\(detail))"
        }
    }
}

/// Talks to Apple's developer location-simulation service (DVT `LocationSimulation`)
/// on this same iPhone, through the Clash Mi loopback tunnel, using the idevice
/// library. This is the mechanism Xcode's "Simulate Location" uses; it changes the
/// location that `locationd` reports to every app until it is cleared or the
/// session closes.
///
/// All idevice calls block, so they run one at a time on a private serial queue.
final class DeveloperLocationService: @unchecked Sendable {

    /// Where the iPhone's remote-pairing service answered last time. iOS can move it.
    private static let portKey = "loci.device.pairingPort"
    /// A full port scan takes a while, so retries after a failed one wait this long.
    private static let scanPause: TimeInterval = 60
    private var lastScanFailure: Date?

    static var isIncludedInBuild: Bool {
        #if canImport(idevice)
        return true
        #else
        return false
        #endif
    }

    private let queue = DispatchQueue(label: "loci.device-location", qos: .userInitiated)

    #if canImport(idevice)
    private var adapter: OpaquePointer?
    private var handshake: OpaquePointer?
    private var server: OpaquePointer?
    private var simulation: OpaquePointer?
    #endif

    /// True while a location-simulation session is open.
    var isConnected: Bool {
        queue.sync {
            #if canImport(idevice)
            return simulation != nil
            #else
            return false
            #endif
        }
    }

    /// Opens the tunnel and the location service without changing the location.
    func connect(pairingFile: URL, host: String) async throws {
        try await run { try self.connectLocked(pairingFile: pairingFile, host: host) }
    }

    /// Sets the device-wide location, connecting first if needed. If an existing
    /// session has gone stale it reconnects once.
    func setLocation(latitude: Double, longitude: Double, pairingFile: URL, host: String) async throws {
        try await run {
            do {
                try self.connectLocked(pairingFile: pairingFile, host: host)
                try self.setLocked(latitude: latitude, longitude: longitude)
            } catch let error as DeviceEngineError {
                // A dropped tunnel surfaces as a failed set: rebuild once and retry.
                guard case .setFailed = error else { throw error }
                self.disconnectLocked()
                try self.connectLocked(pairingFile: pairingFile, host: host)
                try self.setLocked(latitude: latitude, longitude: longitude)
            }
        }
    }

    /// Clears the simulated location (the phone returns to real GPS) and closes the
    /// session, reconnecting first if it was lost.
    func clear(pairingFile: URL, host: String) async throws {
        try await run {
            try self.connectLocked(pairingFile: pairingFile, host: host)
            try self.clearLocked()
        }
    }

    /// Loads Apple's developer image, unless it's already there. Needs the internet,
    /// because Apple signs the image for this iPhone.
    func loadImage(_ image: DeveloperImage, pairingFile: URL, host: String) async throws {
        try await run { try self.loadImageLocked(image, pairingFile: pairingFile, host: host) }
    }

    func disconnect() {
        queue.async { self.disconnectLocked() }
    }

    // MARK: - Queue bridge

    private func run(_ work: @escaping () throws -> Void) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            queue.async {
                do {
                    try work()
                    continuation.resume()
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    // MARK: - idevice

    #if canImport(idevice)

    /// Converts an idevice error into text and frees it. Returns nil for success.
    static func consume(_ error: UnsafeMutablePointer<IdeviceFfiError>?) -> String? {
        guard let error else { return nil }
        defer { idevice_error_free(error) }
        let message = error.pointee.message.map { String(cString: $0) } ?? "unknown error"
        return "\(message), code \(error.pointee.code)"
    }

    private func connectLocked(pairingFile: URL, host: String) throws {
        if simulation != nil { return }
        try openTunnelLocked(pairingFile: pairingFile, host: host)

        // Both services are part of Apple's developer image, so either can be the first to fail.
        var newServer: OpaquePointer?
        if let message = DeveloperLocationService.consume(remote_server_connect_rsd(adapter, handshake, &newServer)) {
            let missing = !isImageLoadedLocked()
            disconnectLocked()
            throw missing ? DeviceEngineError.imageMissing : DeviceEngineError.developerServices(message)
        }
        server = newServer

        var newSimulation: OpaquePointer?
        if let message = DeveloperLocationService.consume(location_simulation_new(server, &newSimulation)) {
            let missing = !isImageLoadedLocked()
            disconnectLocked()
            throw missing ? DeviceEngineError.imageMissing : DeviceEngineError.locationService(message)
        }
        simulation = newSimulation
    }

    private func openTunnelLocked(pairingFile: URL, host: String) throws {
        disconnectLocked()

        var address = sockaddr_in()
        #if canImport(Darwin)
        address.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        #endif
        address.sin_family = sa_family_t(AF_INET)
        address.sin_port = pairingPort(host: host).bigEndian
        let parsed = host.withCString { inet_pton(AF_INET, $0, &address.sin_addr) }
        guard parsed == 1 else { throw DeviceEngineError.invalidAddress(host) }

        guard FileManager.default.fileExists(atPath: pairingFile.path) else { throw DeviceEngineError.noPairingFile }
        var pairing: OpaquePointer?
        if let message = DeveloperLocationService.consume(pairingFile.path.withCString { rp_pairing_file_read($0, &pairing) }) {
            throw DeviceEngineError.pairingUnreadable(message)
        }
        guard let pairing else { throw DeviceEngineError.pairingUnreadable("empty file") }
        defer { rp_pairing_file_free(pairing) }

        var newAdapter: OpaquePointer?
        var newHandshake: OpaquePointer?
        let tunnelError = withUnsafePointer(to: &address) { pointer in
            pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) { socketAddress in
                "Loci".withCString { hostname in
                    tunnel_create_rppairing(socketAddress,
                                            socklen_t(MemoryLayout<sockaddr_in>.size),
                                            hostname,
                                            pairing,
                                            nil,
                                            nil,
                                            &newAdapter,
                                            &newHandshake)
                }
            }
        }
        if let message = DeveloperLocationService.consume(tunnelError) {
            throw DeviceEngineError.tunnel(message)
        }
        adapter = newAdapter
        handshake = newHandshake
        // pair-verify can refresh the pairing record; keep the file current.
        _ = DeveloperLocationService.consume(pairingFile.path.withCString { rp_pairing_file_write(pairing, $0) })
    }

    /// Asks over the open tunnel. When the iPhone won't say, this returns true, so the
    /// original error is shown.
    private func isImageLoadedLocked() -> Bool {
        var mounter: OpaquePointer?
        guard DeveloperLocationService.consume(image_mounter_connect_rsd(adapter, handshake, &mounter)) == nil,
              let mounter else { return true }
        defer { image_mounter_free(mounter) }
        return DeveloperLocationService.hasImage(mounter)
    }

    /// The iPhone answers with the image's signature, or with an error when there is none.
    private static func hasImage(_ mounter: OpaquePointer) -> Bool {
        var signature: UnsafeMutablePointer<UInt8>?
        var length = 0
        guard consume(image_mounter_lookup_image(mounter, "Personalized", &signature, &length)) == nil else { return false }
        if let signature { idevice_data_free(signature, UInt(length)) }
        return length > 0
    }

    private func loadImageLocked(_ image: DeveloperImage, pairingFile: URL, host: String) throws {
        try openTunnelLocked(pairingFile: pairingFile, host: host)
        // The tunnel's list of services is from before the image, so connect again afterwards.
        defer { disconnectLocked() }
        if isImageLoadedLocked() { return }

        var mounter: OpaquePointer?
        if let message = DeveloperLocationService.consume(image_mounter_connect_rsd(adapter, handshake, &mounter)) {
            throw DeviceEngineError.imageFailed(message)
        }
        guard let mounter else { throw DeviceEngineError.imageFailed("no image service") }
        defer { image_mounter_free(mounter) }
        // idevice wants the iPhone's details asked for after the image service is open.
        let chip = try chipIDLocked()

        let error = image.image.withUnsafeBytes { disk in
            image.trustCache.withUnsafeBytes { trust in
                image.manifest.withUnsafeBytes { manifest in
                    image_mounter_mount_personalized_rsd(
                        mounter, adapter, handshake,
                        disk.bindMemory(to: UInt8.self).baseAddress, disk.count,
                        trust.bindMemory(to: UInt8.self).baseAddress, trust.count,
                        manifest.bindMemory(to: UInt8.self).baseAddress, manifest.count,
                        nil, chip)
                }
            }
        }
        if let message = DeveloperLocationService.consume(error) { throw DeviceEngineError.imageFailed(message) }
    }

    /// Apple signs the image for one chip.
    private func chipIDLocked() throws -> UInt64 {
        var lockdown: OpaquePointer?
        if let message = DeveloperLocationService.consume(lockdownd_connect_rsd(adapter, handshake, &lockdown)) {
            throw DeviceEngineError.imageFailed(message)
        }
        guard let lockdown else { throw DeviceEngineError.imageFailed("no device info") }
        defer { lockdownd_client_free(lockdown) }
        var value: plist_t?
        if let message = DeveloperLocationService.consume(lockdownd_get_value(lockdown, "UniqueChipID", nil, &value)) {
            throw DeviceEngineError.imageFailed(message)
        }
        guard let value else { throw DeviceEngineError.imageFailed("no chip ID") }
        defer { plist_free(value) }
        var chip: UInt64 = 0
        plist_get_uint_val(value, &chip)
        guard chip != 0 else { throw DeviceEngineError.imageFailed("no chip ID") }
        return chip
    }

    /// The port to connect to. Falls back to the default, so a failure is reported as before.
    private func pairingPort(host: String) -> UInt16 {
        let defaults = UserDefaults.standard
        let lastKnown = UInt16(exactly: defaults.integer(forKey: Self.portKey)).flatMap { $0 == 0 ? nil : $0 }
        var finder = PairingPortFinder(host: host)
        if let lastScanFailure, Date().timeIntervalSince(lastScanFailure) < Self.scanPause { finder.scanLimit = 0 }
        if let port = finder.find(lastKnown: lastKnown) {
            defaults.set(Int(port), forKey: Self.portKey)
            lastScanFailure = nil
            return port
        }
        if finder.scanLimit > 0 { lastScanFailure = Date() }
        return PairingPortFinder.defaultPort
    }

    private func setLocked(latitude: Double, longitude: Double) throws {
        guard let simulation else { throw DeviceEngineError.setFailed("not connected") }
        if let message = DeveloperLocationService.consume(location_simulation_set(simulation, latitude, longitude)) {
            throw DeviceEngineError.setFailed(message)
        }
    }

    private func clearLocked() throws {
        guard let simulation else { return }
        let message = DeveloperLocationService.consume(location_simulation_clear(simulation))
        disconnectLocked()
        if let message { throw DeviceEngineError.clearFailed(message) }
    }

    /// Frees in reverse order of creation. The location client borrows the remote
    /// server, so it must go first.
    private func disconnectLocked() {
        if let simulation { location_simulation_free(simulation) }
        if let server { remote_server_free(server) }
        if let handshake { rsd_handshake_free(handshake) }
        if let adapter { adapter_free(adapter) }
        simulation = nil
        server = nil
        handshake = nil
        adapter = nil
    }

    #else

    private func connectLocked(pairingFile: URL, host: String) throws { throw DeviceEngineError.notInThisBuild }
    private func loadImageLocked(_ image: DeveloperImage, pairingFile: URL, host: String) throws { throw DeviceEngineError.notInThisBuild }
    private func setLocked(latitude: Double, longitude: Double) throws { throw DeviceEngineError.notInThisBuild }
    private func clearLocked() throws {}
    private func disconnectLocked() {}

    #endif
}
