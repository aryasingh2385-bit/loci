import Foundation

/// Apple's developer disk image, which contains the location service. iOS drops it at
/// every restart. The files come from the same place as in Loci Desktop, and Apple
/// signs them for this iPhone when they're loaded.
struct DeveloperImage {
    let image: Data
    let trustCache: Data
    let manifest: Data

    private static let source = URL(string: "https://raw.githubusercontent.com/doronz88/DeveloperDiskImage/main/PersonalizedImages/Xcode_iOS_DDI_Personalized")!
    private static let names = ["Image.dmg", "Image.dmg.trustcache", "BuildManifest.plist"]
    private static var folder: URL {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("DeveloperImage", isDirectory: true)
    }

    static var isDownloaded: Bool {
        names.allSatisfy { FileManager.default.fileExists(atPath: folder.appendingPathComponent($0).path) }
    }

    /// Reads the saved copy, downloading what's missing (about 20 MB in total).
    static func load() async throws -> DeveloperImage {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var files: [Data] = []
        for name in names {
            let saved = folder.appendingPathComponent(name)
            if let data = try? Data(contentsOf: saved) {
                files.append(data)
                continue
            }
            let (data, response) = try await URLSession.shared.data(from: source.appendingPathComponent(name))
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
            try data.write(to: saved, options: .atomic)
            files.append(data)
        }
        return DeveloperImage(image: files[0], trustCache: files[1], manifest: files[2])
    }

    /// Forgets the saved copy, so the next try gets the newest one.
    static func discard() {
        try? FileManager.default.removeItem(at: folder)
    }
}
