import XCTest
@testable import Loki

final class RouteTimelineTests: XCTestCase {

    let a = GeoCoordinate(latitude: 0, longitude: 0)
    let b = GeoCoordinate(latitude: 0, longitude: 0.01)   // ~1113 m east
    let c = GeoCoordinate(latitude: 0.01, longitude: 0.01) // ~1113 m north

    func testConstantSpeed() throws {
        let t = try XCTUnwrap(RouteTimeline(coordinates: [a, b, c], speed: 10))
        XCTAssertFalse(t.usesTimestamps)
        XCTAssertEqual(t.totalDistance, 2226, accuracy: 5)
        XCTAssertEqual(t.duration, 222.6, accuracy: 0.5)

        let mid = t.sample(at: t.duration / 4)
        XCTAssertEqual(mid.coordinate.longitude, 0.005, accuracy: 1e-6)
        XCTAssertEqual(mid.course, 90, accuracy: 0.1)
        XCTAssertEqual(mid.speed, 10, accuracy: 0.01)
        XCTAssertEqual(mid.progress, 0.25, accuracy: 1e-6)

        let second = t.sample(at: t.duration * 0.75)
        XCTAssertEqual(second.course, 0, accuracy: 0.1)
        XCTAssertEqual(second.coordinate.latitude, 0.005, accuracy: 1e-6)

        let end = t.sample(at: t.duration + 5)
        XCTAssertTrue(end.isFinished)
        XCTAssertEqual(end.coordinate, c)
        XCTAssertEqual(t.sample(at: -3).coordinate, a)
    }

    func testTimestampsWin() throws {
        let start = Date(timeIntervalSince1970: 0)
        let pts = [GPXPoint(coordinate: a, time: start),
                   GPXPoint(coordinate: b, time: start.addingTimeInterval(100)),
                   GPXPoint(coordinate: c, time: start.addingTimeInterval(400))]
        let t = try XCTUnwrap(RouteTimeline(points: pts, speed: 50))
        XCTAssertTrue(t.usesTimestamps)
        XCTAssertEqual(t.duration, 400)
        XCTAssertEqual(t.sample(at: 250).coordinate.latitude, 0.005, accuracy: 1e-6)
        let ignored = try XCTUnwrap(RouteTimeline(points: pts, speed: 50, preferTimestamps: false))
        XCTAssertFalse(ignored.usesTimestamps)
    }

    func testNonMonotonicTimestampsFallBack() throws {
        let start = Date(timeIntervalSince1970: 0)
        let pts = [GPXPoint(coordinate: a, time: start.addingTimeInterval(50)),
                   GPXPoint(coordinate: b, time: start)]
        let t = try XCTUnwrap(RouteTimeline(points: pts, speed: 10))
        XCTAssertFalse(t.usesTimestamps)
    }

    func testDegenerateRoutes() {
        XCTAssertNil(RouteTimeline(coordinates: [a], speed: 1))
        let same = RouteTimeline(coordinates: [a, a], speed: 1)!
        XCTAssertTrue(same.sample(at: 0).isFinished)
    }
}

final class DeviceUpdatePolicyTests: XCTestCase {
    func testThrottleAndKeepAlive() {
        var policy = DeviceUpdatePolicy(minInterval: 0.5, minDistance: 3, keepAliveInterval: 5)
        let t0 = Date(timeIntervalSince1970: 0)
        let a = GeoCoordinate(latitude: 0, longitude: 0)
        XCTAssertTrue(policy.shouldSend(a, at: t0), "first fix always goes out")
        policy.markSent(a, at: t0)

        let moved = GeoCoordinate(latitude: 0, longitude: 0.0001) // ~11 m
        XCTAssertFalse(policy.shouldSend(moved, at: t0.addingTimeInterval(0.2)), "too soon")
        XCTAssertTrue(policy.shouldSend(moved, at: t0.addingTimeInterval(0.6)), "moved enough after the interval")

        let jitter = GeoCoordinate(latitude: 0, longitude: 0.00001) // ~1 m
        XCTAssertFalse(policy.shouldSend(jitter, at: t0.addingTimeInterval(2)), "tiny moves wait for keep-alive")
        XCTAssertTrue(policy.shouldSend(a, at: t0.addingTimeInterval(5)), "keep-alive re-sends the same spot")

        policy.reset()
        XCTAssertTrue(policy.shouldSend(a, at: t0.addingTimeInterval(0.1)))
    }

    func testPairingFileKinds() throws {
        func plist(_ dict: [String: Any]) throws -> Data {
            try PropertyListSerialization.data(fromPropertyList: dict, format: .xml, options: 0)
        }
        XCTAssertEqual(PairingFileKind.detect(try plist(["HostID": "x", "SystemBUID": "y"])), .lockdown)
        XCTAssertEqual(PairingFileKind.detect(try plist(["public_key": Data([1]), "private_key": Data([2]), "identifier": "abc"])), .remotePairing)
        XCTAssertEqual(PairingFileKind.detect(Data("not a plist".utf8)), .notAPropertyList)
        XCTAssertEqual(PairingFileKind.detect(try plist(["foo": 1])), .unknown)
    }
}
