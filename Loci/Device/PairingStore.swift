import Foundation

/// Keeps the pairing record, made on the phone or imported, inside Loci's sandbox (Application Support,
/// encrypted until the first unlock after a restart, excluded from backups). The file is a credential
/// for developer access to this iPhone, so it never leaves the app.
@MainActor
final class PairingStore: ObservableObject {
    @Published private(set) var hasFile = false
    @Published private(set) var importedAt: Date?

    let fileURL: URL
    /// Called when the file is replaced or removed.
    var onChange: (() -> Void)?

    init() {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Pairing", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        var resourceDir = dir
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? resourceDir.setResourceValues(values)
        fileURL = dir.appendingPathComponent("rppairing.plist")
        // Files imported before 1.0.6 were unreadable while the iPhone was locked,
        // so a dropped connection couldn't come back until the next unlock.
        try? FileManager.default.setAttributes([.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication],
                                               ofItemAtPath: fileURL.path)
        refresh()
    }

    enum ImportError: LocalizedError {
        case unreadable
        case lockdownFile
        case notAPropertyList
        case unrecognised

        var errorDescription: String? {
            switch self {
            case .unreadable: return "That file couldn't be opened."
            case .lockdownFile: return "This is a lockdown pairing file (the kind SideStore uses). Loci needs the one Loci Desktop saves, or idevice_pair with “RPPairing” chosen."
            case .notAPropertyList: return "That isn't a pairing file. Make one with Loci Desktop ▸ Setup ▸ Save pairing file."
            case .unrecognised: return "This property list doesn't look like an RPPairing file (it needs public_key, private_key and identifier)."
            }
        }
    }

    /// Imports from a file picked in Files, AirDrop or “Open in Loci”.
    func importFile(at url: URL) throws {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url) else { throw ImportError.unreadable }
        try importData(data)
    }

    /// Imports the plist text copied to the clipboard.
    func importText(_ text: String) throws {
        try importData(Data(text.utf8))
    }

    func importData(_ data: Data) throws {
        switch PairingFileKind.detect(data) {
        case .remotePairing: break
        case .lockdown: throw ImportError.lockdownFile
        case .notAPropertyList: throw ImportError.notAPropertyList
        case .unknown: throw ImportError.unrecognised
        }
        try data.write(to: fileURL, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        refresh()
        onChange?()
    }

    func remove() {
        try? FileManager.default.removeItem(at: fileURL)
        refresh()
        onChange?()
    }

    private func refresh() {
        let attributes = try? FileManager.default.attributesOfItem(atPath: fileURL.path)
        hasFile = attributes != nil
        importedAt = attributes?[.modificationDate] as? Date
    }
}
