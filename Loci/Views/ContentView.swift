import MapKit
import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var simulation: SimulationEngine
    @EnvironmentObject private var pairing: PairingStore
    @EnvironmentObject private var deviceWide: DeviceSimulationController
    @EnvironmentObject private var device: DeviceLocationMonitor
    @StateObject private var search = SearchCompleter()
    @FocusState private var searchFocused: Bool
    @Namespace private var mapScope

    var body: some View {
        ZStack {
            MapCanvas(mapScope: mapScope)
                .ignoresSafeArea()

            // Dim the map while searching so results stay readable.
            if searchFocused {
                Color.black.opacity(0.45)
                    .ignoresSafeArea()
                    .transition(.opacity)
                    .onTapGesture { searchFocused = false }
            }

            VStack(spacing: 12) {
                SearchPanel(search: search, focused: $searchFocused)
                    .padding(.horizontal, 16)
                    .padding(.top, 8)

                Spacer(minLength: 0)

                if !searchFocused {
                    HStack {
                        Spacer()
                        MapControls(mapScope: mapScope)
                    }
                    .padding(.horizontal, 16)
                    .transition(.move(edge: .trailing).combined(with: .opacity))

                    LocationCard()
                        .padding(.horizontal, 12)
                        .padding(.bottom, 6)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .frame(maxWidth: 640) // keeps the layout tidy on Plus/Max and in landscape

            if model.showJoystick, simulation.mode == .fixed, !searchFocused {
                VStack {
                    Spacer()
                    HStack {
                        JoystickView()
                        Spacer()
                    }
                    .padding(.leading, 20)
                    .padding(.bottom, 300)
                }
                .transition(.opacity)
            }

            ConnectionBanner()

            if let toast = model.toast {
                VStack {
                    ToastView(toast: toast)
                        .padding(.top, 72)
                        .transition(.move(edge: .top).combined(with: .opacity))
                    Spacer()
                }
                .allowsHitTesting(false)
                .task(id: toast.id) {
                    try? await Task.sleep(nanoseconds: 2_400_000_000)
                    if model.toast?.id == toast.id {
                        withAnimation(Theme.spring) { model.toast = nil }
                    }
                }
            }
        }
        .mapScope(mapScope)
        .animation(Theme.spring, value: searchFocused)
        .onChange(of: device.location) { _, location in
            if let location { model.centerOnUserOnce(location.coordinate.geo) }
        }
        .onChange(of: model.visibleRegion?.center.latitude) { _, _ in
            search.bias(to: model.visibleRegion)
        }
        .sheet(item: $model.activeSheet) { sheet in
            Group {
                switch sheet {
                case .manualEntry: ManualEntryView()
                case .favorites: FavoritesView()
                case .route: RouteView()
                case .tools: DeveloperToolsView()
                case .deviceSetup: DeviceSetupView()
                }
            }
            .presentationDetents(detents(for: sheet))
            .presentationDragIndicator(.visible)
            .presentationCornerRadius(30)
            .presentationBackground(.regularMaterial)
        }
        .onOpenURL { url in
            // loci:// brings Loci to the front, for example from a Shortcut.
            if url.scheme?.lowercased() == LoopbackTunnel.returnScheme {
                deviceWide.reconnectNow()
                return
            }
            guard url.isFileURL else { return }
            if url.pathExtension.lowercased() == "gpx" {
                model.importGPX(from: url)
            } else {
                do {
                    try pairing.importFile(at: url)
                    model.showToast("Pairing file imported", symbol: "checkmark.seal.fill")
                    model.activeSheet = .deviceSetup
                } catch {
                    model.showToast(error.localizedDescription, symbol: "xmark.seal", isError: true)
                }
            }
        }
    }

    private func detents(for sheet: AppModel.Sheet) -> Set<PresentationDetent> {
        sheet == .manualEntry ? [.medium, .large] : [.large]
    }
}

/// Floating buttons on the right edge of the map.
struct MapControls: View {
    var mapScope: Namespace.ID
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var simulation: SimulationEngine
    @EnvironmentObject private var device: DeviceLocationMonitor

    var body: some View {
        VStack(spacing: 10) {
            // 2D / 3D, moved down here from the top corner so it's easy to reach.
            MapPitchToggle(scope: mapScope)
                .mapControlVisibility(.visible)
                .frame(width: 46, height: 46)
                .background(.ultraThinMaterial, in: Circle())
                .clipShape(Circle())

            Button {
                model.mapStyle = model.mapStyle.next
            } label: {
                Image(systemName: model.mapStyle.symbol)
                    .contentTransition(.symbolEffect(.replace))
            }
            .accessibilityLabel("Map style: \(model.mapStyle.title)")

            if simulation.mode == .fixed {
                Button {
                    withAnimation(Theme.spring) { model.showJoystick.toggle() }
                } label: {
                    Image(systemName: model.showJoystick ? "gamecontroller.fill" : "gamecontroller")
                }
                .accessibilityLabel(model.showJoystick ? "Hide joystick" : "Show joystick")
                .transition(.scale.combined(with: .opacity))
            }

            if let location = simulation.location {
                Button {
                    model.fly(to: location.coordinate.geo, meters: 1200)
                } label: {
                    Image(systemName: "location.viewfinder")
                }
                .accessibilityLabel("Show simulated location")
                .transition(.scale.combined(with: .opacity))
            }

            Button {
                if let location = device.location {
                    model.fly(to: location.coordinate.geo, meters: 1200)
                } else {
                    device.requestAccess()
                    if device.authorization == .denied {
                        model.showToast("Location access is off in Settings", symbol: "location.slash", isError: true)
                    }
                }
            } label: {
                Image(systemName: device.location == nil ? "location" : "location.fill")
            }
            .accessibilityLabel("Show device location")
        }
        .buttonStyle(CircleIconButtonStyle())
        .animation(Theme.spring, value: simulation.isActive)
    }
}

/// Says what's keeping Loci from connecting: Clash Mi is off, or mobile data is the
/// only network and has to go off for a moment.
private struct ConnectionBanner: View {
    @EnvironmentObject private var deviceWide: DeviceSimulationController

    private enum Step { case connectVPN, noNetwork, image, turnOff, turnBackOn, clearPending }

    private var step: Step? {
        // Without the tunnel, turning Mobile Data off can't help, so this comes first.
        switch deviceWide.tunnelProblem {
        case .connecting: return nil
        case .notConnected: return .connectVPN
        case .noNetwork: return .noNetwork
        case nil: break
        }
        if deviceWide.imageProblem != nil { return .image }
        if deviceWide.status == .needsMobileDataOff { return .turnOff }
        if deviceWide.showMobileDataBackOnHint { return .turnBackOn }
        if deviceWide.clearPending && !deviceWide.isRunning { return .clearPending }
        return nil
    }

    var body: some View {
        VStack {
            if let step {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: symbol(for: step))
                        .font(.title3)
                        .foregroundStyle(step == .turnBackOn ? Theme.accent : Theme.warning)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(title(for: step)).font(.subheadline.weight(.semibold))
                        Text(message(for: step)).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                }
                .padding(14)
                .glassCard(cornerRadius: 18)
                .contentShape(Rectangle())
                .onTapGesture { if step == .image { deviceWide.retryImage() } else { deviceWide.openVPNApp() } }
                .allowsHitTesting(step == .connectVPN || step == .image)
                .accessibilityAddTraits(step == .connectVPN || step == .image ? .isButton : [])
                .padding(.horizontal, 16)
                .padding(.top, 130)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
            Spacer()
        }
        .animation(Theme.spring, value: step)
    }

    private func symbol(for step: Step) -> String {
        switch step {
        case .connectVPN: return "network.slash"
        case .noNetwork: return "wifi.slash"
        case .image: return "externaldrive.badge.exclamationmark"
        case .turnBackOn: return "checkmark.circle.fill"
        case .turnOff, .clearPending: return "antenna.radiowaves.left.and.right.slash"
        }
    }

    private func title(for step: Step) -> String {
        switch step {
        case .connectVPN: return "Clash Mi isn't connected"
        case .noNetwork: return "No network, so Clash Mi is off"
        case .image: return "Tap to try again"
        case .turnOff: return "Turn off Mobile Data for a moment"
        case .turnBackOn: return "Connected. Turn Mobile Data back on"
        case .clearPending: return "Real location not restored yet"
        }
    }

    private func message(for step: Step) -> String {
        switch step {
        case .connectVPN:
            return "Tap here to connect it. If it opens but stays off, select the loopback profile and turn it on there."
        case .noNetwork:
            return "iOS can't start a VPN without a network. Join any Wi-Fi, or turn Mobile Data on, connect Clash Mi, and turn Mobile Data off once it's connected."
        case .image:
            return deviceWide.imageProblem ?? ""
        case .turnOff:
            return "iOS only lets Loci connect without mobile data. Swipe down to Control Center and turn Mobile Data off. Loci connects within a few seconds."
        case .turnBackOn:
            return "The connection stays up when mobile data comes back, so you can turn it on again now."
        case .clearPending:
            return "Loci couldn't reach the iPhone to stop. Turn Clash Mi on and come back. Without Wi-Fi, also turn Mobile Data off for a moment."
        }
    }
}
