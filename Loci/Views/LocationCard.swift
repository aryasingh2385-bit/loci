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

    private var simulationButtons: some View {
        HStack(spacing: 10) {
            mainButtons
            AutoStopMenu()
        }
    }

    @ViewBuilder
    private var mainButtons: some View {
        if !simulation.isActive {
            Button {
                guard let selection = model.selection else { return }
                simulation.startFixed(at: selection)
                rememberRecent(selection)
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
                        rememberRecent(selection)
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

    private func rememberRecent(_ coordinate: GeoCoordinate) {
        let saved = favorites.favorite(near: coordinate)
        let address = model.selectionAddress?.isEmpty == false ? model.selectionAddress : saved?.address
        model.addRecent(name: saved?.name ?? model.displayTitle, address: address, coordinate: coordinate)
    }

    private func isSimulating(at coordinate: GeoCoordinate) -> Bool {
        guard simulation.mode == .fixed, let current = simulation.fixedTarget else { return false }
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

/// Timer button next to Start/Stop: stop on its own after a set time.
struct AutoStopMenu: View {
    @EnvironmentObject private var simulation: SimulationEngine

    private let options: [(String, TimeInterval?)] = [
        ("Off", nil), ("30 minutes", 1800), ("1 hour", 3600), ("2 hours", 7200), ("4 hours", 14400),
    ]

    var body: some View {
        Menu {
            Picker("Auto-stop", selection: $simulation.autoStopAfter) {
                ForEach(options, id: \.0) { option in
                    Text(option.0).tag(option.1)
                }
            }
        } label: {
            VStack(spacing: 2) {
                Image(systemName: simulation.autoStopAfter == nil ? "timer" : "timer.circle.fill")
                    .font(.system(size: 17, weight: .semibold))
                if let at = simulation.autoStopAt {
                    Text(at, style: .timer)
                        .font(.system(size: 10, weight: .medium).monospacedDigit())
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                } else if let after = simulation.autoStopAfter {
                    Text(short(after)).font(.system(size: 10, weight: .medium))
                }
            }
            .foregroundStyle(simulation.autoStopAfter == nil ? Color.secondary : Color.white)
            .frame(width: 52, height: 52)
            .background(Color.white.opacity(0.09), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .accessibilityLabel("Auto-stop")
    }

    private func short(_ t: TimeInterval) -> String {
        t < 3600 ? "\(Int(t / 60))m" : "\(Int(t / 3600))h"
    }
}

/// One quiet line under the place: whole-iPhone status, or a link to set it up.
/// There's no "Loci only" switch any more; whole iPhone is always used when set up.
struct ScopePicker: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var deviceWide: DeviceSimulationController

    var body: some View {
        Group {
            if !deviceWide.canEnable {
                row(color: .secondary, text: "Set up Whole iPhone", chevron: true)
            } else if deviceWide.isEnabled, deviceWide.status != .off {
                row(color: statusColor, text: statusText, chevron: false)
            }
        }
        .onAppear {
            if deviceWide.canEnable, !deviceWide.isEnabled { deviceWide.isEnabled = true }
        }
        .animation(.easeInOut(duration: 0.2), value: deviceWide.status)
    }

    private func row(color: Color, text: String, chevron: Bool) -> some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(text)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            if chevron { Image(systemName: "chevron.right").font(.caption2).foregroundStyle(.secondary) }
            Spacer(minLength: 0)
        }
        .padding(.leading, 4)
        .contentShape(Rectangle())
        .onTapGesture { model.activeSheet = .deviceSetup }
        .transition(.opacity)
    }

    private var statusText: String {
        if let progress = deviceWide.imageProgress { return progress }
        switch deviceWide.tunnelProblem {
        case .connecting: return "Connecting…"
        case .notConnected, .noNetwork: return "Clash Mi isn't connected"
        case nil: break
        }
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
}
