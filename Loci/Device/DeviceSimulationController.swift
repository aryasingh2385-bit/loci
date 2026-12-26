import Foundation
import UIKit
import UserNotifications

/// Applies the simulated location to the whole iPhone through
/// `DeveloperLocationService`, when the person has switched device-wide mode on.
///
/// The in-app `SimulationEngine` stays the single source of positions; this
/// controller follows it: throttles fast route updates, re-sends the position as
/// a keep-alive, reconnects after a drop and clears the location on stop.
@MainActor
final class DeviceSimulationController: ObservableObject {

    enum Status: Equatable {
        case off
        case connecting
        case active
        case retrying(String)
        /// On mobile data only: iOS won't open a new developer session until
        /// mobile data is off for a moment.
        case needsMobileDataOff

        var title: String {
            switch self {
            case .off: return "Off"
            case .connecting: return "Connecting…"
            case .active: return "Active on whole iPhone"
            case .retrying: return "Interrupted — retrying"
            case .needsMobileDataOff: return "Turn off Mobile Data to connect"
            }
        }
    }

    /// Why the tunnel is down while Loci is trying to connect.
    enum TunnelProblem: Equatable {
        /// Clash Mi was just opened; give it a moment before saying anything.
        case connecting
        /// Clash Mi is off, or opened without connecting (it can after a cold start).
        case notConnected
        /// No Wi-Fi and no mobile data: iOS won't start a VPN.
        case noNetwork
    }

    enum TestResult: Equatable {
        case success
        case failure(String)
    }

    @Published private(set) var status: Status = .off
    @Published private(set) var lastSent: GeoCoordinate?
    @Published private(set) var lastSentAt: Date?
    @Published private(set) var lastError: String?
    /// Connected after mobile data was turned off: tell the person they can turn it back on.
    @Published private(set) var showMobileDataBackOnHint = false
    /// Set while Loci can't connect because Clash Mi's tunnel is down.
    @Published private(set) var tunnelProblem: TunnelProblem?
    /// Stop couldn't reach the iPhone (mobile data only), so the simulated location is
    /// still set. Loci clears it as soon as it can connect.
    @Published private(set) var clearPending = false
    /// What Loci is doing with Apple's developer image, while it's loading it.
    @Published private(set) var imageProgress: String?
    /// Why the developer image couldn't be loaded during a simulation.
    @Published private(set) var imageProblem: String?
    /// The whole connection has worked with the current pairing.
    @Published private(set) var isSetUp: Bool {
        didSet { UserDefaults.standard.set(isSetUp, forKey: Keys.setUp) }
    }
    @Published var isEnabled: Bool {
        didSet { UserDefaults.standard.set(isEnabled, forKey: Keys.enabled) }
    }
    @Published var tunnelHost: String {
        didSet { UserDefaults.standard.set(tunnelHost, forKey: Keys.host) }
    }
    /// Disconnect Clash Mi after Stop Simulation (on by default).
    @Published var disconnectVPNOnStop: Bool {
        didSet { UserDefaults.standard.set(disconnectVPNOnStop, forKey: Keys.disconnectOnStop) }
    }

    let pairing: PairingStore
    let transport = NetworkTransport()
    private let service = DeveloperLocationService()
    private var policy = DeviceUpdatePolicy()
    private var target: GeoCoordinate?
    private var inFlight = false
    private var clearInFlight = false
    private var lastFailureAt: Date?
    /// Set while Clash Mi is connecting; sending waits for the tunnel. Long enough
    /// for a cold start of Clash Mi and iOS's first "allow VPN" prompt.
    private var waitingForTunnelUntil: Date?
    private let tunnelWait: TimeInterval = 20
    /// What's left of that wait once the person is back in Loci.
    private let returnWait: TimeInterval = 3
    /// Clash Mi was already opened for this start or drop. It doesn't switch back by
    /// itself, so opening it again each time Loci comes to the front would trap the person.
    private var openedVPNApp = false
    /// Goes up with every start and stop, so a slow send from an earlier session is ignored.
    private var session = 0
    private var loopTask: Task<Void, Never>?
    private var backgroundTask: UIBackgroundTaskIdentifier = .invalid
    /// Retries quickly right after a drop, then backs off.
    private var retryInterval: TimeInterval { consecutiveFailures <= 3 ? 2 : 8 }
    private var consecutiveFailures = 0
    /// The developer image is loaded at most once per start, so a refusal can't loop.
    private var triedImage = false
    /// When an active session dropped, so the reconnect alert can say how long it was off.
    private var droppedAt: Date?

    private enum Keys {
        // Old "loki." prefix kept on purpose so saved settings survive the rename.
        static let enabled = "loki.deviceWide.enabled"
        static let host = "loki.deviceWide.host"
        static let setUp = "loci.setup.done"
        static let disconnectOnStop = "loki.deviceWide.disconnectVPNOnStop"
    }

