import Foundation
import XCTest
#if canImport(Glibc)
import Glibc
#endif
@testable import Loci

/// Runs against small servers on this machine that answer like the iPhone's
/// remote-pairing service, or like something else.
final class PairingPortFinderTests: XCTestCase {

    private func finder(_ ports: ClosedRange<UInt16>) -> PairingPortFinder {
        var finder = PairingPortFinder(host: "127.0.0.1", ports: ports)
        finder.replyTimeout = 0.5
        return finder
    }

    func testTellsTheServiceFromOtherPorts() throws {
        let service = try Server(reply: "RPPairing\0\u{2}{}")
        let web = try Server(reply: "HTTP/1.1 400")
        let quiet = try Server(reply: nil)
        let finder = finder(1...1)
        XCTAssertEqual(finder.probe(service.port), .service)
        XCTAssertEqual(finder.probe(web.port), .other)
        XCTAssertEqual(finder.probe(quiet.port), .other)
        quiet.stop()
        XCTAssertEqual(finder.probe(quiet.port), .refused)
    }

    func testScanFindsAMovedService() throws {
        let service = try Server(reply: "RPPairing\0\u{2}{}")
        let low = service.port > 1300 ? service.port - 250 : 1025
        XCTAssertEqual(finder(low...(service.port + 20)).find(lastKnown: nil), service.port)
    }

    func testUsesTheLastKnownPortFirst() throws {
        let service = try Server(reply: "RPPairing\0\u{2}{}")
        XCTAssertEqual(finder(1...1).find(lastKnown: service.port), service.port)
    }

    func testGivesUpWhenNothingIsThere() {
        XCTAssertNil(finder(1...300).find(lastKnown: nil))
    }
}

/// Accepts connections, reads a little and sends a fixed reply.
private final class Server {
    let port: UInt16
    private let fd: Int32
    private var stopped = false

    init(reply: String?) throws {
        #if canImport(Glibc)
        let stream = Int32(SOCK_STREAM.rawValue)
        #else
        let stream = SOCK_STREAM
        #endif
        let fd = socket(AF_INET, stream, 0)
        var address = sockaddr_in()
        address.sin_family = sa_family_t(AF_INET)
        inet_pton(AF_INET, "127.0.0.1", &address.sin_addr)
        var length = socklen_t(MemoryLayout<sockaddr_in>.size)
        let ok = withUnsafeMutablePointer(to: &address) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                bind(fd, $0, length) == 0 && listen(fd, 8) == 0 && getsockname(fd, $0, &length) == 0
            }
        }
        guard ok else { throw POSIXError(.EADDRINUSE) }
        self.fd = fd
        port = UInt16(bigEndian: address.sin_port)
        Thread.detachNewThread {
            while true {
                let client = accept(fd, nil, nil)
                guard client >= 0 else { return }
                Thread.detachNewThread {
                    var buffer = [UInt8](repeating: 0, count: 1024)
                    if recv(client, &buffer, buffer.count, 0) > 0, let reply {
                        let bytes = Array(reply.utf8)
                        _ = send(client, bytes, bytes.count, 0)
                    } else {
                        Thread.sleep(forTimeInterval: 1)
                    }
                    close(client)
                }
            }
        }
    }

    func stop() {
        guard !stopped else { return }
        stopped = true
        shutdown(fd, Int32(SHUT_RDWR))
        close(fd)
    }

    deinit { stop() }
}
