import Foundation

struct SavedLocation: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String
    var address: String?
    var coordinate: GeoCoordinate
    var createdAt: Date = Date()
}
