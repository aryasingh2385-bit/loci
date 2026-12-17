import Combine
import CoreLocation
import Foundation
import UserNotifications

/// Drives the in-app simulated location.
///
/// * Fixed mode emits a fresh `CLLocation` for the chosen coordinate every second,
///   like a stationary GPS fix.
/// * Route mode plays a `RouteTimeline` (from GPX or saved places) at 10 Hz, with
///   correct course and speed, optional looping and playback-rate scaling.
///
/// Anything in the app that needs "the current location" subscribes to `updates`
/// or reads `location` – the same pattern you would use to inject a fake location
/// provider into your own app during testing.
@MainActor
final class SimulationEngine: ObservableObject {
    enum Mode: Equatable {
        case idle, fixed, route
    }

    struct LogEntry: Identifiable, Equatable {
        let id = UUID()
        let location: CLLocation
    }

    @Published private(set) var mode: Mode = .idle
    @Published private(set) var location: CLLocation?
    @Published private(set) var isPaused = false
    @Published private(set) var isFinished = false
    @Published private(set) var progress: Double = 0
    @Published private(set) var routeElapsed: TimeInterval = 0
    @Published private(set) var routeDuration: TimeInterval = 0
    @Published private(set) var routeDistance: Double = 0
    @Published private(set) var routeName: String?
    @Published private(set) var routeCoordinates: [CLLocationCoordinate2D] = []
    @Published private(set) var sessionStart: Date?
    @Published private(set) var log: [LogEntry] = []
    @Published var playbackRate: Double = 1
    @Published var loops = false
    /// The spot a fixed simulation is parked on (without wobble).
    @Published private(set) var fixedTarget: GeoCoordinate?

    /// Makes a parked location drift a few metres like real GPS.
    @Published var wobble: Bool = UserDefaults.standard.object(forKey: "loci.wobble") as? Bool ?? true {
        didSet {
            UserDefaults.standard.set(wobble, forKey: "loci.wobble")
            if !wobble { wobbleOffset = (0, 0) }
        }
    }

    /// Battery saver: while parked, send the location every few seconds instead of every second.
    @Published var batterySaver: Bool = UserDefaults.standard.bool(forKey: "loci.batterySaver") {
        didSet { UserDefaults.standard.set(batterySaver, forKey: "loci.batterySaver") }
    }
    /// Seconds between updates while parked.
    private var fixedInterval: TimeInterval { batterySaver ? 8 : 1 }

    /// Auto-stop length picked by the person (nil = off). Applies to the running session too.
    @Published var autoStopAfter: TimeInterval? {
        didSet { autoStopAt = (isActive ? autoStopAfter.map { Date().addingTimeInterval($0) } : nil) }
    }
    /// When the running session will stop on its own.
    @Published private(set) var autoStopAt: Date?
    /// Called after an auto-stop, so whole-iPhone mode is cleared even if the
    /// app is in the background and SwiftUI isn't redrawing.
    var onAutoStop: (() -> Void)?

    /// Stream of every simulated fix, for in-app consumers.
    let updates = PassthroughSubject<CLLocation, Never>()

    var isActive: Bool { mode != .idle }

    private var timeline: RouteTimeline?
    private var fixedCoordinate: GeoCoordinate?
    private var loopTask: Task<Void, Never>?
    private var lastTick: Date?
    private var lastLogged: Date = .distantPast
    private var lastFixedEmit: Date = .distantPast
    /// Current wobble offset in metres (east, north).
    private var wobbleOffset: (east: Double, north: Double) = (0, 0)
    /// Largest drift from the chosen spot, in metres.
    private let wobbleRadius = 5.0

    // MARK: Control

    func startFixed(at coordinate: GeoCoordinate) {
        timeline = nil
        routeCoordinates = []
        routeName = nil
        routeDuration = 0
        routeDistance = 0
        routeElapsed = 0
        progress = 0
        isPaused = false
        isFinished = false
        fixedCoordinate = coordinate
        fixedTarget = coordinate
        wobbleOffset = (0, 0)
        if mode == .idle { beginSession() }
        mode = .fixed
        emit(coordinate, course: -1, speed: 0, forceLog: true)
        lastFixedEmit = Date()
        ensureLoop()
    }

    func startRoute(_ route: RouteTimeline, name: String?) {
        timeline = route
        fixedCoordinate = nil
        routeCoordinates = route.coordinates.map(\.clCoordinate)
        routeName = name
        routeDuration = route.duration
        routeDistance = route.totalDistance
        routeElapsed = 0
        progress = 0
        isPaused = false
        isFinished = false
        fixedTarget = nil
        if mode == .idle { beginSession() }
        mode = .route
        let s = route.sample(at: 0)
        emit(s.coordinate, course: s.course, speed: s.speed, forceLog: true)
        ensureLoop()
    }

