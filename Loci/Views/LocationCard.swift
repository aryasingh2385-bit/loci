import SwiftUI
import UIKit

/// The bottom card: selected place, Start/Stop, and a row of icon shortcuts.
struct LocationCard: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var simulation: SimulationEngine
    @EnvironmentObject private var favorites: FavoritesStore
    @EnvironmentObject private var deviceWide: DeviceSimulationController

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if simulation.mode == .route {
                RoutePlaybackControls()
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }

            if let selection = model.selection {
                selectedHeader(selection)
            } else {
                emptyState
            }

            ScopePicker()

            simulationButtons

            HStack(spacing: 8) {
                QuickActionButton(title: "Enter coordinates", symbol: "number") { model.activeSheet = .manualEntry }
                QuickActionButton(title: "Saved places", symbol: "star") { model.activeSheet = .favorites }
                QuickActionButton(title: "Route", symbol: "point.topleft.down.to.point.bottomright.curvepath") { model.activeSheet = .route }
                QuickActionButton(title: "Settings", symbol: "gearshape") { model.activeSheet = .tools }
            }
        }
        .padding(16)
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
                    }
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            }
            .contextMenu {
                Button {
                    UIPasteboard.general.string = selection.decimalString
                    model.showToast("Coordinates copied", symbol: "doc.on.doc.fill")
                } label: { Label("Copy coordinates", systemImage: "doc.on.doc") }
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

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text("Pick a place").font(.title3.weight(.semibold))
            Text("Tap the map or search.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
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
                Text("Start")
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
                        Text("Move here")
                    }
                    .buttonStyle(SecondaryButtonStyle())
                    .transition(.scale.combined(with: .opacity))
                }
                Button {
                    simulation.stop()
                    model.showToast("Simulation stopped", symbol: "stop.fill")
                } label: {
                    Text("Stop")
                }
                .buttonStyle(PrimaryButtonStyle(gradient: Theme.dangerGradient, foreground: .white))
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

/// Chooses where the simulation applies: only inside Loci, or the whole iPhone.
struct ScopePicker: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var deviceWide: DeviceSimulationController

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                option(title: "Loci only", symbol: "app", selected: !deviceWide.isEnabled) {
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

            if deviceWide.isEnabled, deviceWide.status != .off {
                HStack(spacing: 6) {
                    Circle().fill(statusColor).frame(width: 6, height: 6)
                    Text(statusText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    Spacer(minLength: 0)
                }
                .padding(.leading, 4)
                .contentShape(Rectangle())
                .onTapGesture { model.activeSheet = .deviceSetup }
                .transition(.opacity)
            }
        }
        .animation(Theme.spring, value: deviceWide.isEnabled)
        .animation(.easeInOut(duration: 0.2), value: deviceWide.status)
    }

    private var statusText: String {
        switch deviceWide.status {
        case .off: return ""
        case .connecting: return "Connecting…"
        case .active: return "Active"
        case .retrying: return "Reconnecting…"
        case .needsMobileDataOff: return "Turn Mobile Data off for a moment"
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
            HStack(spacing: 4) {
                if symbol == "lock.fill" { Image(systemName: symbol).font(.caption2) }
                Text(title)
            }
                .font(.footnote.weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: 32)
                .foregroundStyle(selected ? Color.black : Color.secondary)
                .background(selected ? AnyShapeStyle(Color.white) : AnyShapeStyle(Color.clear),
                            in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
