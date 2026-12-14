import MapKit
import SwiftUI
import UniformTypeIdentifiers

/// Load a route (GPX file, bundled sample or saved places), tune speed and start movement.
struct RouteView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var simulation: SimulationEngine
    @EnvironmentObject private var favorites: FavoritesStore
    @Environment(\.dismiss) private var dismiss

    @State private var importing = false
    @State private var speed: SpeedPreset = .walk
    @State private var useTimestamps = true
    @State private var buildingFromSaved = false

    private var samples: [URL] {
        (Bundle.main.urls(forResourcesWithExtension: "gpx", subdirectory: nil) ?? [])
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    sources
                    if let draft = model.routeDraft {
                        summary(draft)
                        options(draft)
                        actions(draft)
                    } else {
                        Panel {
                            Label("Load a GPX file or pick saved places to build a route. Loci moves the simulated location along it with realistic speed and heading.",
                                  systemImage: "info.circle")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(20)
            }
            .navigationTitle("Route Simulation")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
                ToolbarItem(placement: .topBarTrailing) {
                    if model.routeDraft != nil {
                        Button("Clear", role: .destructive) {
                            withAnimation { model.routeDraft = nil }
                        }
                    }
                }
            }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.gpx, .xml]) { result in
                switch result {
                case .success(let url): model.importGPX(from: url)
                case .failure(let error): model.showToast(error.localizedDescription, symbol: "xmark.octagon", isError: true)
                }
            }
            .sheet(isPresented: $buildingFromSaved) {
                SavedRouteBuilder { name, coordinates in
                    model.routeDraft = RouteDraft(name: name, points: coordinates.map { GPXPoint(coordinate: $0) })
                    if let region = MKCoordinateRegion(fitting: coordinates) { model.fly(to: region) }
                }
                .presentationDetents([.large])
            }
        }
    }

    // MARK: Sections

    private var sources: some View {
        VStack(spacing: 10) {
            SheetSectionHeader(title: "Source")
            HStack(spacing: 10) {
                sourceButton("Import GPX", symbol: "doc.badge.plus") { importing = true }
                sourceButton("From Saved", symbol: "star.square.on.square") { buildingFromSaved = true }
                    .disabled(favorites.items.count < 2)
                    .opacity(favorites.items.count < 2 ? 0.45 : 1)
                Menu {
                    ForEach(samples, id: \.self) { url in
                        Button(url.deletingPathExtension().lastPathComponent) {
                            if let data = try? Data(contentsOf: url) {
                                model.loadGPX(data: data, fallbackName: url.deletingPathExtension().lastPathComponent)
                            }
                        }
                    }
                } label: {
                    sourceLabel("Samples", symbol: "sparkles")
                }
                .disabled(samples.isEmpty)
            }
            if favorites.items.count < 2 {
                Text("Save at least two places to build a route from them.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private func summary(_ draft: RouteDraft) -> some View {
        Panel {
            HStack {
                Image(systemName: "point.topleft.down.to.point.bottomright.curvepath.fill")
                    .font(.title3)
                    .foregroundStyle(Theme.accentGradient)
                Text(draft.name).font(.headline).lineLimit(2)
            }
            HStack {
                stat("Points", "\(draft.points.count)")
                stat("Distance", draft.distance.formattedDistance)
                stat("Duration", estimatedDuration(draft).clockString)
            }
        }
    }

    private func options(_ draft: RouteDraft) -> some View {
        Panel {
            SheetSectionHeader(title: "Movement")
            if draft.hasTimestamps {
                Toggle(isOn: $useTimestamps) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Use GPX timing").font(.subheadline.weight(.medium))
                        Text("Replays the recorded pace from the file").font(.caption).foregroundStyle(.secondary)
                    }
                }
                .tint(Theme.accent)
            }
            if !(draft.hasTimestamps && useTimestamps) {
                HStack(spacing: 6) {
                    ForEach(SpeedPreset.allCases) { preset in
                        Button {
                            withAnimation(.snappy) { speed = preset }
                        } label: {
                            VStack(spacing: 4) {
                                Image(systemName: preset.symbol).font(.system(size: 16, weight: .semibold))
                                Text(preset.title).font(.caption2.weight(.semibold))
                            }
                            .frame(maxWidth: .infinity, minHeight: 56)
                            .foregroundStyle(speed == preset ? .white : .secondary)
                            .background(speed == preset ? AnyShapeStyle(Theme.accentGradient) : AnyShapeStyle(Color.white.opacity(0.06)),
                                        in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
                Text("\(speed.title): \(speed.metersPerSecond.formattedSpeed)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Toggle("Loop when finished", isOn: $simulation.loops)
                .font(.subheadline.weight(.medium))
                .tint(Theme.accent)
        }
    }

    private func actions(_ draft: RouteDraft) -> some View {
        VStack(spacing: 10) {
            Button {
                guard let timeline = draft.timeline(speed: speed.metersPerSecond, useTimestamps: useTimestamps) else {
                    model.showToast("A route needs at least two distinct points", symbol: "exclamationmark.triangle", isError: true)
                    return
                }
                simulation.startRoute(timeline, name: draft.name)
                if let region = MKCoordinateRegion(fitting: draft.coordinates) { model.fly(to: region) }
                model.showToast("Route started", symbol: "play.fill")
                dismiss()
            } label: {
                Label(simulation.mode == .route ? "Restart with This Route" : "Start Route", systemImage: "play.fill")
            }
            .buttonStyle(PrimaryButtonStyle())

            ShareLink(item: GPXExport(name: draft.name,
                                      contents: draft.gpx(speed: speed.metersPerSecond, useTimestamps: useTimestamps)),
                      preview: SharePreview("\(draft.name).gpx")) {
                Label("Export for Xcode", systemImage: "square.and.arrow.up")
            }
            .buttonStyle(SecondaryButtonStyle())

            Text("Exported files use timed <wpt> points, the format Xcode's Debug ▸ Simulate Location plays as movement.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
    }

    // MARK: Helpers

    private func estimatedDuration(_ draft: RouteDraft) -> TimeInterval {
        draft.timeline(speed: speed.metersPerSecond, useTimestamps: useTimestamps)?.duration ?? 0
    }

    private func stat(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title.uppercased()).font(.caption2.weight(.semibold)).tracking(0.6).foregroundStyle(.secondary)
            Text(value).font(.system(.subheadline, design: .rounded).weight(.semibold)).monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func sourceButton(_ title: String, symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { sourceLabel(title, symbol: symbol) }
            .buttonStyle(.plain)
    }

    private func sourceLabel(_ title: String, symbol: String) -> some View {
        VStack(spacing: 8) {
            Image(systemName: symbol).font(.system(size: 20, weight: .semibold)).foregroundStyle(Theme.accent)
            Text(title).font(.caption.weight(.semibold)).foregroundStyle(.primary)
        }
        .frame(maxWidth: .infinity, minHeight: 78)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

/// Pick saved places in order to form a route.
struct SavedRouteBuilder: View {
    var onBuild: (String, [GeoCoordinate]) -> Void
    @EnvironmentObject private var favorites: FavoritesStore
    @Environment(\.dismiss) private var dismiss
    @State private var order: [UUID] = []

    init(onBuild: @escaping (String, [GeoCoordinate]) -> Void) {
        self.onBuild = onBuild
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(favorites.items) { favorite in
                        Button {
                            if let i = order.firstIndex(of: favorite.id) { order.remove(at: i) } else { order.append(favorite.id) }
                        } label: {
                            HStack(spacing: 12) {
                                ZStack {
                                    Circle()
                                        .fill(order.contains(favorite.id) ? AnyShapeStyle(Theme.accentGradient) : AnyShapeStyle(Color.white.opacity(0.08)))
                                        .frame(width: 30, height: 30)
                                    if let index = order.firstIndex(of: favorite.id) {
                                        Text("\(index + 1)").font(.footnote.weight(.bold)).foregroundStyle(.white)
                                    }
                                }
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(favorite.name).font(.body.weight(.medium))
                                    Text(favorite.address ?? favorite.coordinate.decimalString)
                                        .font(.footnote).foregroundStyle(.secondary).lineLimit(1)
                                }
                                Spacer()
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                } footer: {
                    Text("Tap places in the order you want to travel through them.")
                }
            }
            .scrollContentBackground(.hidden)
            .navigationTitle("Build Route")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Use \(order.count) Stops") {
                        let chosen = order.compactMap { id in favorites.items.first { $0.id == id } }
                        let name = chosen.count == 2 ? "\(chosen[0].name) → \(chosen[1].name)" : "\(chosen.first?.name ?? "") → … (\(chosen.count) stops)"
                        onBuild(name, chosen.map(\.coordinate))
                        dismiss()
                    }
                    .disabled(order.count < 2)
                }
            }
        }
    }
}
