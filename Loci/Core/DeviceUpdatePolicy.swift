import Foundation

/// Decides when a new simulated position should be pushed to the device-wide
/// service. The in-app engine ticks at 10 Hz; the device service only needs a
/// fresh fix when the position has really moved, plus a periodic keep-alive so
/// the session never goes quiet.
public struct DeviceUpdatePolicy: Sendable {
    /// Minimum gap between two sends while moving.
    public var minInterval: TimeInterval = 0.5
    /// Movement that justifies a send after `minInterval`.
    public var minDistance: Double = 3
    /// Re-send the same position this often to keep the session alive.
    public var keepAliveInterval: TimeInterval = 5

    public private(set) var lastSent: GeoCoordinate?
    public private(set) var lastSentAt: Date?

    public init(minInterval: TimeInterval = 0.5, minDistance: Double = 3, keepAliveInterval: TimeInterval = 5) {
        self.minInterval = minInterval
        self.minDistance = minDistance
        self.keepAliveInterval = keepAliveInterval
    }

    public func shouldSend(_ coordinate: GeoCoordinate, at now: Date) -> Bool {
        guard let lastSent, let lastSentAt else { return true }
        let elapsed = now.timeIntervalSince(lastSentAt)
        if elapsed >= keepAliveInterval { return true }
        guard elapsed >= minInterval else { return false }
        return lastSent.distance(to: coordinate) >= minDistance
    }

    public mutating func markSent(_ coordinate: GeoCoordinate, at now: Date) {
        lastSent = coordinate
        lastSentAt = now
    }

    public mutating func reset() {
        lastSent = nil
        lastSentAt = nil
    }
}

/// Recognises the kind of pairing file someone imported, so the app can say
/// "wrong kind of file" instead of failing later with a tunnel error.
public enum PairingFileKind: Equatable, Sendable {
    /// Remote-pairing record (idevice_pair "RPPairing"): what Loci needs.
    case remotePairing
    /// Classic lockdown record (`.mobiledevicepairing`, SideStore/AltStore).
    case lockdown
    case notAPropertyList
    case unknown

    public static func detect(_ data: Data) -> PairingFileKind {
        guard let object = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil),
              let dict = object as? [String: Any] else {
            return .notAPropertyList
        }
        // Key names written by idevice's RpPairingFile (public_key, private_key, identifier)
        // and by lockdown pairing records (HostID, SystemBUID, DeviceCertificate…).
        if dict["public_key"] is Data, dict["private_key"] is Data, dict["identifier"] is String {
            return .remotePairing
        }
        if dict["HostID"] != nil || dict["SystemBUID"] != nil || dict["DeviceCertificate"] != nil {
            return .lockdown
        }
        return .unknown
    }
}
