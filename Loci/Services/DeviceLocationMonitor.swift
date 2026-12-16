import CoreLocation

/// Reads the device's real CoreLocation feed.
///
/// When Xcode's *Debug ▸ Simulate Location* (or `simctl location` on the iOS
/// Simulator) is active, CoreLocation delivers the simulated fixes here and
/// `isSimulatedBySoftware` becomes true, so the app can show that the
/// developer-tool simulation is in effect.
final class DeviceLocationMonitor: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published private(set) var authorization: CLAuthorizationStatus
    @Published private(set) var location: CLLocation?
    @Published private(set) var isSimulatedBySoftware = false
    @Published private(set) var lastError: String?

    private let manager = CLLocationManager()

    override init() {
        authorization = manager.authorizationStatus
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = kCLDistanceFilterNone
    }

    var isAuthorized: Bool {
        authorization == .authorizedWhenInUse || authorization == .authorizedAlways
    }

    var authorizationText: String {
        switch authorization {
        case .notDetermined: return "Not requested"
        case .restricted: return "Restricted"
        case .denied: return "Denied — enable in Settings"
        case .authorizedAlways: return "Always"
        case .authorizedWhenInUse: return "While Using"
        @unknown default: return "Unknown"
        }
    }

    func requestAccess() {
        switch authorization {
        case .notDetermined: manager.requestWhenInUseAuthorization()
        case .authorizedAlways, .authorizedWhenInUse: manager.startUpdatingLocation()
        default: break
        }
    }

    func startIfAuthorized() {
        if isAuthorized { manager.startUpdatingLocation() }
    }

    func stop() {
        manager.stopUpdatingLocation()
    }

    /// Keeps Loci running in the background (blue status-bar pill) while the
    /// device-wide simulation is active, so the session isn't suspended.
    /// Requires `location` in UIBackgroundModes.
    func setBackgroundUpdates(_ enabled: Bool) {
        guard isAuthorized else { return }
        manager.allowsBackgroundLocationUpdates = enabled
        manager.showsBackgroundLocationIndicator = enabled
        manager.pausesLocationUpdatesAutomatically = !enabled
        if enabled { manager.startUpdatingLocation() }
    }

    /// Battery saver: coarse, rare real-GPS fixes. Updates keep running (at low
    /// power) because they are what keeps Loci alive in the background.
    func setLowPower(_ enabled: Bool) {
        manager.desiredAccuracy = enabled ? kCLLocationAccuracyThreeKilometers : kCLLocationAccuracyBest
        manager.distanceFilter = enabled ? 1000 : kCLDistanceFilterNone
    }

    // MARK: CLLocationManagerDelegate

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorization = manager.authorizationStatus
        if isAuthorized { manager.startUpdatingLocation() }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let latest = locations.last else { return }
        location = latest
        isSimulatedBySoftware = latest.sourceInformation?.isSimulatedBySoftware ?? false
        lastError = nil
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        if let clError = error as? CLError, clError.code == .locationUnknown { return }
        lastError = error.localizedDescription
    }
}