    init(pairing: PairingStore) {
        self.pairing = pairing
        // On by default: whole iPhone is the normal mode once a pairing file is in.
        isEnabled = UserDefaults.standard.object(forKey: Keys.enabled) as? Bool ?? true
        tunnelHost = UserDefaults.standard.string(forKey: Keys.host) ?? LoopbackTunnel.defaultHost
        disconnectVPNOnStop = UserDefaults.standard.object(forKey: Keys.disconnectOnStop) as? Bool ?? true
        isSetUp = UserDefaults.standard.bool(forKey: Keys.setUp)
        pairing.onChange = { [weak self] in self?.pairingChanged() }
        transport.onChange = { [weak self] in self?.networkChanged() }
    }

    /// Wi-Fi or mobile data came or went.
    private func networkChanged() {
        if transport.cellularAvailable { showMobileDataBackOnHint = false }
        if clearPending && !transport.isCellularOnly { retryPendingClear() }
        if status == .needsMobileDataOff && !transport.isCellularOnly {
            lastFailureAt = nil
            tick()
        }
    }

    /// A new pairing has to be tested again, and an open session belongs to the old one.
    private func pairingChanged() {
        isSetUp = false
        if status == .off { service.disconnect() }
    }

    var isIncludedInBuild: Bool { DeveloperLocationService.isIncludedInBuild }
    var canEnable: Bool { isIncludedInBuild && pairing.hasFile }
    var isRunning: Bool { status != .off }

    /// Host with any CIDR suffix stripped ("10.7.0.1/32" → "10.7.0.1").
    var resolvedHost: String {
        let trimmed = tunnelHost.trimmingCharacters(in: .whitespacesAndNewlines)
        let host = trimmed.split(separator: "/").first.map(String.init) ?? trimmed
        return host.isEmpty ? LoopbackTunnel.defaultHost : host
    }

    // MARK: Following the in-app simulation

    /// Called for every in-app simulated fix.
    func follow(_ coordinate: GeoCoordinate) {
        guard isEnabled, canEnable else { return }
        target = coordinate
        if status == .off {
            session += 1
            openedVPNApp = false
            triedImage = false
            imageProblem = nil
            requestNotificationPermission()
            showMobileDataBackOnHint = false
            status = transport.isCellularOnly ? .needsMobileDataOff : .connecting
            // Starting: have Clash Mi connect first if the tunnel is down.
            connectTunnelIfNeeded()
        }
        ensureLoop()
        tick()
    }

    /// Opens Clash Mi if the tunnel is down, once per start or drop.
    private func connectTunnelIfNeeded() {
        guard !openedVPNApp, LoopbackTunnel.connectIfNeeded(host: resolvedHost) else { return }
        openedVPNApp = true
        waitingForTunnelUntil = Date().addingTimeInterval(tunnelWait)
        // Loci is about to leave the screen: stay awake to connect behind Clash Mi.
        beginBackgroundTask()
    }

    /// The person tapped "Clash Mi isn't connected": open it again.
    func openVPNApp() {
        guard target != nil, status != .active else { return }
        openedVPNApp = true
        lastFailureAt = nil
        waitingForTunnelUntil = Date().addingTimeInterval(tunnelWait)
        beginBackgroundTask()
        LoopbackTunnel.openApp()
    }

    /// Checked on every tick, so the message goes away as soon as Clash Mi connects.
    private func updateTunnelProblem() {
        var problem: TunnelProblem?
        if target != nil, status != .active, !LoopbackTunnel.isRouted(to: resolvedHost) {
            if waitingForTunnelUntil != nil {
                problem = .connecting
            } else {
                problem = transport.wifiAvailable || transport.cellularAvailable ? .notConnected : .noNetwork
            }
        }
        if tunnelProblem != problem { tunnelProblem = problem }
    }

    /// Called when Loci comes back to the foreground, e.g. from Clash Mi.
    /// Retries straight away instead of waiting.
    func reconnectNow() {
        if clearPending { retryPendingClear() }
        guard target != nil else { return }
        if isRetrying || status == .needsMobileDataOff {
            lastFailureAt = nil
            connectTunnelIfNeeded()
        }
        // Back from Clash Mi without a tunnel: say so soon, not after the full wait.
        if let until = waitingForTunnelUntil, tunnelProblem == .connecting {
            waitingForTunnelUntil = min(until, Date().addingTimeInterval(returnWait))
        }
        tick()
    }