    func togglePause() {
        guard mode == .route else { return }
        if isFinished {
            restartRoute()
        } else {
            isPaused.toggle()
        }
    }

    func restartRoute() {
        guard mode == .route else { return }
        routeElapsed = 0
        progress = 0
        isFinished = false
        isPaused = false
    }

    func stop() {
        loopTask?.cancel()
        loopTask = nil
        lastTick = nil
        mode = .idle
        location = nil
        timeline = nil
        fixedCoordinate = nil
        fixedTarget = nil
        autoStopAt = nil
        wobbleOffset = (0, 0)
        routeCoordinates = []
        routeName = nil
        routeElapsed = 0
        routeDuration = 0
        routeDistance = 0
        progress = 0
        isPaused = false
        isFinished = false
        sessionStart = nil
    }

    /// Joystick: moves the parked spot by a few metres, with a heading and speed,
    /// as if you were walking or driving there.
    func nudge(east: Double, north: Double, speed: Double) {
        guard mode == .fixed, let c = fixedCoordinate, east != 0 || north != 0 else { return }
        let metresPerDegLon = max(1, 111_320.0 * cos(c.latitude * .pi / 180))
        let next = GeoCoordinate(latitude: c.latitude + north / 111_320.0,
                                 longitude: c.longitude + east / metresPerDegLon)
        guard next.isValid else { return }
        fixedCoordinate = next
        fixedTarget = next
        var course = atan2(east, north) * 180 / .pi
        if course < 0 { course += 360 }
        lastFixedEmit = Date()
        emit(next, course: course, speed: speed)
    }

    private func beginSession() {
        sessionStart = Date()
        autoStopAt = autoStopAfter.map { Date().addingTimeInterval($0) }
    }

    /// Random walk that keeps pulling back toward the centre, so the fix wanders
    /// slowly within `wobbleRadius` metres instead of jumping around.
    private func wobbled(_ c: GeoCoordinate) -> GeoCoordinate {
        guard wobble else { return c }
        var east = wobbleOffset.east * 0.85 + Double.random(in: -0.9...0.9)
        var north = wobbleOffset.north * 0.85 + Double.random(in: -0.9...0.9)
        let r = (east * east + north * north).squareRoot()
        if r > wobbleRadius { east *= wobbleRadius / r; north *= wobbleRadius / r }
        wobbleOffset = (east, north)
        let metresPerDegLat = 111_320.0
        let metresPerDegLon = max(1, 111_320.0 * cos(c.latitude * .pi / 180))
        return GeoCoordinate(latitude: c.latitude + north / metresPerDegLat,
                             longitude: c.longitude + east / metresPerDegLon)
    }

    private func autoStop() {
        stop()
        onAutoStop?()
        let content = UNMutableNotificationContent()
        content.title = "Loci stopped"
        content.body = "The auto-stop timer ran out. Your real location is back."
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "loci.autostop", content: content, trigger: nil))
    }

    // MARK: Loop

    private func ensureLoop() {
        lastTick = Date()
        guard loopTask == nil else { return }
        loopTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 100_000_000)
                guard let self, !Task.isCancelled else { return }
                self.tick()
            }
        }
    }

    private func tick() {
        let now = Date()
        let dt = now.timeIntervalSince(lastTick ?? now)
        lastTick = now

        if let autoStopAt, now >= autoStopAt {
            autoStop()
            return
        }

        switch mode {
        case .idle:
            return
        case .fixed:
            guard let c = fixedCoordinate, now.timeIntervalSince(lastFixedEmit) >= fixedInterval else { return }
            lastFixedEmit = now
            emit(wobbled(c), course: -1, speed: 0)
        case .route:
            guard let timeline else { return }
            guard !isPaused, !isFinished else { return }
            routeElapsed += dt * playbackRate
            if routeElapsed >= timeline.duration && loops {
                routeElapsed = routeElapsed.truncatingRemainder(dividingBy: max(timeline.duration, 0.001))
            }
            let s = timeline.sample(at: routeElapsed)
            progress = s.progress
            if s.isFinished {
                routeElapsed = timeline.duration
                isFinished = true
            }
            emit(s.coordinate, course: s.course, speed: s.speed * playbackRate, forceLog: s.isFinished)
        }
    }

    private func emit(_ coordinate: GeoCoordinate, course: Double, speed: Double, forceLog: Bool = false) {
        let now = Date()
        let fix = CLLocation(coordinate: coordinate.clCoordinate,
                             altitude: 0,
                             horizontalAccuracy: 5,
                             verticalAccuracy: -1,
                             course: course,
                             speed: speed,
                             timestamp: now)
        location = fix
        updates.send(fix)
        if forceLog || now.timeIntervalSince(lastLogged) >= 1 {
            lastLogged = now
            log.insert(LogEntry(location: fix), at: 0)
            if log.count > 30 { log.removeLast(log.count - 30) }
        }
    }
}
