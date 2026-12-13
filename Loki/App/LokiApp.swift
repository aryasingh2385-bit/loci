import SwiftUI

@main
struct LokiApp: App {
    @StateObject private var model = AppModel()
    @StateObject private var simulation = SimulationEngine()
    @StateObject private var favorites = FavoritesStore()
    @StateObject private var device = DeviceLocationMonitor()
    @StateObject private var pairing: PairingStore
    @StateObject private var deviceWide: DeviceSimulationController

    init() {
        let store = PairingStore()
        _pairing = StateObject(wrappedValue: store)
        _deviceWide = StateObject(wrappedValue: DeviceSimulationController(pairing: store))
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(model)
                .environmentObject(simulation)
                .environmentObject(favorites)
                .environmentObject(device)
                .environmentObject(pairing)
                .environmentObject(deviceWide)
                .preferredColorScheme(.dark)
                .tint(Theme.accent)
                .onAppear { device.startIfAuthorized() }
                // Device-wide mode follows the in-app simulation.
                .onReceive(simulation.updates) { fix in
                    deviceWide.follow(fix.coordinate.geo)
                }
                .onChange(of: simulation.isActive) { _, active in
                    if !active { Task { await deviceWide.stop() } }
                }
                .onChange(of: deviceWide.isEnabled) { _, enabled in
                    if enabled {
                        if let fix = simulation.location { deviceWide.follow(fix.coordinate.geo) }
                    } else {
                        Task { await deviceWide.stop() }
                    }
                }
                .onChange(of: deviceWide.isRunning) { _, running in
                    device.setBackgroundUpdates(running)
                }
        }
    }
}
