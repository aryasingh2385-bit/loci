import Foundation

/// Turns a list of points into a time-parameterised path so that the position,
/// heading and speed can be sampled at any elapsed time.
public struct RouteTimeline: Sendable {

    public struct Sample: Equatable, Sendable {
        public var coordinate: GeoCoordinate
        /// Degrees clockwise from north.
        public var course: Double
        /// Metres per second along the current segment.
        public var speed: Double
        /// 0...1 of total duration.
        public var progress: Double
        public var isFinished: Bool
    }

    public let coordinates: [GeoCoordinate]
    /// Seconds from start at which each coordinate is reached.
    public let times: [TimeInterval]
    public let totalDistance: Double
    public let usesTimestamps: Bool

    public var duration: TimeInterval { times.last ?? 0 }

    /// - Parameters:
    ///   - points: at least two points.
    ///   - speed: metres/second used when timestamps are absent or ignored.
    ///   - preferTimestamps: use GPX `<time>` values when every point has one.
    public init?(points: [GPXPoint], speed: Double, preferTimestamps: Bool = true) {
        guard points.count >= 2 else { return nil }
        let coords = points.map(\.coordinate)
        var distance = 0.0
        for i in 1..<coords.count { distance += coords[i - 1].distance(to: coords[i]) }

        var resolved: [TimeInterval]?
        if preferTimestamps, let first = points.first?.time, points.allSatisfy({ $0.time != nil }) {
            let rel = points.map { $0.time!.timeIntervalSince(first) }
            let monotonic = zip(rel, rel.dropFirst()).allSatisfy { $0 <= $1 }
            if monotonic, let last = rel.last, last > 0 { resolved = rel }
        }

        if let resolved {
            times = resolved
            usesTimestamps = true
        } else {
            let v = max(speed, 0.1)
            var t: [TimeInterval] = [0]
            for i in 1..<coords.count { t.append(t[i - 1] + coords[i - 1].distance(to: coords[i]) / v) }
            times = t
            usesTimestamps = false
        }
        coordinates = coords
        totalDistance = distance
    }

    public init?(coordinates: [GeoCoordinate], speed: Double) {
        self.init(points: coordinates.map { GPXPoint(coordinate: $0) }, speed: speed, preferTimestamps: false)
    }

    public func sample(at elapsed: TimeInterval) -> Sample {
        let total = duration
        guard total > 0 else {
            return Sample(coordinate: coordinates.last!, course: 0, speed: 0, progress: 1, isFinished: true)
        }
        if elapsed >= total {
            let n = coordinates.count
            return Sample(coordinate: coordinates[n - 1],
                          course: coordinates[n - 2].bearing(to: coordinates[n - 1]),
                          speed: 0, progress: 1, isFinished: true)
        }
        let t = max(0, elapsed)
        // Binary search for the segment containing t.
        var lo = 0, hi = times.count - 1
        while hi - lo > 1 {
            let mid = (lo + hi) / 2
            if times[mid] <= t { lo = mid } else { hi = mid }
        }
        let a = coordinates[lo], b = coordinates[hi]
        let segDuration = times[hi] - times[lo]
        let fraction = segDuration > 0 ? (t - times[lo]) / segDuration : 1
        let segDistance = a.distance(to: b)
        return Sample(coordinate: a.interpolated(to: b, fraction: fraction),
                      course: a.bearing(to: b),
                      speed: segDuration > 0 ? segDistance / segDuration : 0,
                      progress: t / total,
                      isFinished: false)
    }
}

public enum SpeedPreset: String, CaseIterable, Identifiable, Sendable {
    case walk, run, cycle, drive, highway

    public var id: String { rawValue }

    public var metersPerSecond: Double {
        switch self {
        case .walk: return 1.4
        case .run: return 3.0
        case .cycle: return 6.0
        case .drive: return 13.9
        case .highway: return 29.0
        }
    }

    public var title: String {
        switch self {
        case .walk: return "Walk"
        case .run: return "Run"
        case .cycle: return "Cycle"
        case .drive: return "Drive"
        case .highway: return "Highway"
        }
    }

    public var symbol: String {
        switch self {
        case .walk: return "figure.walk"
        case .run: return "figure.run"
        case .cycle: return "bicycle"
        case .drive: return "car.fill"
        case .highway: return "road.lanes"
        }
    }
}
