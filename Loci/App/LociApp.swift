import SwiftUI

@main
struct LociApp: App {
    @StateObject private var model = AppModel()
    @StateObject private var simulation = SimulationEngine()
    @StateObject private var favorites = FavoritesStore()
    @StateObject private var device = DeviceLocationMonitor()
    @StateObject private var pairing: PairingStore
    @StateObject private var deviceWide: DeviceSimulationController
    @StateObject private var liveActivity = LiveActivityController()
    @Environment(\.scenePhase) private var scenePhase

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
                .onAppear {
                    // Asks for location the first time, so the map can open on where you are.
                    device.requestAccess()
                    simulation.onAutoStop = { [deviceWide] in Task { await deviceWide.stop() } }
                    deviceWide.setBatterySaver(simulation.batterySaver)
                    ExpiryReminder.schedule()
                }
                // Device-wide mode follows the in-app simulation.
                .onReceive(simulation.updates) { fix in
                    deviceWide.follow(fix.coordinate.geo)
                    syncLiveActivity()
                }
                .onChange(of: simulation.isActive) { _, active in
                    if !active { Task { await deviceWide.stop() } }
                    syncLiveActivity()
                }
                // Dynamic Island / Lock Screen status.
                .onChange(of: simulation.isPaused) { _, _ in syncLiveActivity() }
                .onChange(of: simulation.isFinished) { _, _ in syncLiveActivity() }
                .onChange(of: deviceWide.status) { _, _ in syncLiveActivity() }
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active { deviceWide.reconnectNow() }
                    syncLiveActivity()
                }
                .onChange(of: deviceWide.isEnabled) { _, enabled in
                    if enabled {
                        if let fix = simulation.location { deviceWide.follow(fix.coordinate.geo) }
                    } else {
                        Task { await deviceWide.stop() }
                    }
                    syncLiveActivity()
                }
                .onChange(of: deviceWide.isRunning) { _, running in
                    device.setBackgroundUpdates(running)
                    device.setLowPower(running && simulation.batterySaver)
                }
                .onChange(of: simulation.batterySaver) { _, saver in
                    device.setLowPower(deviceWide.isRunning && saver)
                    deviceWide.setBatterySaver(saver)
                }
        }
    }

    private func syncLiveActivity() {
        liveActivity.sync(simulation: simulation, deviceWide: deviceWide, appIsActive: scenePhase == .active)
    }
}
