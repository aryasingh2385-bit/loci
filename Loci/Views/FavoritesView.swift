import SwiftUI
import UIKit

struct FavoritesView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var favorites: FavoritesStore
    @EnvironmentObject private var simulation: SimulationEngine
    @Environment(\.dismiss) private var dismiss

    @State private var query = ""
    @State private var renaming: SavedLocation?
    @State private var newName = ""

    private var filtered: [SavedLocation] {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return favorites.items }
        return favorites.items.filter {
            $0.name.localizedCaseInsensitiveContains(q) || ($0.address ?? "").localizedCaseInsensitiveContains(q)
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if favorites.items.isEmpty {
                    ContentUnavailableView {
                        Label("No Saved Locations", systemImage: "star")
                    } description: {
                        Text("Tap the star on any pin to save it here, then switch between saved places with one tap.")
                    } actions: {
                        if let selection = model.selection {
                            Button("Save Current Pin") {
                                favorites.add(name: model.displayTitle, address: model.selectionAddress, coordinate: selection)
                            }
                            .buttonStyle(.borderedProminent)
                        }
                    }
                } else {
                    list
                }
            }
            .navigationTitle("Saved")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    if !favorites.items.isEmpty && query.isEmpty { EditButton() }
                }
            }
            .alert("Rename", isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) {
                TextField("Name", text: $newName)
                Button("Cancel", role: .cancel) { renaming = nil }
                Button("Save") {
                    if let renaming { favorites.rename(renaming, to: newName) }
                    renaming = nil
                }
            }
        }
    }

    private var list: some View {
        List {
            if let selection = model.selection, favorites.favorite(near: selection) == nil, query.isEmpty {
                Section {
                    Button {
                        favorites.add(name: model.displayTitle, address: model.selectionAddress, coordinate: selection)
                    } label: {
                        Label("Save “\(model.displayTitle)”", systemImage: "plus.circle.fill")
                    }
                }
            }

            Section {
                ForEach(filtered) { favorite in
                    row(favorite)
                }
                .onDelete { offsets in
                    let ids = offsets.map { filtered[$0].id }
                    for location in favorites.items where ids.contains(location.id) { favorites.remove(location) }
                }
                .onMove(perform: query.isEmpty ? moveFavorites : nil)
            } footer: {
                Text("Tap a place to show it. Tap ▶︎ to simulate there — if a simulation is running it switches instantly.")
            }
        }
        .scrollContentBackground(.hidden)
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search saved")
    }

    private func row(_ favorite: SavedLocation) -> some View {
        let isCurrent = simulation.mode == .fixed &&
            (simulation.fixedTarget.map { $0.distance(to: favorite.coordinate) < 1 } ?? false)
        return HStack(spacing: 12) {
            Button {
                model.select(favorite.coordinate, title: favorite.name, address: favorite.address ?? "", meters: 1200)
                dismiss()
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "star.fill")
                        .foregroundStyle(Theme.warning)
                        .frame(width: 34, height: 34)
                        .background(Theme.warning.opacity(0.14), in: Circle())
                    VStack(alignment: .leading, spacing: 2) {
                        Text(favorite.name).font(.body.weight(.semibold)).lineLimit(1)
                        Text(favorite.address ?? favorite.coordinate.decimalString)
                            .font(.footnote).foregroundStyle(.secondary).lineLimit(1)
                        if favorite.address != nil {
                            Text(favorite.coordinate.decimalString)
                                .font(.system(.caption2, design: .monospaced)).foregroundStyle(.tertiary)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button {
                model.select(favorite.coordinate, title: favorite.name, address: favorite.address ?? "", meters: 1200)
                simulation.startFixed(at: favorite.coordinate)
                model.addRecent(name: favorite.name, address: favorite.address, coordinate: favorite.coordinate)
                model.showToast("Simulating \(favorite.name)", symbol: "location.fill")
                dismiss()
            } label: {
                Image(systemName: isCurrent ? "location.fill" : "play.circle.fill")
                    .font(.title2)
                    .foregroundStyle(isCurrent ? AnyShapeStyle(Theme.accent) : AnyShapeStyle(Theme.accentGradient))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isCurrent ? "Currently simulating" : "Simulate \(favorite.name)")
        }
        .padding(.vertical, 4)
        .swipeActions(edge: .trailing) {
            Button(role: .destructive) { favorites.remove(favorite) } label: { Label("Delete", systemImage: "trash") }
            Button { beginRename(favorite) } label: { Label("Rename", systemImage: "pencil") }.tint(.gray)
        }
        .contextMenu {
            Button { beginRename(favorite) } label: { Label("Rename", systemImage: "pencil") }
            Button {
                UIPasteboard.general.string = favorite.coordinate.decimalString
            } label: { Label("Copy Coordinates", systemImage: "doc.on.doc") }
            ShareLink(item: GPXExport.location(favorite.coordinate, name: favorite.name),
                      preview: SharePreview("\(favorite.name).gpx")) {
                Label("Export GPX for Xcode", systemImage: "square.and.arrow.up")
            }
            Divider()
            Button(role: .destructive) { favorites.remove(favorite) } label: { Label("Delete", systemImage: "trash") }
        }
    }

    private func moveFavorites(from source: IndexSet, to destination: Int) {
        favorites.move(fromOffsets: source, toOffset: destination)
    }

    private func beginRename(_ favorite: SavedLocation) {
        newName = favorite.name
        renaming = favorite
    }
}
