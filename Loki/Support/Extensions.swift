import CoreLocation
import MapKit
import SwiftUI
import UniformTypeIdentifiers

extension GeoCoordinate {
    init(_ coordinate: CLLocationCoordinate2D) {
        self.init(latitude: coordinate.latitude, longitude: coordinate.longitude)
    }

    var clCoordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

extension CLLocationCoordinate2D {
    var geo: GeoCoordinate { GeoCoordinate(self) }
}

extension UTType {
    /// GPX is owned by TopoGrafix, so it is declared as an *imported* type in Info.plist.
    static let gpx = UTType(importedAs: "com.topografix.gpx", conformingTo: .xml)
}

extension MKCoordinateRegion {
    init(center: GeoCoordinate, meters: CLLocationDistance) {
        self.init(center: center.clCoordinate, latitudinalMeters: meters, longitudinalMeters: meters)
    }

    /// Region that fits every coordinate with some padding.
    init?(fitting coordinates: [GeoCoordinate]) {
        guard let first = coordinates.first else { return nil }
        var minLat = first.latitude, maxLat = first.latitude
        var minLon = first.longitude, maxLon = first.longitude
        for c in coordinates {
            minLat = min(minLat, c.latitude); maxLat = max(maxLat, c.latitude)
            minLon = min(minLon, c.longitude); maxLon = max(maxLon, c.longitude)
        }
        let span = MKCoordinateSpan(latitudeDelta: max((maxLat - minLat) * 1.5, 0.005),
                                    longitudeDelta: max((maxLon - minLon) * 1.5, 0.005))
        self.init(center: CLLocationCoordinate2D(latitude: (minLat + maxLat) / 2, longitude: (minLon + maxLon) / 2),
                  span: span)
    }
}

extension Double {
    /// "1.2 km" / "850 m" using the user's locale and preferred units.
    var formattedDistance: String {
        Measurement(value: self, unit: UnitLength.meters)
            .formatted(.measurement(width: .abbreviated, usage: .road, numberFormatStyle: .number.precision(.fractionLength(0...1))))
    }

    /// "12 km/h" or "7 mph" depending on locale.
    var formattedSpeed: String {
        Measurement(value: self, unit: UnitSpeed.metersPerSecond)
            .converted(to: Locale.current.measurementSystem == .us ? .milesPerHour : .kilometersPerHour)
            .formatted(.measurement(width: .abbreviated, numberFormatStyle: .number.precision(.fractionLength(0))))
    }
}

extension TimeInterval {
    /// "1:05:09" or "4:09".
    var clockString: String {
        let total = Int(self.rounded(.down))
        let h = total / 3600, m = (total % 3600) / 60, s = total % 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, s) : String(format: "%d:%02d", m, s)
    }
}