    /// Called when the in-app simulation stops, or device-wide mode is turned off.
    func stop() async {
        // An auto-stop calls this twice; the second call must not cut the first one short.
        guard isRunning else { return }
        session += 1
        let stopped = session
        loopTask?.cancel()
        loopTask = nil
        target = nil
        policy.reset()
        lastFailureAt = nil
        consecutiveFailures = 0
        droppedAt = nil
        waitingForTunnelUntil = nil
        tunnelProblem = nil
        imageProblem = nil
        // Counts a send still in flight, and an earlier stop that couldn't clear.
        let mayHaveMoved = lastSent != nil || inFlight || clearPending
        inFlight = false
        lastSent = nil
        beginBackgroundTask()
        status = .off
        showMobileDataBackOnHint = false
        var failure: String?
        if mayHaveMoved {
            do {
                try await service.clear(pairingFile: pairing.fileURL, host: resolvedHost)
            } catch {
                failure = error.localizedDescription
            }
        } else {
            service.disconnect()
        }
        clearPending = failure != nil
        // Started again while clearing: the new session owns the tunnel now.
        guard session == stopped else { return }
        lastError = failure
        endBackgroundTask()
        // The location is cleared first, because clearing needs the tunnel.
        if failure == nil && disconnectVPNOnStop {
            LoopbackTunnel.disconnectIfConnected(host: resolvedHost)
        }
    }

    /// Tries again to put the real location back after a Stop that couldn't reach the iPhone.
    private func retryPendingClear() {
        guard clearPending, !clearInFlight, target == nil else { return }
        clearInFlight = true
        let file = pairing.fileURL
        let host = resolvedHost
        Task { [weak self] in
            guard let self else { return }
            do {
                try await self.service.clear(pairingFile: file, host: host)
                self.clearPending = false
                self.lastError = nil
                if self.disconnectVPNOnStop, self.target == nil { LoopbackTunnel.disconnectIfConnected(host: host) }
            } catch {
                self.lastError = error.localizedDescription
            }
            self.clearInFlight = false
        }
    }

    /// Opens the tunnel and the location service without moving the phone.
    func testConnection() async -> TestResult {
        guard isIncludedInBuild else { return .failure(DeviceEngineError.notInThisBuild.localizedDescription) }
        guard pairing.hasFile else { return .failure(DeviceEngineError.noPairingFile.localizedDescription) }
        do {
            do {
                try await service.connect(pairingFile: pairing.fileURL, host: resolvedHost)
            } catch DeviceEngineError.imageMissing {
                try await loadImage()
                try await service.connect(pairingFile: pairing.fileURL, host: resolvedHost)
            }
            if status == .off { service.disconnect() }
            isSetUp = true
            return .success
        } catch {
            guard LoopbackTunnel.isRouted(to: resolvedHost) else {
                return .failure("Clash Mi's tunnel is off. Open Clash Mi, select the loopback profile and turn it on there.")
            }
            if case DeviceEngineError.tunnel(let detail) = error, detail.localizedCaseInsensitiveContains("timeout") {
                return .failure("Clash Mi is on, but 10.7.0.1 didn't answer. In Clash Mi, set the loopback profile to No Overwrite and reconnect. After a restart, connecting LocalDevVPN once can also help. (\(detail))")
            }
            if case DeviceEngineError.tunnel(let detail) = error, detail.contains("socket io failed") {
                return .failure("Clash Mi works, but the iPhone's developer service isn't answering. Check that Developer Mode is on and you're on Wi-Fi, then restart the iPhone. (\(detail))")
            }
            return .failure(error.localizedDescription)
        }
    }

    /// Downloads Apple's developer image if needed and loads it onto the iPhone.
    private func loadImage() async throws {
        defer { imageProgress = nil }
        imageProgress = DeveloperImage.isDownloaded ? "Loading Apple's developer image…" : "Downloading Apple's developer image (20 MB)…"
        let image: DeveloperImage
        do {
            image = try await DeveloperImage.load()
        } catch {
            throw DeviceEngineError.imageFailed(error.localizedDescription)
        }
        imageProgress = "Loading Apple's developer image…"
        do {
            try await service.loadImage(image, pairingFile: pairing.fileURL, host: resolvedHost)
        } catch {
            // The saved copy may be too old for this iOS version.
            if case DeviceEngineError.imageFailed = error { DeveloperImage.discard() }
            throw error
        }
        // The location service takes a moment to appear.
        try? await Task.sleep(nanoseconds: 1_500_000_000)
    }

    /// The person tapped the message that the image couldn't be loaded.
    func retryImage() {
        triedImage = false
        imageProblem = nil
        lastFailureAt = nil
        tick()
    }

    /// Battery saver: re-send a parked location less often.
    func setBatterySaver(_ enabled: Bool) {
        policy.keepAliveInterval = enabled ? 8 : 5
    }

    // MARK: Loop

