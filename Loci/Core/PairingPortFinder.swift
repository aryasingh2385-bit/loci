import Foundation
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

/// Finds the port of the iPhone's own remote-pairing service.
///
/// It's normally 49152, the first dynamic port, but iOS can start it on another one,
/// and then 49152 refuses connections until the iPhone restarts. Everything here
/// blocks, so call it off the main thread.
struct PairingPortFinder {
    enum Answer: Equatable {
        /// The remote-pairing service answered its handshake.
        case service
        /// Something else is listening there.
        case other
        case refused
        /// Nothing came back: the tunnel isn't carrying the connection.
        case silent
    }

    static let defaultPort: UInt16 = 49152

    let host: String
    var ports: ClosedRange<UInt16> = 49152...65535
    /// Longest wait for one connection, or for one batch of a scan.
    var connectTimeout: TimeInterval = 1.5
    var replyTimeout: TimeInterval = 3
    var scanLimit: TimeInterval = 45
    /// iOS lets an app open 256 files by default, so this stays well below.
    var batchSize = 100

    /// The port to use: the one that worked last time, the default, or the one a scan finds.
    /// Returns nil when there's nothing better to try than the default.
    func find(lastKnown: UInt16?) -> UInt16? {
        var candidates = [Self.defaultPort]
        if let lastKnown, lastKnown != Self.defaultPort { candidates.insert(lastKnown, at: 0) }
        for port in candidates {
            switch probe(port) {
            case .service: return port
            case .silent: return nil // A scan would only time out too.
            case .refused, .other: continue
            }
        }
        return scan(skipping: Set(candidates))
    }

    /// Connects to one port and checks that the remote-pairing service answers.
    func probe(_ port: UInt16) -> Answer {
        guard let fd = startConnecting(to: port) else { return .silent }
        defer { close(fd) }
        var state = [pollfd(fd: fd, events: Int16(POLLOUT), revents: 0)]
        guard poll(&state, 1, Int32(connectTimeout * 1000)) > 0 else { return .silent }
        let error = socketError(fd)
        guard error == 0 else { return error == ECONNREFUSED ? .refused : .silent }
        return answersHandshake(fd) ? .service : .other
    }

    // MARK: Scan

    private func scan(skipping skipped: Set<UInt16>) -> UInt16? {
        let deadline = Date().addingTimeInterval(scanLimit)
        var next = Int(ports.lowerBound)
        let last = Int(ports.upperBound)
        while next <= last, Date() < deadline {
            let batch = (next...min(next + batchSize - 1, last)).map { UInt16($0) }.filter { !skipped.contains($0) }
            next += batchSize
            for port in openPorts(in: batch) where probe(port) == .service { return port }
        }
        return nil
    }

    /// Connects to every port of a batch at once and returns the ones that accept.
    private func openPorts(in batch: [UInt16]) -> [UInt16] {
        var waiting: [(fd: Int32, port: UInt16)] = batch.compactMap { port in
            startConnecting(to: port).map { ($0, port) }
        }
        defer { waiting.forEach { close($0.fd) } }
        var open: [UInt16] = []
        let deadline = Date().addingTimeInterval(connectTimeout)
        while !waiting.isEmpty {
            let left = deadline.timeIntervalSinceNow
            guard left > 0 else { break }
            var states = waiting.map { pollfd(fd: $0.fd, events: Int16(POLLOUT), revents: 0) }
            guard poll(&states, nfds_t(states.count), Int32(left * 1000) + 1) > 0 else { break }
            var still: [(fd: Int32, port: UInt16)] = []
            for (entry, state) in zip(waiting, states) {
                if state.revents == 0 {
                    still.append(entry)
                } else {
                    if socketError(entry.fd) == 0 { open.append(entry.port) }
                    close(entry.fd)
                }
            }
            waiting = still
        }
        return open
    }

    // MARK: Sockets

    private func startConnecting(to port: UInt16) -> Int32? {
        var address = sockaddr_in()
        #if canImport(Darwin)
        address.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        let stream = SOCK_STREAM
        #else
        let stream = Int32(SOCK_STREAM.rawValue)
        #endif
        address.sin_family = sa_family_t(AF_INET)
        address.sin_port = port.bigEndian
        guard host.withCString({ inet_pton(AF_INET, $0, &address.sin_addr) }) == 1 else { return nil }

        let fd = socket(AF_INET, stream, 0)
        guard fd >= 0 else { return nil }
        #if canImport(Darwin)
        // Writing to a connection the other side closed must not kill the app.
        var on: Int32 = 1
        setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, &on, socklen_t(MemoryLayout<Int32>.size))
        #endif
        _ = fcntl(fd, F_SETFL, fcntl(fd, F_GETFL) | O_NONBLOCK)
        let result = withUnsafePointer(to: &address) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                connect(fd, $0, socklen_t(MemoryLayout<sockaddr_in>.size))
            }
        }
        // A refusal can come back at once. Keep that socket: socketError reports it.
        if result != 0, errno != EINPROGRESS, errno != ECONNREFUSED {
            close(fd)
            return nil
        }
        return fd
    }

    private func socketError(_ fd: Int32) -> Int32 {
        var error: Int32 = 0
        var length = socklen_t(MemoryLayout<Int32>.size)
        guard getsockopt(fd, SOL_SOCKET, SO_ERROR, &error, &length) == 0 else { return errno }
        guard error == 0 else { return error }
        // No stored error: make sure it's really connected.
        var peer = sockaddr_in()
        var peerLength = socklen_t(MemoryLayout<sockaddr_in>.size)
        let connected = withUnsafeMutablePointer(to: &peer) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { getpeername(fd, $0, &peerLength) }
        }
        return connected == 0 ? 0 : ECONNREFUSED
    }

    /// Sends the service's opening message, as idevice does. Its reply starts with the same magic.
    private func answersHandshake(_ fd: Int32) -> Bool {
        let magic = Array("RPPairing".utf8)
        let hello = #"{"message":{"plain":{"_0":{"request":{"_0":{"handshake":{"_0":{"hostOptions":{"attemptPairVerify":true},"wireProtocolVersion":19}}}}}}},"originatedBy":"host","sequenceNumber":0}"#
        let body = Array(hello.utf8)
        let frame = magic + [UInt8(body.count >> 8), UInt8(body.count & 0xff)] + body
        #if canImport(Darwin)
        let flags: Int32 = 0
        #else
        let flags = Int32(MSG_NOSIGNAL)
        #endif
        guard send(fd, frame, frame.count, flags) == frame.count else { return false }

        var reply: [UInt8] = []
        let deadline = Date().addingTimeInterval(replyTimeout)
        while reply.count < magic.count {
            let left = deadline.timeIntervalSinceNow
            var state = [pollfd(fd: fd, events: Int16(POLLIN), revents: 0)]
            guard left > 0, poll(&state, 1, Int32(left * 1000) + 1) > 0 else { return false }
            var buffer = [UInt8](repeating: 0, count: magic.count - reply.count)
            let count = recv(fd, &buffer, buffer.count, 0)
            guard count > 0 else { return false }
            reply += buffer[0..<count]
        }
        return reply == magic
    }
}
