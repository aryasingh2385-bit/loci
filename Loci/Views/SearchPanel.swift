import MapKit
import SwiftUI

struct SearchPanel: View {
    @ObservedObject var search: SearchCompleter
    var focused: FocusState<Bool>.Binding
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var favorites: FavoritesStore
    @EnvironmentObject private var simulation: SimulationEngine

    init(search: SearchCompleter, focused: FocusState<Bool>.Binding) {
        self.search = search
        self.focused = focused
    }

    var body: some View {
        VStack(spacing: 10) {
            searchField
            if focused.wrappedValue {
                results
                    .transition(.move(edge: .top).combined(with: .opacity))
            } else if simulation.isActive {
                SimulationBanner()
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(Theme.spring, value: simulation.isActive)
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            TextField("Search", text: $search.query)
                .focused(focused)
                .submitLabel(.search)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .onSubmit {
                    let text = search.query
                    Task { @MainActor in
                        await model.submitSearch(text)
                        finish()
                    }
                }
            if search.isLoading || model.isSearchingRemotely {
                ProgressView().controlSize(.small)
            }
            if !search.query.isEmpty {
                Button {
                    search.clear()
                } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search")
            }
            if focused.wrappedValue {
                Button("Cancel") { finish() }
                    .font(.subheadline.weight(.medium))
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            }
        }
        .padding(.horizontal, 16)
        .frame(height: 52)
        .glassCard(cornerRadius: 18)
    }

    @ViewBuilder
    private var results: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                if let coordinate = search.parsedCoordinate {
                    row(title: "Go to coordinates", subtitle: coordinate.decimalString, symbol: "scope") {
                        model.select(coordinate)
                        finish()
                    }
                } else if search.query.trimmingCharacters(in: .whitespaces).isEmpty {
                    if !model.recents.isEmpty {
                        HStack {
                            SheetSectionHeader(title: "Recent")
                            Button("Clear") { model.clearRecents() }
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                        }
                        .padding(.horizontal, 16).padding(.top, 14).padding(.bottom, 4)
                        ForEach(model.recents) { recent in
                            row(title: recent.name, subtitle: recent.address ?? recent.coordinate.decimalString, symbol: "clock.arrow.circlepath") {
                                model.select(recent.coordinate, title: recent.name, address: recent.address ?? "")
                                finish()
                            }
                        }
                    }
                    if favorites.items.isEmpty {
                        if model.recents.isEmpty { hint }
                    } else {
                        SheetSectionHeader(title: "Saved")
                            .padding(.horizontal, 16).padding(.top, 14).padding(.bottom, 4)
                        ForEach(favorites.items.prefix(8)) { favorite in
                            row(title: favorite.name, subtitle: favorite.address ?? favorite.coordinate.decimalString, symbol: "star.fill", tint: Theme.warning) {
                                model.select(favorite.coordinate, title: favorite.name, address: favorite.address ?? "")
                                finish()
                            }
                        }
                    }
                } else if search.completions.isEmpty && !search.isLoading {
                    row(title: "Search for “\(search.query)”", subtitle: "Press Search to look it up", symbol: "magnifyingglass") {
                        let text = search.query
                        Task { @MainActor in await model.submitSearch(text); finish() }
                    }
                } else {
                    ForEach(search.completions, id: \.self) { completion in
                        row(title: completion.title,
                            subtitle: completion.subtitle,
                            symbol: completion.subtitle.isEmpty ? "magnifyingglass" : "mappin.circle.fill") {
                            Task { @MainActor in
                                await model.choose(completion)
                                finish()
                            }
                        }
                    }
                }
            }
            .padding(.vertical, 6)
        }
        .scrollDismissesKeyboard(.interactively)
        .frame(maxHeight: 420)
        .fixedSize(horizontal: false, vertical: true)
        .glassCard(cornerRadius: 18)
    }

    private var hint: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Search any country, city, street or address", systemImage: "globe")
            Label("Paste coordinates like 48.8584, 2.2945", systemImage: "scope")
            Label("Or tap anywhere on the map to drop a pin", systemImage: "hand.tap")
        }
        .font(.subheadline)
        .foregroundStyle(.secondary)
        .padding(16)
    }

    private func row(title: String, subtitle: String, symbol: String, tint: Color = Theme.accent, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: symbol)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(tint)
                    .frame(width: 32, height: 32)
                    .background(tint.opacity(0.14), in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.body.weight(.medium)).lineLimit(1)
                    if !subtitle.isEmpty {
                        Text(subtitle).font(.footnote).foregroundStyle(.secondary).lineLimit(1)
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: "arrow.up.left").font(.footnote).foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func finish() {
        focused.wrappedValue = false
        search.clear()
    }
}

/// Compact status strip under the search bar while a simulation is running.
struct SimulationBanner: View {
    @EnvironmentObject private var simulation: SimulationEngine
    @EnvironmentObject private var deviceWide: DeviceSimulationController

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            HStack(spacing: 10) {
                StatusPill(text: bannerTitle,
                           symbol: simulation.mode == .route ? "point.topleft.down.to.point.bottomright.curvepath.fill" : "location.fill",
                           color: bannerColor,
                           pulsing: !simulation.isPaused && !simulation.isFinished)
                Spacer(minLength: 0)
                if let start = simulation.sessionStart {
                    Text(context.date.timeIntervalSince(start).clockString)
                        .font(.system(.caption, design: .monospaced).weight(.semibold))
                        .monospacedDigit()
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .glassCard(cornerRadius: 16)
        }
    }

    private var bannerTitle: String {
        if simulation.isPaused { return "PAUSED" }
        switch deviceWide.status {
        case .connecting, .retrying, .needsMobileDataOff: return "CONNECTING"
        case .active, .off: return "ACTIVE"
        }
    }

    private var bannerColor: Color {
        if case .retrying = deviceWide.status { return Theme.danger }
        if deviceWide.status == .needsMobileDataOff { return Theme.warning }
        return simulation.isPaused ? Theme.warning : Theme.accent
    }
}
