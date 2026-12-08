import Foundation

/// Letters shared to Tegami from other apps (Photos, Mail, LINE, Files). The share extension copies the files into the
/// App Group; the app picks up the oldest batch when it comes to the front and explains it. Nothing leaves the device here.
enum SharedInbox {
    static let maxFiles = 4

    static var folder: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: NextDeadline.appGroup)?
            .appendingPathComponent("Inbox", isDirectory: true)
    }

    /// Copies the files into a new batch folder, in order. Returns false if nothing could be saved.
    @discardableResult
    static func save(_ files: [URL]) -> Bool {
        guard let folder, !files.isEmpty else { return false }
        let name = String(format: "%.0f-", Date().timeIntervalSince1970 * 1000) + UUID().uuidString
        let batch = folder.appendingPathComponent(name, isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: batch, withIntermediateDirectories: true)
            for (i, file) in files.prefix(maxFiles).enumerated() {
                let ext = file.pathExtension.isEmpty ? "jpg" : file.pathExtension
                try FileManager.default.copyItem(at: file, to: batch.appendingPathComponent(String(format: "%02d.", i) + ext))
            }
            return true
        } catch {
            try? FileManager.default.removeItem(at: batch)
            return false
        }
    }

    /// The oldest waiting batch's files, in order, and the folder to delete once they are read.
    static func oldest() -> (files: [URL], batch: URL)? {
        guard let folder,
              let batches = try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil) else { return nil }
        for batch in batches.sorted(by: { $0.lastPathComponent < $1.lastPathComponent }) {
            let files = ((try? FileManager.default.contentsOfDirectory(at: batch, includingPropertiesForKeys: nil)) ?? [])
                .sorted { $0.lastPathComponent < $1.lastPathComponent }
            if files.isEmpty { try? FileManager.default.removeItem(at: batch); continue }
            return (files, batch)
        }
        return nil
    }
}
