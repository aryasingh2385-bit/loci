import Foundation
import XCTest
#if canImport(Glibc)
import Glibc
#endif
@testable import Loci

final class SetupProgressTests: XCTestCase {
    func testStepsOpenInOrder() {
        var setup = SetupProgress(developerModeOn: false)
        XCTAssertEqual(setup.current, .developerMode)
        setup.developerModeOn = true
        XCTAssertEqual(setup.current, .pairing)
        setup.paired = true
        XCTAssertEqual(setup.current, .vpn)
        setup.vpnConnected = true
        XCTAssertEqual(setup.current, .test)
        setup.tested = true
        XCTAssertNil(setup.current)
    }

    func testDeveloperModeCanBeConfirmedByHand() {
        XCTAssertEqual(SetupProgress().current, .developerMode)
        XCTAssertEqual(SetupProgress(developerModeConfirmed: true).current, .pairing)
        // Pairing needs Developer Mode, so an earlier pairing answers it too.
        XCTAssertEqual(SetupProgress(paired: true).current, .vpn)
        XCTAssertEqual(SetupProgress(developerModeOn: false, paired: true).current, .developerMode)
    }

    func testClashMiBeingOffAfterSetupIsFine() {
        XCTAssertNil(SetupProgress(developerModeOn: true, paired: true, vpnConnected: false, tested: true).current)
    }

    func testRemovingThePairingReopensIt() {
        XCTAssertEqual(SetupProgress(developerModeOn: true, paired: false, vpnConnected: true, tested: true).current, .pairing)
    }
}

final class PairingListenerTests: XCTestCase {
    func testAcceptsIPv4AndIPv6() throws {
        let listener = try PairingListener()
        for family in [AF_INET, AF_INET6] {
            let client = connect(family, to: listener.port)
            defer { close(client) }
            let accepted = try XCTUnwrap(listener.accept(until: Date().addingTimeInterval(2)))
            listener.finish(accepted)
        }
    }

    func testStopEndsTheWait() throws {
        let listener = try PairingListener()
        let started = Date()
        DispatchQueue.global().asyncAfter(deadline: .now() + 0.3) { listener.stop() }
        XCTAssertNil(listener.accept(until: started.addingTimeInterval(10)))
        XCTAssertLessThan(Date().timeIntervalSince(started), 3)
        XCTAssertTrue(listener.isStopped)
    }

    func testStopHangsUpOnAnOpenConnection() throws {
        let listener = try PairingListener()
        let client = connect(AF_INET, to: listener.port)
        defer { close(client) }
        let accepted = try XCTUnwrap(listener.accept(until: Date().addingTimeInterval(2)))
        DispatchQueue.global().asyncAfter(deadline: .now() + 0.2) { listener.stop() }
        var byte: UInt8 = 0
        XCTAssertEqual(read(accepted, &byte, 1), 0)
        listener.finish(accepted)
    }

    func testDeadlinePasses() throws {
        XCTAssertNil(try PairingListener().accept(until: Date().addingTimeInterval(0.3)))
    }

    private func connect(_ family: Int32, to port: UInt16) -> Int32 {
        #if canImport(Darwin)
        let fd = socket(family, SOCK_STREAM, 0)
        #else
        let fd = socket(family, Int32(SOCK_STREAM.rawValue), 0)
        #endif
        var storage = sockaddr_storage()
        let length: Int
        if family == AF_INET {
            length = MemoryLayout<sockaddr_in>.size
            withUnsafeMutableBytes(of: &storage) {
                let address = $0.bindMemory(to: sockaddr_in.self)
                address[0].sin_family = sa_family_t(AF_INET)
                address[0].sin_port = port.bigEndian
                address[0].sin_addr.s_addr = UInt32(0x7f00_0001).bigEndian
            }
        } else {
            length = MemoryLayout<sockaddr_in6>.size
            withUnsafeMutableBytes(of: &storage) {
                let address = $0.bindMemory(to: sockaddr_in6.self)
                address[0].sin6_family = sa_family_t(AF_INET6)
                address[0].sin6_port = port.bigEndian
                address[0].sin6_addr = in6addr_loopback
            }
        }
        #if canImport(Darwin)
        storage.ss_len = UInt8(length)
        #endif
        let result = withUnsafePointer(to: &storage) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { address -> Int32 in
                #if canImport(Darwin)
                return Darwin.connect(fd, address, socklen_t(length))
                #else
                return Glibc.connect(fd, address, socklen_t(length))
                #endif
            }
        }
        XCTAssertEqual(result, 0)
        return fd
    }
}