    private func ensureLoop() {
        guard loopTask == nil else { return }
        loopTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 500_000_000)
                guard let self, !Task.isCancelled else { return }
                self.tick()
            }
        }
    }

    private func tick() {
        updateTunnelProblem()
        guard let target, !inFlight else { return }
        let now = Date()
        if let until = waitingForTunnelUntil {
            if now < until && !LoopbackTunnel.isRouted(to: resolvedHost) { return }
            waitingForTunnelUntil = nil
        }
        if isRetrying || status == .needsMobileDataOff,
           let lastFailureAt, now.timeIntervalSince(lastFailureAt) < retryInterval { return }
        guard policy.shouldSend(target, at: now) || isRetrying || status == .needsMobileDataOff else { return }
        send(target)
    }

    private var isRetrying: Bool {
        if case .retrying = status { return true }
        return false
    }

    private func send(_ coordinate: GeoCoordinate) {
        inFlight = true
        beginBackgroundTask()
        let host = resolvedHost
        let file = pairing.fileURL
        let session = self.session
        Task { [weak self] in
            guard let self else { return }
            do {
                do {
                    try await self.service.setLocation(latitude: coordinate.latitude, longitude: coordinate.longitude,
                                                       pairingFile: file, host: host)
                } catch DeviceEngineError.imageMissing where !self.triedImage && self.session == session {
                    // Normal after an iPhone restart.
                    self.triedImage = true
                    do {
                        try await self.loadImage()
                    } catch {
                        if self.session == session { self.imageProblem = error.localizedDescription }
                        throw error
                    }
                    guard self.session == session else { return } // stopped meanwhile
                    try await self.service.setLocation(latitude: coordinate.latitude, longitude: coordinate.longitude,
                                                       pairingFile: file, host: host)
                }
                guard self.session == session else { return } // stopped meanwhile
                self.policy.markSent(coordinate, at: Date())
                self.lastSent = coordinate
                self.lastSentAt = Date()
                self.lastError = nil
                self.lastFailureAt = nil
                if self.status == .needsMobileDataOff {
                    // Connected while mobile data was off; the session survives turning it back on.
                    self.showMobileDataBackOnHint = true
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                }
                self.clearPending = false
                self.consecutiveFailures = 0
                if let droppedAt = self.droppedAt {
                    self.droppedAt = nil
                    self.notifyReconnected(after: Date().timeIntervalSince(droppedAt))
                }
                self.status = .active
                self.tunnelProblem = nil
                self.imageProblem = nil
                if !self.isSetUp { self.isSetUp = true }
                if self.openedVPNApp {
                    self.openedVPNApp = false
                    self.notifyConnectedBehindVPNApp()
                }
            } catch {
                guard self.session == session else { return }
                let message = error.localizedDescription
                let wasActive = self.status == .active
                self.lastError = message
                self.lastFailureAt = Date()
                self.consecutiveFailures += 1
                if wasActive { self.droppedAt = Date() }
                if self.transport.isCellularOnly {
                    // iOS won't open a new session on mobile data alone.
                    self.status = .needsMobileDataOff
                } else {
                    self.status = .retrying(message)
                }
                if wasActive { self.notifyDrop(self.transport.isCellularOnly ? "Turn off Mobile Data for a moment so Loci can reconnect." : message) }
            }
            self.inFlight = false
        }
    }

    // MARK: Background and notifications

    private func beginBackgroundTask() {
        guard backgroundTask == .invalid else { return }
        backgroundTask = UIApplication.shared.beginBackgroundTask(withName: "Loci device location") { [weak self] in
            Task { @MainActor in self?.endBackgroundTask() }
        }
    }

    private func endBackgroundTask() {
        guard backgroundTask != .invalid else { return }
        UIApplication.shared.endBackgroundTask(backgroundTask)
        backgroundTask = .invalid
    }

    func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    /// Alerts right away when an active whole-iPhone session drops, because other
    /// apps may see the real location until Loci reconnects.
    private func notifyDrop(_ message: String) {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
        let content = UNMutableNotificationContent()
        content.title = "Loci lost the connection"
        content.body = "Apps may see your real location until it's back. Reconnecting now. \(message)"
        content.sound = .default
        content.interruptionLevel = .timeSensitive
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "loci.drop", content: content, trigger: nil))
    }

    /// Clash Mi can't switch back to Loci, so once the location is on, offer a
    /// banner that does it in one tap. Not needed if the person is already back.
    private func notifyConnectedBehindVPNApp() {
        guard UIApplication.shared.applicationState == .background else { return }
        let content = UNMutableNotificationContent()
        content.title = "Your location is on"
        content.body = "Tap to go back to Loci."
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "loci.connected", content: content, trigger: nil))
    }

    private func notifyReconnected(after seconds: TimeInterval) {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        let content = UNMutableNotificationContent()
        content.title = "Loci reconnected"
        content.body = "Your fake location is back on. It was off for about \(max(1, Int(seconds.rounded()))) seconds."
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "loci.drop", content: content, trigger: nil))
    }
}
