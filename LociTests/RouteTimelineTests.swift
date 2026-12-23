import XCTest
@testable import Loci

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

    func testWrappingAtTheDateLineAndPoles() {
        let east = GeoCoordinate(latitude: 10, longitude: 180.00001).wrapped
        XCTAssertTrue(east.isValid)
        XCTAssertEqual(east.longitude, -179.99999, accuracy: 1e-9)
        XCTAssertEqual(GeoCoordinate(latitude: 0, longitude: -180.5).wrapped.longitude, 179.5, accuracy: 1e-9)
        XCTAssertEqual(GeoCoordinate(latitude: 90.0001, longitude: 0).wrapped.latitude, 90)
        XCTAssertEqual(b.wrapped, b)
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

final class ProvisioningProfileTests: XCTestCase {
    func testReadsExpiryFromSignedBlob() {
        let xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
        <plist version="1.0"><dict><key>ExpirationDate</key><date>2026-12-20T22:00:00Z</date><key>Name</key><string>iOS Team Provisioning Profile</string></dict></plist>
        """
        var blob = Data([0x30, 0x82, 0x12, 0x34, 0x06, 0x09, 0xFF, 0x00])   // CMS header bytes
        blob.append(Data(xml.utf8))
        blob.append(Data([0xA0, 0x82, 0x00, 0x01, 0xFF]))                   // signature bytes
        let expiry = ProvisioningProfile.expirationDate(fromProfileData: blob)
        XCTAssertEqual(expiry, ISO8601DateFormatter().date(from: "2026-12-20T22:00:00Z"))
    }

    func testMissingPlistGivesNil() {
        XCTAssertNil(ProvisioningProfile.expirationDate(fromProfileData: Data([1, 2, 3])))
    }

    func testRemainingText() {
        let now = Date(timeIntervalSince1970: 0)
        XCTAssertEqual(ProvisioningProfile.remainingText(until: now.addingTimeInterval(6.5 * 86400), now: now), "Expires in 6 days")
        XCTAssertEqual(ProvisioningProfile.remainingText(until: now.addingTimeInterval(86400 + 60), now: now), "Expires in 1 day")
        XCTAssertEqual(ProvisioningProfile.remainingText(until: now.addingTimeInterval(5 * 3600), now: now), "Expires in 5 hours")
        XCTAssertEqual(ProvisioningProfile.remainingText(until: now.addingTimeInterval(-10), now: now), "Expired")
    }
}
