import Foundation
import UIKit
import UserNotifications
#if canImport(idevice)
import idevice
#endif

/// Pairs Loci with the iPhone it runs on, so no computer has to make a pairing file.
///
/// Since iOS 27, Settings ▸ Developer Mode lists nearby computers that can be paired.
/// Loci announces itself there. The person picks it and types the code Loci shows, and
/// iOS hands over the same kind of record a pairing file holds.
@MainActor
final class PhonePairing: ObservableObject {
    enum State: Equatable {
        case idle
        case starting
        /// Listed in Settings. `retry` is true after an attempt that didn't work.
        case waiting(retry: Bool)
        case code(String)
        case failed(String)
    }

    @Published private(set) var state: State = .idle

    static var isSupported: Bool {
        DeveloperLocationService.isIncludedInBuild && ProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 27
    }

    var isRunning: Bool {
        switch state {
        case .starting, .waiting, .code: return true
        case .idle, .failed: return false
        }
    }

    private let store: PairingStore
    private let announcer = PairingAnnouncer()
    private var listener: PairingListener?
    /// Goes up with every start and cancel, so an older attempt can't change the state.
    private var attempt = 0
    private var backgroundTask: UIBackgroundTaskIdentifier = .invalid

    private static let noticeID = "loci.pairing"
    private static let timeLimit: TimeInterval = 600

    init(store: PairingStore) {
        self.store = store
    }

    func start(onWiFi: Bool) {
        guard !isRunning else { return }
        guard onWiFi else {
            state = .failed("Join a Wi-Fi network first. iOS only looks for devices to pair with on Wi-Fi.")
            return
        }
        attempt += 1
        let attempt = attempt
        state = .starting
        beginBackgroundTask()
        Task {
            // The code shows up while Settings is in front, so it's sent as a notification too.
            _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
            guard self.attempt == attempt else { return }
            announceAndWait(attempt)
        }
    }

    func cancel() {
        guard isRunning else { return }
        end(.idle)
        clearNotice()
    }

    /// Back in Loci, where the code is on screen.
    func clearNotice() {
        let center = UNUserNotificationCenter.current()
        center.removeDeliveredNotifications(withIdentifiers: [Self.noticeID])
        center.removePendingNotificationRequests(withIdentifiers: [Self.noticeID])
    }

    private func end(_ state: State) {
        attempt += 1
        announcer.stop()
        listener?.stop()
        listener = nil
        self.state = state
        endBackgroundTask()
    }

    private func announceAndWait(_ attempt: Int) {
        do {
            let host = try PairingHost(name: "Loci")
            let listener = try PairingListener()
            self.listener = listener
            announcer.start(host: host, port: listener.port) { [weak self] message in
                guard let self, self.attempt == attempt else { return }
                self.end(.failed(message))
            }
            state = .waiting(retry: false)
            let deadline = Date().addingTimeInterval(Self.timeLimit)
            let report: @Sendable (PairingHost.Event) -> Void = { [weak self] event in
                Task { @MainActor in self?.handle(event, attempt: attempt) }
            }
            DispatchQueue.global(qos: .userInitiated).async {
                host.run(on: listener, until: deadline, report: report)
            }
        } catch {
            end(.failed(error.localizedDescription))
        }
    }

    private func handle(_ event: PairingHost.Event, attempt: Int) {
        guard self.attempt == attempt else { return }
        switch event {
        case .code(let code):
            state = .code(code)
            notify(title: "Pairing code: \(code)", body: "Type it in the Settings prompt.")
        case .failedOnce:
            state = .waiting(retry: true)
            notify(title: "That didn't work", body: "Tap Loci under Other Devices again to get a new code.")
        case .timedOut:
            end(.failed("Nothing connected for 10 minutes, so Loci stopped waiting."))
        case .paired(let data):
            do {
                try store.importData(data)
                end(.idle)
                notify(title: "Paired", body: "Tap to go back to Loci.")
            } catch {
                end(.failed(error.localizedDescription))
            }
        }
    }

    private func notify(title: String, body: String) {
        guard UIApplication.shared.applicationState != .active else { return }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: Self.noticeID, content: content, trigger: nil))
    }

    // MARK: Background time

    /// Covers the switch to Settings. The background location session keeps Loci going after that.
    private func beginBackgroundTask() {
        guard backgroundTask == .invalid else { return }
        backgroundTask = UIApplication.shared.beginBackgroundTask(withName: "Loci pairing") { [weak self] in
            Task { @MainActor in self?.endBackgroundTask() }
        }
    }

    private func endBackgroundTask() {
        guard backgroundTask != .invalid else { return }
        UIApplication.shared.endBackgroundTask(backgroundTask)
        backgroundTask = .invalid
    }
}

