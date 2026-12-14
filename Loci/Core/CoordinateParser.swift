import Foundation

/// Parses free-form coordinate text the way people actually paste it:
///
/// - `37.3349, -122.0090` / `37.3349 -122.0090` / `37.3349;-122.0090`
/// - `37.3349° N, 122.0090° W`
/// - `37°20'5.6"N 122°0'32.5"W`
/// - Map links containing `@lat,lon`, `ll=lat,lon`, `q=lat,lon`, `center=lat,lon`
public enum CoordinateParser {

    public static func parse(_ raw: String) -> GeoCoordinate? {
        let text = raw
            .replacingOccurrences(of: "″", with: "\"")
            .replacingOccurrences(of: "′", with: "'")
            .replacingOccurrences(of: "’", with: "'")
            .replacingOccurrences(of: "%2C", with: ",", options: .caseInsensitive)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }

        if let c = parseURLStyle(text) { return c }
        if let c = parseHemisphereStyle(text) { return c }
        if let c = parsePlainPair(text) { return c }
        return nil
    }

    /// Parses a single latitude or longitude field. Accepts decimal or DMS with
    /// an optional hemisphere letter.
    public static func parseComponent(_ raw: String, isLatitude: Bool) -> Double? {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")
        guard !text.isEmpty else { return nil }
        let value: Double?
        if let d = Double(text) {
            value = d
        } else if let (v, hemi) = parseDMS(text) {
            value = (hemi == "S" || hemi == "W") ? -abs(v) : v
        } else {
            value = nil
        }
        guard let v = value, v.isFinite else { return nil }
        let limit = isLatitude ? 90.0 : 180.0
        return abs(v) <= limit ? v : nil
    }

    // MARK: - Strategies

    private static let number = #"[-+]?\d{1,3}(?:\.\d+)?"#

    private static func parseURLStyle(_ text: String) -> GeoCoordinate? {
        let patterns = [
            #"@(\#(number)),(\#(number))"#,
            #"(?:[?&](?:ll|sll|q|query|center|daddr|saddr|coordinate)=)(\#(number))\s*,\s*(\#(number))"#,
        ]
        for pattern in patterns {
            if let groups = firstMatch(pattern, in: text), groups.count == 2,
               let lat = Double(groups[0]), let lon = Double(groups[1]) {
                let c = GeoCoordinate(latitude: lat, longitude: lon)
                if c.isValid { return c }
            }
        }
        return nil
    }

    private static func parseHemisphereStyle(_ text: String) -> GeoCoordinate? {
        guard text.range(of: #"[NSEWnsew]"#, options: .regularExpression) != nil else { return nil }
        let pattern = #"(\d{1,3}(?:\.\d+)?)\s*°?\s*(?:(\d{1,2}(?:\.\d+)?)\s*'\s*)?(?:(\d{1,2}(?:\.\d+)?)\s*(?:"|'')\s*)?([NSEWnsew])\b"#
        let matches = allMatches(pattern, in: text)
        guard matches.count == 2 else { return nil }
        var lat: Double?
        var lon: Double?
        for groups in matches {
            let deg = Double(groups[0]) ?? 0
            let min = Double(groups[1]) ?? 0
            let sec = Double(groups[2]) ?? 0
            guard min < 60, sec < 60 else { return nil }
            let magnitude = deg + min / 60 + sec / 3600
            switch groups[3].uppercased() {
            case "N": lat = magnitude
            case "S": lat = -magnitude
            case "E": lon = magnitude
            case "W": lon = -magnitude
            default: return nil
            }
        }
        guard let la = lat, let lo = lon else { return nil }
        let c = GeoCoordinate(latitude: la, longitude: lo)
        return c.isValid ? c : nil
    }

    private static func parsePlainPair(_ text: String) -> GeoCoordinate? {
        let pattern = #"^\(?\s*(\#(number))\s*(?:[,;]\s*|\s+)(\#(number))\s*\)?$"#
        guard let groups = firstMatch(pattern, in: text), groups.count == 2,
              let lat = Double(groups[0]), let lon = Double(groups[1]) else { return nil }
        let c = GeoCoordinate(latitude: lat, longitude: lon)
        return c.isValid ? c : nil
    }

    private static func parseDMS(_ text: String) -> (Double, String)? {
        let pattern = #"^(\d{1,3}(?:\.\d+)?)\s*°?\s*(?:(\d{1,2}(?:\.\d+)?)\s*'\s*)?(?:(\d{1,2}(?:\.\d+)?)\s*(?:"|'')\s*)?([NSEWnsew])?$"#
        guard let g = firstMatch(pattern, in: text), g.count == 4 else { return nil }
        let deg = Double(g[0]) ?? 0, min = Double(g[1]) ?? 0, sec = Double(g[2]) ?? 0
        guard min < 60, sec < 60 else { return nil }
        return (deg + min / 60 + sec / 3600, g[3].uppercased())
    }

    // MARK: - Regex helpers (NSRegularExpression works on every platform)

    private static func firstMatch(_ pattern: String, in text: String) -> [String]? {
        allMatches(pattern, in: text).first
    }

    private static func allMatches(_ pattern: String, in text: String) -> [[String]] {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let ns = text as NSString
        return regex.matches(in: text, range: NSRange(location: 0, length: ns.length)).map { match in
            (1..<match.numberOfRanges).map { i in
                let r = match.range(at: i)
                return r.location == NSNotFound ? "" : ns.substring(with: r)
            }
        }
    }
}
