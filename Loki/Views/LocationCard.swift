import SwiftUI
import UIKit

/// The bottom card: selected place, coordinates, simulation controls and quick actions.
struct LocationCard: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var simulation: SimulationEngine
    @EnvironmentObject private var favorites: FavoritesStore
    @EnvironmentObject private var deviceWide: DeviceSimulationController
    @State private var showDMS = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if simulation.mode == .route {
                RoutePlaybackControls()
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }

            if let selection = model.selection {
                selectedHeader(selection)
                coordinates(selection)
            } else {
                emptyState
            }

            ScopePicker()

            simulationButtons

            HStack(spacing: 4) {
                QuickActionButton(title: "Coordinates", symbol: "number") { model.activeSheet = .manualEntry }
                QuickActionButton(title: "Saved", symbol: "star", badge: favorites.items.count) { model.activeSheet = .favorites }
                QuickActionButton(title: "Route", symbol: "point.topleft.down.to.point.bottomright.curvepath") { model.activeSheet = .route }
                QuickActionButton(title: "Developer", symbol: "hammer") { model.activeSheet = .tools }
            }
        }
        .padding(18)
        .glassCard(cornerRadius: 28)
        .animation(Theme.spring, value: model.selection)
        .animation(Theme.spring, value: simulation.mode)
        .sensoryFeedback(.success, trigger: simulation.isActive) { _, new in new }
        .sensoryFeedback(.impact(weight: .medium), trigger: simulation.isActive) { _, new in !new }
    }

    // MARK: Sections

    private func selectedHeader(_ selection: GeoCoordinate) -> some View {
        let saved = favorites.favorite(near: selection)
        return HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(saved?.name ?? model.displayTitle)
                    .font(.title3.weight(.semibold))
                    .lineLimit(1)
                    .contentTransition(.opacity)
                Group {
                    if model.isResolvingAddress {
                        HStack(spacing: 6) {
                            ProgressView().controlSize(.mini)
                            Text("Finding address…")
                        }
                    } else if let address = model.selectionAddress ?? saved?.address, !address.isEmpty {
                        Text(address)
                    } else {
                        Text("No address at this spot")
                    }
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(2)
            }
            Spacer(minLength: 0)
            Button {
                toggleFavorite(selection, existing: saved)
            } label: {
                Image(systemName: saved == nil ? "star" : "star.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(saved == nil ? AnyShapeStyle(HierarchicalShapeStyle.primary) : AnyShapeStyle(Theme.warning))
                    .frame(width: 36, height: 36)
                    .background(Color.white.opacity(0.08), in: Circle())
                    .symbolEffect(.bounce, value: saved != nil)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(saved == nil ? "Save location" : "Remove from saved")

            Button {
                model.clearSelection()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.secondary)
                    .frame(width: 36, height: 36)
                    .background(Color.white.opacity(0.08), in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Clear pin")
        }
    }

    private func coordinates(_ selection: GeoCoordinate) -> some View {
        HStack(spacing: 12) {
            if showDMS {
                CoordinateField(label: "Position (DMS)", value: selection.dmsString)
            } else {
                CoordinateField(label: "Latitude", value: String(format: "%.6f", selection.latitude))
                CoordinateField(label: "Longitude", value: String(format: "%.6f", selection.longitude))
            }
            Button {
                UIPasteboard.general.string = selection.decimalString
                model.showToast("Coordinates copied", symbol: "doc.on.doc.fill")
            } label: {
                Image(systemName: "doc.on.doc")
                    .font(.system(size: 14, weight: .semibold))
                    .frame(width: 36, height: 36)
                    .background(Color.white.opacity(0.08), in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Copy coordinates")
        }
        .padding(12)
        .background(Color.black.opacity(0.25), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .contentShape(Rectangle())
        .onTapGesture { withAnimation(.easeInOut(duration: 0.2)) { showDMS.toggle() } }
    }

    private var emptyState: some View {
        HStack(spacing: 14) {
            Image(systemName: "hand.tap.fill")
                .font(.title2)
                .foregroundStyle(Theme.accentGradient)
                .frame(width: 48, height: 48)
                .background(Theme.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            VStack(alignment: .leading, spacing: 3) {
                Text("Choose a location").font(.headline)
                Text("Tap the map to drop a pin, search above, or enter coordinates.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    @ViewBuilder
    private var simulationButtons: some View {
        if !simulation.isActive {
            Button {
                guard let selection = model.selection else { return }
                simulation.startFixed(at: selection)
                model.showToast("Simulating \(favorites.favorite(near: selection)?.name ?? model.displayTitle)", symbol: "location.fill")
            } label: {
                Label("Start Simulation", systemImage: "play.fill")
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(model.selection == nil)
            .opacity(model.selection == nil ? 0.45 : 1)
        } else {
            HStack(spacing: 10) {
                if let selection = model.selection, !isSimulating(at: selection) {
                    Button {
                        simulation.startFixed(at: selection)
                        model.showToast("Simulated location updated", symbol: "arrow.triangle.swap")
                    } label: {
                        Label("Move Here", systemImage: "arrow.triangle.swap")
                    }
                    .buttonStyle(SecondaryButtonStyle())
                    .transition(.scale.combined(with: .opacity))
                }
                Button {
                    simulation.stop()
                    model.showToast("Simulation stopped", symbol: "stop.fill")
                } label: {
                    Label("Stop Simulation", systemImage: "stop.fill")
                }
                .buttonStyle(PrimaryButtonStyle(gradient: Theme.dangerGradient))
            }
        }
    }

    // MARK: Helpers

    private func isSimulating(at coordinate: GeoCoordinate) -> Bool {
        guard simulation.mode == .fixed, let current = simulation.location?.coordinate.geo else { return false }
        return current.distance(to: coordinate) < 1
    }

    private func toggleFavorite(_ coordinate: GeoCoordinate, existing: SavedLocation?) {
        if let existing {
            favorites.remove(existing)
            model.showToast("Removed from Saved", symbol: "star.slash")
        } else {
            let address = model.selectionAddress?.isEmpty == false ? model.selectionAddress : nil
            favorites.add(name: model.displayTitle, address: address, coordinate: coordinate)
            model.showToast("Saved \(model.displayTitle)", symbol: "star.fill")
        }
    }
}

/// Progress, pause/resume, restart, loop and speed controls for an active route.
struct RoutePlaybackControls: View {
    @EnvironmentObject private var simulation: SimulationEngine

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "point.topleft.down.to.point.bottomright.curvepath.fill")
                    .foregroundStyle(Theme.accent)
                Text(simulation.routeName ?? "Route")
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                Spacer()
                Text(simulation.isFinished ? "Arrived" : "\(simulation.routeElapsed.clockString) / \(simulation.routeDuration.clockString)")
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }

            ProgressView(value: simulation.progress)
                .tint(Theme.accent)
                .animation(.linear(duration: 0.1), value: simulation.progress)

            HStack(spacing: 8) {
                Button {
                    simulation.togglePause()
                } label: {
                    Image(systemName: simulation.isFinished ? "arrow.counterclockwise" : (simulation.isPaused ? "play.fill" : "pause.fill"))
                        .contentTransition(.symbolEffect(.replace))
                        .frame(width: 40, height: 34)
                        .background(Color.white.opacity(0.1), in: Capsule())
                }
                .accessibilityLabel(simulation.isFinished ? "Restart route" : (simulation.isPaused ? "Resume" : "Pause"))

                Button {
                    simulation.loops.toggle()
                } label: {
                    Image(systemName: "repeat")
                        .frame(width: 40, height: 34)
                        .background(simulation.loops ? Theme.accent.opacity(0.3) : Color.white.opacity(0.1), in: Capsule())
                }
                .accessibilityLabel(simulation.loops ? "Looping on" : "Looping off")

                Spacer()

                if let speed = simulation.location?.speed, speed > 0 {
                    Text(speed.formattedSpeed)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }

                Menu {
                    ForEach([0.5, 1, 2, 5, 10, 25], id: \.self) { rate in
                        Button {
                            simulation.playbackRate = rate
                        } label: {
                            if simulation.playbackRate == rate {
                                Label(rateLabel(rate), systemImage: "checkmark")
                            } else {
                                Text(rateLabel(rate))
                            }
                        }
                    }
                } label: {
                    Text(rateLabel(simulation.playbackRate))
                        .font(.caption.weight(.bold))
                        .frame(minWidth: 44, minHeight: 34)
                        .background(Color.white.opacity(0.1), in: Capsule())
                }
            }
            .buttonStyle(.plain)
            .font(.system(size: 14, weight: .semibold))
        }
        .padding(12)
        .background(Color.black.opacity(0.25), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func rateLabel(_ rate: Double) -> String {
        rate == 0.5 ? "½×" : "\(Int(rate))×"
    }
}

/// Chooses where the simulation applies: only inside Loki, or the whole iPhone.
struct ScopePicker: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var deviceWide: DeviceSimulationController

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                option(title: "Loki only", symbol: "app", selected: !deviceWide.isEnabled) {
                    deviceWide.isEnabled = false
                }
                option(title: "Whole iPhone", symbol: deviceWide.canEnable ? "iphone" : "lock.fill", selected: deviceWide.isEnabled) {
                    if deviceWide.canEnable {
                        deviceWide.requestNotificationPermission()
                        deviceWide.isEnabled = true
                    } else {
                        model.activeSheet = .deviceSetup
                    }
                }
            }
            .padding(4)
            .background(Color.black.opacity(0.25), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

            if deviceWide.isEnabled {
                HStack(spacing: 6) {
                    Circle().fill(statusColor).frame(width: 7, height: 7)
                    Text(statusText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                    Spacer(minLength: 0)
                    Button("Setup") { model.activeSheet = .deviceSetup }
                        .font(.caption.weight(.semibold))
                }
                .transition(.opacity)
            }
        }
        .animation(Theme.spring, value: deviceWide.isEnabled)
        .animation(.easeInOut(duration: 0.2), value: deviceWide.status)
    }

    private var statusText: String {
        switch deviceWide.status {
        case .off: return "Every app will follow Start Simulation."
        case .connecting: return "Connecting to the developer location service…"
        case .active: return "Active: every app sees the simulated location."
        case .retrying(let message): return message
        case .needsMobileDataOff: return "You're on mobile data only. Turn Mobile Data off for a moment so Loki can connect, then turn it back on."
        }
    }

    private var statusColor: Color {
        switch deviceWide.status {
        case .off: return .secondary
        case .connecting: return Theme.warning
        case .active: return Theme.accent
        case .retrying: return Theme.danger
        case .needsMobileDataOff: return Theme.warning
        }
    }

    private func option(title: String, symbol: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .font(.footnote.weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: 34)
                .foregroundStyle(selected ? Color.white : Color.secondary)
                .background(selected ? AnyShapeStyle(Theme.accentGradient) : AnyShapeStyle(Color.clear),
                            in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
