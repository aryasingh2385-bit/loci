import XCTest
@testable import Loki

final class GPXTests: XCTestCase {

    func testParsesXcodeStyleWaypoints() throws {
        let gpx = """
        <?xml version="1.0"?>
        <gpx version="1.1" creator="Xcode">
            <wpt lat="37.331705" lon="-122.030237">
                <name>Cupertino</name>
                <time>2014-09-24T14:55:37Z</time>
            </wpt>
            <wpt lat="37.331800" lon="-122.029000">
                <time>2014-09-24T14:55:47Z</time>
            </wpt>
        </gpx>
        """
        let doc = try GPXParser.parse(string: gpx)
        XCTAssertEqual(doc.waypoints.count, 2)
        XCTAssertEqual(doc.waypoints[0].name, "Cupertino")
        XCTAssertNil(doc.name, "a waypoint's name must not become the document name")
        XCTAssertTrue(doc.hasTimestamps)
        XCTAssertEqual(doc.playablePoints[1].time!.timeIntervalSince(doc.playablePoints[0].time!), 10)
    }

    func testPrefersTrackAndReadsNamespaces() throws {
        let gpx = """
        <gpx:gpx xmlns:gpx="http://www.topografix.com/GPX/1/1">
          <gpx:wpt lat="1" lon="1"/>
          <gpx:trk><gpx:name>Morning run</gpx:name><gpx:trkseg>
            <gpx:trkpt lat="10.0" lon="20.0"><gpx:ele>12.5</gpx:ele><gpx:time>2024-01-01T00:00:00.500Z</gpx:time></gpx:trkpt>
            <gpx:trkpt lat="10.001" lon="20.001"><gpx:time>2024-01-01T00:00:30.500Z</gpx:time></gpx:trkpt>
            <gpx:trkpt lat="999" lon="20.001"/>
          </gpx:trkseg></gpx:trk>
        </gpx:gpx>
        """
        let doc = try GPXParser.parse(string: gpx)
        XCTAssertEqual(doc.name, "Morning run")
        XCTAssertEqual(doc.trackPoints.count, 2, "invalid latitude is dropped")
        XCTAssertEqual(doc.playablePoints.first?.elevation, 12.5)
        XCTAssertNotNil(doc.playablePoints.first?.time)
    }

    func testErrors() {
        XCTAssertThrowsError(try GPXParser.parse(string: "<gpx></gpx>")) { XCTAssertEqual($0 as? GPXError, .noPoints) }
        // Truncated XML: Darwin's XMLParser reports .malformed; swift-corelibs on
        // Linux may stop early and report .noPoints. Either way it must throw.
        XCTAssertThrowsError(try GPXParser.parse(string: "<gpx><wpt lat=")) { XCTAssertNotNil($0 as? GPXError) }
    }

    func testWriterRoundTrip() throws {
        let coords = [GeoCoordinate(latitude: 51.5, longitude: -0.12),
                      GeoCoordinate(latitude: 51.501, longitude: -0.12),
                      GeoCoordinate(latitude: 51.502, longitude: -0.121)]
        let xml = GPXWriter.timedRoute(coords, speed: 1.4, name: "Tom & Jerry <walk>")
        XCTAssertTrue(xml.contains("Tom &amp; Jerry &lt;walk&gt;"))
        let doc = try GPXParser.parse(string: xml)
        XCTAssertEqual(doc.name, "Tom & Jerry <walk>")
        XCTAssertEqual(doc.waypoints.count, 3)
        XCTAssertTrue(doc.hasTimestamps)
        let seconds = doc.waypoints[1].time!.timeIntervalSince(doc.waypoints[0].time!)
        XCTAssertEqual(seconds, (111.2 / 1.4).rounded(), accuracy: 1)
        XCTAssertEqual(doc.waypoints[2].coordinate.longitude, -0.121, accuracy: 1e-7)
    }

    func testSingleLocation() throws {
        let xml = GPXWriter.singleLocation(GeoCoordinate(latitude: -33.8568, longitude: 151.2153), name: "Opera House")
        let doc = try GPXParser.parse(string: xml)
        XCTAssertEqual(doc.waypoints.count, 1)
        XCTAssertEqual(doc.waypoints[0].name, "Opera House")
        XCTAssertFalse(doc.hasTimestamps)
    }
}
