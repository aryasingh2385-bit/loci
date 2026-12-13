import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var simulation: SimulationEngine
    @EnvironmentObject private var pairing: PairingStore
    @EnvironmentObject private var deviceWide: DeviceSimulationController
    @StateObject private var search = SearchCompleter()
    @FocusState private var searchFocused: Bool

    var body: some View {
        ZStack {
            MapCanvas()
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
                        MapControls()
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
        .animation(Theme.spring, value: searchFocused)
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
            // loki:// — LocalDevVPN switching back after it connected.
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
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var simulation: SimulationEngine
    @EnvironmentObject private var device: DeviceLocationMonitor

    var body: some View {
        VStack(spacing: 10) {
            Button {
                model.mapStyle = model.mapStyle.next
            } label: {
                Image(systemName: model.mapStyle.symbol)
                    .contentTransition(.symbolEffect(.replace))
            }
            .accessibilityLabel("Map style: \(model.mapStyle.title)")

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
