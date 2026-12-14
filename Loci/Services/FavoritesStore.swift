import Foundation

/// Persists saved locations as JSON in Application Support.
@MainActor
final class FavoritesStore: ObservableObject {
    @Published private(set) var items: [SavedLocation] = []

    private let fileURL: URL

    init(fileURL: URL? = nil) {
        if let fileURL {
            self.fileURL = fileURL
        } else {
            let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            self.fileURL = dir.appendingPathComponent("favorites.json")
        }
        load()
    }

    /// Returns the saved location within `tolerance` metres of `coordinate`, if any.
    func favorite(near coordinate: GeoCoordinate, tolerance: Double = 15) -> SavedLocation? {
        items.first { $0.coordinate.distance(to: coordinate) <= tolerance }
    }

    @discardableResult
    func add(name: String, address: String?, coordinate: GeoCoordinate) -> SavedLocation {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let location = SavedLocation(name: trimmed.isEmpty ? "Saved Location" : trimmed,
                                     address: address, coordinate: coordinate)
        items.insert(location, at: 0)
        save()
        return location
    }

    func remove(_ location: SavedLocation) {
        items.removeAll { $0.id == location.id }
        save()
    }

    func remove(atOffsets offsets: IndexSet) {
        for index in offsets.sorted(by: >) { items.remove(at: index) }
        save()
    }

    func move(fromOffsets source: IndexSet, toOffset destination: Int) {
        let moving = source.sorted().map { items[$0] }
        var remaining = items
        for index in source.sorted(by: >) { remaining.remove(at: index) }
        let before = source.filter { $0 < destination }.count
        remaining.insert(contentsOf: moving, at: destination - before)
        items = remaining
        save()
    }

    func rename(_ location: SavedLocation, to name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let i = items.firstIndex(where: { $0.id == location.id }) else { return }
        items[i].name = trimmed
        save()
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        items = (try? JSONDecoder().decode([SavedLocation].self, from: data)) ?? []
    }

    private func save() {
        do {
            let data = try JSONEncoder().encode(items)
            try data.write(to: fileURL, options: [.atomic])
        } catch {
            assertionFailure("Failed to save favorites: \(error)")
        }
    }
}