/// Lists Loci under Other Devices in Settings, over Bonjour.
@MainActor
private final class PairingAnnouncer: NSObject, NetServiceDelegate {
    private var service: NetService?
    private var onFailure: ((String) -> Void)?

    func start(host: PairingHost, port: UInt16, onFailure: @escaping (String) -> Void) {
        stop()
        self.onFailure = onFailure
        let service = NetService(domain: "local.", type: PairingHost.serviceType, name: host.serviceName, port: Int32(port))
        service.setTXTRecord(NetService.data(fromTXTRecord: host.txtRecord))
        service.delegate = self
        service.publish()
        self.service = service
    }

    func stop() {
        service?.delegate = nil
        service?.stop()
        service = nil
        onFailure = nil
    }

    nonisolated func netService(_ sender: NetService, didNotPublish errorDict: [String: NSNumber]) {
        let code = errorDict[NetService.errorCode]?.intValue ?? 0
        Task { @MainActor in
            self.onFailure?("iOS didn't let Loci appear in Settings. Turn Loci on in Settings ▸ Privacy & Security ▸ Local Network, then try again. (code \(code))")
        }
    }
}

/// The computer's side of iOS 27's pairing, from the idevice library.
final class PairingHost: @unchecked Sendable {
    enum Event: Sendable {
        case code(String)
        /// A wrong code or a dropped connection. It's still waiting for another try.
        case failedOnce
        case timedOut
        case paired(Data)
    }

    static let serviceType = "_remotepairing-pairable-host._tcp."

    #if canImport(idevice)
    let serviceName: String
    let txtRecord: [String: Data]
    private let handle: OpaquePointer

    init(name: String) throws {
        var newHandle: OpaquePointer?
        var id: UnsafeMutablePointer<CChar>?
        var txt: UnsafeMutablePointer<UInt8>?
        var txtLength: UInt = 0
        let failure = DeveloperLocationService.consume(
            pairable_host_prepare(name, nil, false, &newHandle, &id, &txt, &txtLength, nil))
        if let failure { throw DeviceEngineError.pairingFailed(failure) }
        guard let newHandle, let id, let txt else { throw DeviceEngineError.pairingFailed("no identity") }
        defer {
            idevice_string_free(id)
            idevice_data_free(txt, txtLength)
        }
        handle = newHandle
        serviceName = String(cString: id)
        let record = try? PropertyListSerialization.propertyList(from: Data(bytes: txt, count: Int(txtLength)),
                                                                 options: [], format: nil)
        txtRecord = (record as? [String: String] ?? [:]).mapValues { Data($0.utf8) }
    }

    deinit { pairable_host_free(handle) }

    /// Blocks until the iPhone is paired, the listener is stopped or time runs out.
    func run(on listener: PairingListener, until deadline: Date, report: @escaping @Sendable (Event) -> Void) {
        while let client = listener.accept(until: deadline) {
            let codes = CodeReceiver { report(.code($0)) }
            var record: OpaquePointer?
            let failure = DeveloperLocationService.consume(
                pairable_host_accept_fd(handle, client, { code, context in
                    guard let code, let context else { return }
                    Unmanaged<CodeReceiver>.fromOpaque(context).takeUnretainedValue().receive(String(cString: code))
                }, Unmanaged.passUnretained(codes).toOpaque(), nil, &record))
            listener.finish(client)
            let shownCode = withExtendedLifetime(codes) { codes.received }
            if failure == nil, let record {
                defer { rp_pairing_file_free(record) }
                if let data = Self.data(of: record) {
                    report(.paired(data))
                    return
                }
            }
            if listener.isStopped { return }
            // Without a code nobody was pairing yet, so there's nothing to say.
            if shownCode { report(.failedOnce) }
        }
        if !listener.isStopped { report(.timedOut) }
    }

    private static func data(of record: OpaquePointer) -> Data? {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: file) }
        guard DeveloperLocationService.consume(rp_pairing_file_write(record, file.path)) == nil else { return nil }
        return try? Data(contentsOf: file)
    }

    private final class CodeReceiver {
        private(set) var received = false
        private let onCode: (String) -> Void
        init(onCode: @escaping (String) -> Void) { self.onCode = onCode }
        func receive(_ code: String) {
            received = true
            onCode(code)
        }
    }
    #else
    let serviceName = ""
    let txtRecord: [String: Data] = [:]
    init(name: String) throws { throw DeviceEngineError.notInThisBuild }
    func run(on listener: PairingListener, until deadline: Date, report: @escaping @Sendable (Event) -> Void) {}
    #endif
}
