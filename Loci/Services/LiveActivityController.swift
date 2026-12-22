import ActivityKit
import CoreLocation
import Foundation

/// Shows the running simulation as a Live Activity: Dynamic Island and Lock Screen.
///
/// The app calls `sync` whenever the simulation or whole-iPhone status changes.
/// The elapsed timer is rendered by the system, so updates are only pushed when
/// something visible changes (place, status, mode), and at most every 15 s for
/// route progress.
@MainActor
final class LiveActivityController: ObservableObject {
    typealias State = LociActivityAttributes.ContentState

    @Published private(set) var lastError: String?

    private var activity: Activity<LociActivityAttributes>?
    private var lastState: State?
    private var lastPushAt: Date = .distantPast
    private let geocoder = CLGeocoder()
    private var placeName: String?
    private var placeCoordinate: CLLocation?
    private var lastGeocodeAt: Date = .distantPast

    var isAvailable: Bool { ActivityAuthorizationInfo().areActivitiesEnabled }

    init() {
        // An activity left over from a previous launch (e.g. the app was closed
        // from the app switcher) no longer matches anything running.
        let leftovers = Activity<LociActivityAttributes>.activities
        if !leftovers.isEmpty {
            Task { for a in leftovers { await a.end(nil, dismissalPolicy: .immediate) } }
        }
    }

    /// Brings the Live Activity in line with the current simulation.
    func sync(simulation: SimulationEngine, deviceWide: DeviceSimulationController, appIsActive: Bool) {
        guard simulation.isActive, let location = simulation.location, let startedAt = simulation.sessionStart else {
            endAll()
            return
        }
        refreshPlaceName(for: location, isRoute: simulation.mode == .route)

        let state = State(
            place: placeTitle(simulation: simulation),
            detail: detail(simulation: simulation, location: location),
            status: status(simulation: simulation, deviceWide: deviceWide),
            wholeIPhone: deviceWide.isEnabled && deviceWide.canEnable,
            startedAt: startedAt,
            expiresAt: ExpiryReminder.expiry
        )

        // iOS ends Live Activities after about 8 hours; start a new one when we can.
        if let current = activity, current.activityState == .ended || current.activityState == .dismissed {
            activity = nil
        }

        if activity == nil {
            guard appIsActive, isAvailable else { return }
            do {
                activity = try Activity.request(
                    attributes: LociActivityAttributes(),
                    content: ActivityContent(state: state, staleDate: nil),
                    pushType: nil
                )
                lastState = state
                lastPushAt = Date()
                lastError = nil
            } catch {
                lastError = error.localizedDescription
            }
            return
        }

        guard state != lastState else { return }
        let important = lastState.map {
            $0.place != state.place || $0.status != state.status || $0.wholeIPhone != state.wholeIPhone || $0.startedAt != state.startedAt
        } ?? true
        guard important || Date().timeIntervalSince(lastPushAt) >= 15 else { return }
        lastState = state
        lastPushAt = Date()
        let current = activity
        Task { await current?.update(ActivityContent(state: state, staleDate: nil)) }
    }

    func endAll() {
        placeName = nil
        placeCoordinate = nil
        lastState = nil
        guard activity != nil || !Activity<LociActivityAttributes>.activities.isEmpty else { return }
        activity = nil
        let all = Activity<LociActivityAttributes>.activities
        Task { for a in all { await a.end(nil, dismissalPolicy: .immediate) } }
    }

    // MARK: Content

    private func placeTitle(simulation: SimulationEngine) -> String {
        if simulation.mode == .route {
            let route = simulation.routeName ?? "Route"
            if let placeName { return "\(route) · \(placeName)" }
            return route
        }
        return placeName ?? "Simulated location"
    }

    private func detail(simulation: SimulationEngine, location: CLLocation) -> String {
        if simulation.mode == .route {
            let percent = Int((simulation.progress * 100).rounded())
            let km = simulation.routeDistance / 1000
            return String(format: "%d%% of %.1f km", percent, km)
        }
        return location.coordinate.geo.decimalString
    }

    private func status(simulation: SimulationEngine, deviceWide: DeviceSimulationController) -> State.Status {
        if simulation.isFinished { return .finished }
        if simulation.isPaused { return .paused }
        if deviceWide.isEnabled && deviceWide.canEnable {
            switch deviceWide.status {
            case .connecting: return .connecting
            case .retrying: return .reconnecting
            case .needsMobileDataOff: return .needsDataOff
            case .active, .off: return .active
            }
        }
        return .active
    }

    /// Reverse-geocodes the simulated position into "Neighbourhood, City",
    /// again only after it has moved 500 m (and, on a route, at most once a minute).
    private func refreshPlaceName(for location: CLLocation, isRoute: Bool) {
        if let last = placeCoordinate {
            let moved = location.distance(from: last)
            if moved < 500 { return }
            if isRoute, Date().timeIntervalSince(lastGeocodeAt) < 60 { return }
        }
        placeCoordinate = location
        lastGeocodeAt = Date()
        geocoder.cancelGeocode()
        geocoder.reverseGeocodeLocation(location) { [weak self] placemarks, _ in
            guard let p = placemarks?.first else {
                // Often fails right after Start, while the VPN is coming up. Try again in a while.
                Task { @MainActor in
                    try? await Task.sleep(nanoseconds: 10_000_000_000)
                    if let self, self.placeCoordinate === location { self.placeCoordinate = nil }
                }
                return
            }
            let parts = [p.subLocality ?? p.name, p.locality ?? p.administrativeArea ?? p.country]
                .compactMap { $0 }
            var unique: [String] = []
            for part in parts where !unique.contains(part) { unique.append(part) }
            let name = unique.isEmpty ? (p.ocean ?? p.inlandWater) : unique.joined(separator: ", ")
            Task { @MainActor in
                guard let self, self.placeCoordinate === location else { return } // moved on or stopped
                self.placeName = name
            }
        }
    }
}
