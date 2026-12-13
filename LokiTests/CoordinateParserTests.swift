import XCTest
@testable import Loki

final class CoordinateParserTests: XCTestCase {

    func testDecimalPairs() {
        for input in ["37.3349, -122.0090", "37.3349 -122.0090", "37.3349;-122.0090", "(37.3349, -122.0090)", "  37.3349,-122.0090 "] {
            let c = CoordinateParser.parse(input)
            XCTAssertNotNil(c, input)
            XCTAssertEqual(c?.latitude ?? 0, 37.3349, accuracy: 1e-9, input)
            XCTAssertEqual(c?.longitude ?? 0, -122.0090, accuracy: 1e-9, input)
        }
    }

    func testHemisphereDecimal() {
        let c = CoordinateParser.parse("35.6595° N, 139.7005° E")
        XCTAssertEqual(c?.latitude ?? 0, 35.6595, accuracy: 1e-9)
        XCTAssertEqual(c?.longitude ?? 0, 139.7005, accuracy: 1e-9)
        let s = CoordinateParser.parse("33.8688 S 151.2093 E")
        XCTAssertEqual(s?.latitude ?? 0, -33.8688, accuracy: 1e-9)
    }

    func testDMS() {
        let c = CoordinateParser.parse(#"40°41'21.4"N 74°2'40.2"W"#)
        XCTAssertEqual(c?.latitude ?? 0, 40.68928, accuracy: 1e-4)
        XCTAssertEqual(c?.longitude ?? 0, -74.04450, accuracy: 1e-4)
        let curly = CoordinateParser.parse("48°51′29.6″N 2°17′40.2″E")
        XCTAssertEqual(curly?.latitude ?? 0, 48.8582, accuracy: 1e-3)
        XCTAssertEqual(curly?.longitude ?? 0, 2.2945, accuracy: 1e-3)
    }

    func testMapLinks() {
        let g = CoordinateParser.parse("https://www.google.com/maps/place/Eiffel/@48.8583701,2.2944813,17z/data=x")
        XCTAssertEqual(g?.latitude ?? 0, 48.8583701, accuracy: 1e-9)
        let a = CoordinateParser.parse("https://maps.apple.com/?ll=51.5007,-0.1246&z=12")
        XCTAssertEqual(a?.longitude ?? 0, -0.1246, accuracy: 1e-9)
        let q = CoordinateParser.parse("https://maps.google.com/?q=-33.8568%2C151.2153")
        XCTAssertEqual(q?.latitude ?? 0, -33.8568, accuracy: 1e-9)
    }

    func testRejectsInvalid() {
        XCTAssertNil(CoordinateParser.parse(""))
        XCTAssertNil(CoordinateParser.parse("hello world"))
        XCTAssertNil(CoordinateParser.parse("91, 10"))
        XCTAssertNil(CoordinateParser.parse("10, 181"))
        XCTAssertNil(CoordinateParser.parse("1 2 3"))
    }

    func testComponents() {
        XCTAssertEqual(CoordinateParser.parseComponent("-122.009", isLatitude: false), -122.009)
        XCTAssertEqual(CoordinateParser.parseComponent("12,5", isLatitude: true), 12.5)
        XCTAssertNil(CoordinateParser.parseComponent("95", isLatitude: true))
        XCTAssertEqual(CoordinateParser.parseComponent("150", isLatitude: false), 150)
        XCTAssertEqual(CoordinateParser.parseComponent(#"74°2'40.2"W"#, isLatitude: false) ?? 0, -74.0445, accuracy: 1e-4)
        XCTAssertNil(CoordinateParser.parseComponent("abc", isLatitude: true))
    }

    func testFormatting() {
        let c = GeoCoordinate(latitude: 40.689278, longitude: -74.0445)
        XCTAssertEqual(c.decimalString, "40.689278, -74.044500")
        XCTAssertEqual(c.dmsString, #"40°41'21.4"N 74°2'40.2"W"#)
    }

    func testDistanceAndBearing() {
        let london = GeoCoordinate(latitude: 51.5007, longitude: -0.1246)
        let paris = GeoCoordinate(latitude: 48.8584, longitude: 2.2945)
        XCTAssertEqual(london.distance(to: paris) / 1000, 340.6, accuracy: 1.5)
        XCTAssertEqual(london.bearing(to: paris), 148, accuracy: 2)
        let a = GeoCoordinate(latitude: 0, longitude: 179.5)
        let b = GeoCoordinate(latitude: 0, longitude: -179.5)
        XCTAssertEqual(a.interpolated(to: b, fraction: 0.5).longitude.magnitude, 180, accuracy: 1e-9)
    }
}
