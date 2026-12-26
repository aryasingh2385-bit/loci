import Foundation
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

/// Waits for the iPhone's Settings app to connect while Loci pairs with it.
/// `accept` blocks, so call it off the main thread. `stop` works from any thread.
final class PairingListener: @unchecked Sendable {
    struct ListenError: LocalizedError {
        let code: Int32
        var errorDescription: String? { "Couldn't open a port for pairing (\(String(cString: strerror(code))))." }
    }

    let port: UInt16
    private let fd: Int32
    private let lock = NSLock()
    private var stopped = false
    private var connection: Int32?

    /// Listens on a free port, for IPv4 and IPv6 alike.
    init() throws {
        #if canImport(Darwin)
        let stream = SOCK_STREAM
        #else
        let stream = Int32(SOCK_STREAM.rawValue)
        #endif
        fd = socket(AF_INET6, stream, 0)
        guard fd >= 0 else { throw ListenError(code: errno) }
        var off: Int32 = 0
        setsockopt(fd, Int32(IPPROTO_IPV6), IPV6_V6ONLY, &off, socklen_t(MemoryLayout<Int32>.size))

        var address = sockaddr_in6()
        address.sin6_family = sa_family_t(AF_INET6)
        address.sin6_addr = in6addr_any
        var length = socklen_t(MemoryLayout<sockaddr_in6>.size)
        #if canImport(Darwin)
        address.sin6_len = UInt8(length)
        #endif
        let fd = self.fd
        let ready = withUnsafeMutablePointer(to: &address) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                bind(fd, $0, length) == 0 && listen(fd, 4) == 0 && getsockname(fd, $0, &length) == 0
            }
        }
        guard ready else {
            let code = errno
            close(fd)
            throw ListenError(code: code)
        }
        port = UInt16(bigEndian: address.sin6_port)
    }

    deinit { close(fd) }

    var isStopped: Bool { lock.withLock { stopped } }

    /// The next connection, or nil once `stop` is called or the deadline passes.
    /// Give it back with `finish`.
    func accept(until deadline: Date) -> Int32? {
        while !isStopped, Date() < deadline {
            var state = [pollfd(fd: fd, events: Int16(POLLIN), revents: 0)]
            guard poll(&state, 1, 200) > 0 else { continue }
            #if canImport(Darwin)
            let client = Darwin.accept(fd, nil, nil)
            #else
            let client = Glibc.accept(fd, nil, nil)
            #endif
            guard client >= 0 else { continue }
            let keep = lock.withLock { () -> Bool in
                if !stopped { connection = client }
                return !stopped
            }
            if keep { return client }
            close(client)
        }
        return nil
    }

    func finish(_ client: Int32) {
        lock.withLock {
            connection = nil
            close(client)
        }
    }

    /// Ends the wait, and hangs up on a pairing that's under way.
    func stop() {
        lock.withLock {
            stopped = true
            if let connection { shutdown(connection, Int32(SHUT_RDWR)) }
        }
    }
}
