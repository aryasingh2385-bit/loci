import Foundation
#if canImport(FoundationXML)
import FoundationXML
#endif

/// One point from a GPX file (`<wpt>`, `<trkpt>` or `<rtept>`).
public struct GPXPoint: Hashable, Sendable {
    public var coordinate: GeoCoordinate
    public var elevation: Double?
    public var time: Date?
    public var name: String?

    public init(coordinate: GeoCoordinate, elevation: Double? = nil, time: Date? = nil, name: String? = nil) {
        self.coordinate = coordinate
        self.elevation = elevation
        self.time = time
        self.name = name
    }
}

public struct GPXDocument: Sendable {
    public var name: String?
    public var waypoints: [GPXPoint] = []
    public var trackPoints: [GPXPoint] = []
    public var routePoints: [GPXPoint] = []

    public init(name: String? = nil, waypoints: [GPXPoint] = [], trackPoints: [GPXPoint] = [], routePoints: [GPXPoint] = []) {
        self.name = name
        self.waypoints = waypoints
        self.trackPoints = trackPoints
        self.routePoints = routePoints
    }

    /// The point sequence to play back. Tracks win over routes, routes over
    /// waypoints. Xcode-style files (only `<wpt>` with `<time>`) use waypoints.
    public var playablePoints: [GPXPoint] {
        if !trackPoints.isEmpty { return trackPoints }
        if !routePoints.isEmpty { return routePoints }
        return waypoints
    }

    public var hasTimestamps: Bool {
        let pts = playablePoints
        return pts.count > 1 && pts.allSatisfy { $0.time != nil }
    }
}

public enum GPXError: Error, LocalizedError, Equatable {
    case malformed(String)
    case noPoints

    public var errorDescription: String? {
        switch self {
        case .malformed(let reason): return "The GPX file couldn't be read: \(reason)"
        case .noPoints: return "The GPX file doesn't contain any waypoints, track points or route points."
        }
    }
}

// MARK: - Parsing

public final class GPXParser: NSObject, XMLParserDelegate {
    private var document = GPXDocument()
    private var current: GPXPoint?
    private var currentKind = ""
    private var text = ""
    private var elementStack: [String] = []
    private let isoFractional: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()
    private let iso = ISO8601DateFormatter()

    public static func parse(data: Data) throws -> GPXDocument {
        let delegate = GPXParser()
        let parser = XMLParser(data: data)
        parser.delegate = delegate
        guard parser.parse() else {
            let reason = parser.parserError?.localizedDescription ?? "invalid XML"
            throw GPXError.malformed(reason)
        }
        guard !delegate.document.playablePoints.isEmpty else { throw GPXError.noPoints }
        return delegate.document
    }

    public static func parse(string: String) throws -> GPXDocument {
        try parse(data: Data(string.utf8))
    }

    private static func localName(_ name: String) -> String {
        if let idx = name.lastIndex(of: ":") { return String(name[name.index(after: idx)...]).lowercased() }
        return name.lowercased()
    }

    public func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?,
                       qualifiedName qName: String?, attributes attributeDict: [String: String] = [:]) {
        let name = GPXParser.localName(elementName)
        elementStack.append(name)
        text = ""
        switch name {
        case "wpt", "trkpt", "rtept":
            guard let latS = attributeDict["lat"], let lonS = attributeDict["lon"],
                  let lat = Double(latS.trimmingCharacters(in: .whitespaces)),
                  let lon = Double(lonS.trimmingCharacters(in: .whitespaces)) else {
                current = nil
                return
            }
            let c = GeoCoordinate(latitude: lat, longitude: lon)
            current = c.isValid ? GPXPoint(coordinate: c) : nil
            currentKind = name
        default:
            break
        }
    }

    public func parser(_ parser: XMLParser, foundCharacters string: String) {
        text += string
    }

    public func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
        let name = GPXParser.localName(elementName)
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        defer {
            if !elementStack.isEmpty { elementStack.removeLast() }
            text = ""
        }
        let parent = elementStack.dropLast().last ?? ""

        if current != nil, parent == currentKind {
            switch name {
            case "ele": current?.elevation = Double(value)
            case "time": current?.time = isoFractional.date(from: value) ?? iso.date(from: value)
            case "name": current?.name = value.isEmpty ? nil : value
            default: break
            }
            return
        }

        switch name {
        case "wpt", "trkpt", "rtept":
            if let p = current {
                switch name {
                case "wpt": document.waypoints.append(p)
                case "trkpt": document.trackPoints.append(p)
                default: document.routePoints.append(p)
                }
            }
            current = nil
            currentKind = ""
        case "name":
            if document.name == nil, !value.isEmpty, ["metadata", "trk", "rte", "gpx"].contains(parent) {
                document.name = value
            }
        default:
            break
        }
    }
}

// MARK: - Writing

/// Writes GPX 1.1. Output uses `<wpt>` elements because that is what Xcode's
/// "Simulate Location" reads: a single `<wpt>` is a fixed location, several
/// `<wpt>` with `<time>` are played back as movement.
public enum GPXWriter {

    public static func singleLocation(_ coordinate: GeoCoordinate, name: String?) -> String {
        document(name: name, points: [GPXPoint(coordinate: coordinate, name: name)])
    }

    /// Generates a timed route at a constant `speed` (m/s) starting at `start`.
    public static func timedRoute(_ coordinates: [GeoCoordinate], speed: Double, start: Date = Date(timeIntervalSince1970: 1_700_000_000), name: String?) -> String {
        let safeSpeed = max(speed, 0.1)
        var t: TimeInterval = 0
        var points: [GPXPoint] = []
        for (i, c) in coordinates.enumerated() {
            if i > 0 { t += coordinates[i - 1].distance(to: c) / safeSpeed }
            points.append(GPXPoint(coordinate: c, time: start.addingTimeInterval(t.rounded())))
        }
        return document(name: name, points: points)
    }

    /// Re-emits points (keeping their timestamps) in Xcode-compatible `<wpt>` form.
    public static func document(name: String?, points: [GPXPoint]) -> String {
        let iso = ISO8601DateFormatter()
        var out = """
        <?xml version="1.0" encoding="UTF-8"?>
        <gpx version="1.1" creator="Loki" xmlns="http://www.topografix.com/GPX/1/1">

        """
        if let name, !name.isEmpty {
            out += "  <metadata><name>\(escape(name))</name></metadata>\n"
        }
        for p in points {
            out += "  <wpt lat=\"\(format(p.coordinate.latitude))\" lon=\"\(format(p.coordinate.longitude))\">\n"
            if let e = p.elevation { out += "    <ele>\(String(format: "%.1f", e))</ele>\n" }
            if let n = p.name, !n.isEmpty { out += "    <name>\(escape(n))</name>\n" }
            if let t = p.time { out += "    <time>\(iso.string(from: t))</time>\n" }
            out += "  </wpt>\n"
        }
        out += "</gpx>\n"
        return out
    }

    static func format(_ v: Double) -> String { String(format: "%.7f", v) }

    static func escape(_ s: String) -> String {
        s.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
            .replacingOccurrences(of: "'", with: "&apos;")
    }
}
