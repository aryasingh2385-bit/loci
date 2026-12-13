import CoreTransferable
import Foundation
import UniformTypeIdentifiers

/// A GPX file generated on demand for `ShareLink` (AirDrop to a Mac, Save to Files…).
struct GPXExport: Transferable {
    let filename: String
    let contents: String

    init(name: String, contents: String) {
        let safe = name.components(separatedBy: CharacterSet(charactersIn: "/\\?%*|\"<>:"))
            .joined(separator: "-")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        self.filename = (safe.isEmpty ? "Location" : safe) + ".gpx"
        self.contents = contents
    }

    static func location(_ coordinate: GeoCoordinate, name: String) -> GPXExport {
        GPXExport(name: name, contents: GPXWriter.singleLocation(coordinate, name: name))
    }

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .gpx) { export in
            let dir = FileManager.default.temporaryDirectory.appendingPathComponent("GPXExports", isDirectory: true)
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            let url = dir.appendingPathComponent(export.filename)
            try export.contents.write(to: url, atomically: true, encoding: .utf8)
            return SentTransferredFile(url)
        }
    }
}
