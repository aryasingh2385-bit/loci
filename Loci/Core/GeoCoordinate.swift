import Foundation

/// A platform-independent geographic coordinate (WGS-84, degrees).
///
/// The core layer deliberately avoids CoreLocation so that parsing, GPX and
/// route math can be unit tested on any platform. `Extensions.swift` bridges
/// it to `CLLocationCoordinate2D`.
public struct GeoCoordinate: Codable, Hashable, Sendable {
    public var latitude: Double
    public var longitude: Double

    public init(latitude: Double, longitude: Double) {
        self.latitude = latitude
        self.longitude = longitude
    }

    /// Mean Earth radius in metres (IUGG).
    public static let earthRadius: Double = 6_371_008.8

    public var isValid: Bool {
        latitude.isFinite && longitude.isFinite
            && (-90.0...90.0).contains(latitude)
            && (-180.0...180.0).contains(longitude)
    }

    /// The same place with a small step past the date line or a pole brought back in range.
    public var wrapped: GeoCoordinate {
        var lon = longitude
        if lon > 180 { lon -= 360 } else if lon < -180 { lon += 360 }
        return GeoCoordinate(latitude: min(max(latitude, -90), 90), longitude: lon)
    }

    /// Great-circle distance in metres (haversine).
    public func distance(to other: GeoCoordinate) -> Double {
        let lat1 = latitude.radians, lat2 = other.latitude.radians
        let dLat = (other.latitude - latitude).radians
        let dLon = (other.longitude - longitude).radians
        let a = sin(dLat / 2) * sin(dLat / 2)
            + cos(lat1) * cos(lat2) * sin(dLon / 2) * sin(dLon / 2)
        let c = 2 * atan2(sqrt(a), sqrt(max(0, 1 - a)))
        return GeoCoordinate.earthRadius * c
    }

    /// Initial bearing towards `other`, in degrees clockwise from true north (0..<360).
    public func bearing(to other: GeoCoordinate) -> Double {
        let lat1 = latitude.radians, lat2 = other.latitude.radians
        let dLon = (other.longitude - longitude).radians
        let y = sin(dLon) * cos(lat2)
        let x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLon)
        let degrees = atan2(y, x).degrees
        return (degrees + 360).truncatingRemainder(dividingBy: 360)
    }

    /// Linear interpolation that takes the short way across the antimeridian.
    public func interpolated(to other: GeoCoordinate, fraction: Double) -> GeoCoordinate {
        let f = min(max(fraction, 0), 1)
        var dLon = other.longitude - longitude
        if dLon > 180 { dLon -= 360 } else if dLon < -180 { dLon += 360 }
        var lon = longitude + dLon * f
        if lon > 180 { lon -= 360 } else if lon < -180 { lon += 360 }
        return GeoCoordinate(latitude: latitude + (other.latitude - latitude) * f, longitude: lon)
    }

    /// "37.334900, -122.009020"
    public var decimalString: String {
        String(format: "%.6f, %.6f", latitude, longitude)
    }

    /// "37°20'5.6\"N 122°0'32.5\"W"
    public var dmsString: String {
        "\(GeoCoordinate.dms(latitude, positive: "N", negative: "S")) \(GeoCoordinate.dms(longitude, positive: "E", negative: "W"))"
    }

    static func dms(_ value: Double, positive: String, negative: String) -> String {
        let hemisphere = value >= 0 ? positive : negative
        var v = abs(value)
        var degrees = Int(v)
        v = (v - Double(degrees)) * 60
        var minutes = Int(v)
        var seconds = ((v - Double(minutes)) * 60 * 10).rounded() / 10
        if seconds >= 60 { seconds = 0; minutes += 1 }
        if minutes >= 60 { minutes = 0; degrees += 1 }
        return String(format: "%d°%d'%.1f\"%@", degrees, minutes, seconds, hemisphere)
    }
}

extension Double {
    var radians: Double { self * .pi / 180 }
    var degrees: Double { self * 180 / .pi }
}
