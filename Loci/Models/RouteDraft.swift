import Foundation

/// A route that has been loaded (GPX, sample or saved places) but not started yet.
struct RouteDraft: Equatable {
    var name: String
    var points: [GPXPoint]

    var coordinates: [GeoCoordinate] { points.map(\.coordinate) }

    var hasTimestamps: Bool {
        guard points.count > 1, let first = points.first?.time, let last = points.last?.time else { return false }
        return points.allSatisfy { $0.time != nil } && last > first
    }

    var distance: Double {
        zip(coordinates, coordinates.dropFirst()).reduce(0) { $0 + $1.0.distance(to: $1.1) }
    }

    func timeline(speed: Double, useTimestamps: Bool) -> RouteTimeline? {
        RouteTimeline(points: points, speed: speed, preferTimestamps: useTimestamps)
    }

    func gpx(speed: Double, useTimestamps: Bool) -> String {
        if useTimestamps && hasTimestamps {
            return GPXWriter.document(name: name, points: points)
        }
        return GPXWriter.timedRoute(coordinates, speed: speed, name: name)
    }
}
