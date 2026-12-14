import CoreLocation
import MapKit
import SwiftUI

/// UI state shared across the screen: the selected pin, its address, the map
/// camera, sheets and toasts.
@MainActor
final class AppModel: ObservableObject {

    enum Sheet: String, Identifiable {
        case manualEntry, favorites, route, tools, deviceSetup
        var id: String { rawValue }
    }

    struct Toast: Identifiable, Equatable {
        let id = UUID()
        let message: String
        let symbol: String
        var isError = false
    }

    /// Starts on a fixed view of the world. `.automatic` with nothing on the map
    /// left the map at zero size on a fresh install (black screen on iOS 27 beta).
    @Published var position: MapCameraPosition = .region(MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 30, longitude: 0),
        span: MKCoordinateSpan(latitudeDelta: 120, longitudeDelta: 180)))
    @Published var visibleRegion: MKCoordinateRegion?
    @Published var mapStyle: MapStyleOption {
        didSet { UserDefaults.standard.set(mapStyle.rawValue, forKey: Keys.mapStyle) }
    }
    @Published private(set) var selection: GeoCoordinate?
    @Published private(set) var selectionID = UUID()
    @Published private(set) var selectionTitle: String?
    @Published private(set) var selectionAddress: String?
    @Published private(set) var isResolvingAddress = false
    @Published var activeSheet: Sheet?
    @Published var toast: Toast?
    @Published var routeDraft: RouteDraft?
    @Published var isSearchingRemotely = false
    /// Shows the on-screen joystick while a fixed simulation runs.
    @Published var showJoystick = false

    /// Places you started a simulation at, newest first (max 10).
    @Published private(set) var recents: [RecentPlace] = AppModel.loadRecents()

    struct RecentPlace: Codable, Identifiable, Equatable {
        var id = UUID()
        var name: String
        var address: String?
        var coordinate: GeoCoordinate
    }

    /// Remembers a place you simulated, so it shows under Recent in search.
    func addRecent(name: String, address: String?, coordinate: GeoCoordinate) {
        var list = recents.filter { $0.coordinate.distance(to: coordinate) > 50 }
        list.insert(RecentPlace(name: name, address: address, coordinate: coordinate), at: 0)
        recents = Array(list.prefix(10))
        if let data = try? JSONEncoder().encode(recents) {
            UserDefaults.standard.set(data, forKey: "loci.recents")
        }
    }

    func clearRecents() {
        recents = []
        UserDefaults.standard.removeObject(forKey: "loci.recents")
    }

    nonisolated private static func loadRecents() -> [RecentPlace] {
        guard let data = UserDefaults.standard.data(forKey: "loci.recents"),
              let list = try? JSONDecoder().decode([RecentPlace].self, from: data) else { return [] }
        return list
    }

    /// True once the map has jumped to the real location after launch.
    private(set) var didCenterOnUser = false

    private let geocoder = CLGeocoder()
    private var geocodeTask: Task<Void, Never>?

    private enum Keys {
        // Keys keep the old "loki." prefix so settings saved before the rename to Loci survive.
        static let lastLat = "loki.lastLatitude"
        static let lastLon = "loki.lastLongitude"
        static let lastTitle = "loki.lastTitle"
        static let mapStyle = "loki.mapStyle"
    }

    init() {
        let defaults = UserDefaults.standard
        mapStyle = MapStyleOption(rawValue: defaults.string(forKey: Keys.mapStyle) ?? "") ?? .standard
        if defaults.object(forKey: Keys.lastLat) != nil {
            let c = GeoCoordinate(latitude: defaults.double(forKey: Keys.lastLat),
                                  longitude: defaults.double(forKey: Keys.lastLon))
            if c.isValid {
                select(c, title: defaults.string(forKey: Keys.lastTitle), flyTo: false)
                position = .region(MKCoordinateRegion(center: c, meters: 3000))
            }
        }
    }

    // MARK: Selection

    func select(_ coordinate: GeoCoordinate,
                title: String? = nil,
                address: String? = nil,
                flyTo: Bool = true,
                meters: CLLocationDistance = 1500,
                region: MKCoordinateRegion? = nil) {
        guard coordinate.isValid else {
            showToast("That coordinate is out of range", symbol: "exclamationmark.triangle.fill", isError: true)
            return
        }
        withAnimation(Theme.spring) {
            selection = coordinate
            selectionID = UUID()
            selectionTitle = title
            selectionAddress = address
        }
        let defaults = UserDefaults.standard
        defaults.set(coordinate.latitude, forKey: Keys.lastLat)
        defaults.set(coordinate.longitude, forKey: Keys.lastLon)
        defaults.set(title, forKey: Keys.lastTitle)

        if flyTo {
            if let region { fly(to: region) } else { fly(to: coordinate, meters: meters) }
        }
        if address == nil || title == nil {
            resolveAddress(for: coordinate, keepTitle: title != nil)
        } else {
            geocodeTask?.cancel()
            isResolvingAddress = false
        }
    }

    func clearSelection() {
        geocodeTask?.cancel()
        withAnimation(Theme.spring) {
            selection = nil
            selectionTitle = nil
            selectionAddress = nil
            isResolvingAddress = false
        }
        let defaults = UserDefaults.standard
        defaults.removeObject(forKey: Keys.lastLat)
        defaults.removeObject(forKey: Keys.lastLon)
        defaults.removeObject(forKey: Keys.lastTitle)
    }

    var displayTitle: String { selectionTitle ?? "Dropped Pin" }

    private func resolveAddress(for coordinate: GeoCoordinate, keepTitle: Bool) {
        geocodeTask?.cancel()
        geocoder.cancelGeocode()
        isResolvingAddress = true
        geocodeTask = Task { [weak self] in
            // Debounce: CLGeocoder is rate limited and users tap quickly.
            try? await Task.sleep(nanoseconds: 300_000_000)
            guard let self, !Task.isCancelled else { return }
            let location = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
            let placemark = try? await self.geocoder.reverseGeocodeLocation(location).first
            guard !Task.isCancelled, self.selection == coordinate else { return }
            withAnimation(.easeInOut(duration: 0.25)) {
                if let placemark {
                    if !keepTitle { self.selectionTitle = PlacemarkFormatter.title(for: placemark) }
                    self.selectionAddress = PlacemarkFormatter.address(for: placemark)
                } else if !keepTitle {
                    self.selectionTitle = "Dropped Pin"
                }
                self.isResolvingAddress = false
            }
            UserDefaults.standard.set(self.selectionTitle, forKey: Keys.lastTitle)
        }
    }

    // MARK: Search

    func choose(_ completion: MKLocalSearchCompletion) async {
        await runSearch(MKLocalSearch.Request(completion: completion),
                        fallbackTitle: completion.title)
    }

    /// Handles the Return key: coordinates go straight to the map, text runs a full search.
    func submitSearch(_ text: String) async {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if let c = CoordinateParser.parse(trimmed) {
            select(c)
            return
        }
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = trimmed
        if let visibleRegion { request.region = visibleRegion }
        await runSearch(request, fallbackTitle: trimmed)
    }

    private func runSearch(_ request: MKLocalSearch.Request, fallbackTitle: String) async {
        isSearchingRemotely = true
        defer { isSearchingRemotely = false }
        do {
            let response = try await MKLocalSearch(request: request).start()
            guard let item = response.mapItems.first else {
                showToast("No results for “\(fallbackTitle)”", symbol: "magnifyingglass", isError: true)
                return
            }
            let coordinate = item.placemark.coordinate.geo
            let address = PlacemarkFormatter.address(for: item.placemark)
            // Countries and cities come back with a large bounding region; streets with a small one.
            let span = response.boundingRegion.span
            let useRegion = response.mapItems.count == 1 && (span.latitudeDelta > 0.02 || span.longitudeDelta > 0.02)
            select(coordinate,
                   title: item.name ?? fallbackTitle,
                   address: address ?? "",
                   region: useRegion ? response.boundingRegion : nil)
        } catch {
            showToast("Search failed. Check your connection.", symbol: "wifi.exclamationmark", isError: true)
        }
    }

    // MARK: Camera

    func fly(to coordinate: GeoCoordinate, meters: CLLocationDistance = 1500) {
        withAnimation(.easeInOut(duration: 0.9)) {
            position = .region(MKCoordinateRegion(center: coordinate, meters: meters))
        }
    }

    /// On launch, open the map on the person's real location, a few km across.
    func centerOnUserOnce(_ coordinate: GeoCoordinate) {
        guard !didCenterOnUser, coordinate.isValid else { return }
        didCenterOnUser = true
        fly(to: coordinate, meters: 4000)
    }

    func fly(to region: MKCoordinateRegion) {
        withAnimation(.easeInOut(duration: 0.9)) {
            position = .region(region)
        }
    }

    // MARK: GPX import

    func importGPX(from url: URL) {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        do {
            let data = try Data(contentsOf: url)
            loadGPX(data: data, fallbackName: url.deletingPathExtension().lastPathComponent)
        } catch {
            showToast("Couldn't open \(url.lastPathComponent)", symbol: "doc.badge.exclamationmark", isError: true)
        }
    }

    func loadGPX(data: Data, fallbackName: String) {
        do {
            let doc = try GPXParser.parse(data: data)
            let points = doc.playablePoints
            let name = doc.name ?? fallbackName
            if points.count == 1, let only = points.first {
                select(only.coordinate, title: only.name ?? name)
                showToast("Loaded location from GPX", symbol: "mappin.and.ellipse")
                return
            }
            routeDraft = RouteDraft(name: name, points: points)
            if let region = MKCoordinateRegion(fitting: points.map(\.coordinate)) { fly(to: region) }
            activeSheet = .route
            showToast("Loaded \(points.count) points", symbol: "point.topleft.down.to.point.bottomright.curvepath.fill")
        } catch {
            showToast(error.localizedDescription, symbol: "doc.badge.exclamationmark", isError: true)
        }
    }

    // MARK: Toast

    func showToast(_ message: String, symbol: String, isError: Bool = false) {
        withAnimation(Theme.spring) {
            toast = Toast(message: message, symbol: symbol, isError: isError)
        }
    }
}
