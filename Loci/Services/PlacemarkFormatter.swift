import CoreLocation

enum PlacemarkFormatter {
    static func title(for p: CLPlacemark) -> String {
        p.name ?? p.locality ?? p.ocean ?? p.inlandWater ?? p.country ?? "Dropped Pin"
    }

    static func address(for p: CLPlacemark) -> String? {
        let street = [p.subThoroughfare, p.thoroughfare].compactMap { $0 }.joined(separator: " ")
        var parts: [String] = []
        for part in [street, p.locality, p.administrativeArea, p.country, p.ocean, p.inlandWater] {
            guard let part, !part.isEmpty, !parts.contains(part) else { continue }
            parts.append(part)
        }
        let title = self.title(for: p)
        if parts.first == title { parts.removeFirst() }
        return parts.isEmpty ? nil : parts.joined(separator: ", ")
    }
}
