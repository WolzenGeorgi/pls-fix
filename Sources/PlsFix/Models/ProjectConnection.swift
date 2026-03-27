import Foundation
import SwiftUI

struct ScreenshotHistoryEntry: Identifiable, Sendable {
    let id: URL
    let url: URL
    let filename: String
    let date: Date
}

@Observable
final class ProjectConnection: @unchecked Sendable {
    var projectURL: URL?
    var plsfixDirectory: URL? {
        projectURL?.appendingPathComponent(".plsfix")
    }

    var screenshotsDirectory: URL? {
        plsfixDirectory?.appendingPathComponent("screenshots")
    }

    var isConnected: Bool {
        projectURL != nil
    }

    @MainActor
    func selectProject() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.message = "Projektordner fuer pls fix Export waehlen"

        if panel.runModal() == .OK {
            projectURL = panel.url
        }
    }

    func connectProject(url: URL) -> Bool {
        var isDirectory: ObjCBool = false
        let exists: Bool = FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory)
        guard exists, isDirectory.boolValue else { return false }
        projectURL = url
        return true
    }

    func ensureDirectories() throws {
        guard let plsfixDir = plsfixDirectory,
              let screenshotsDir = screenshotsDirectory else { return }
        let attrs: [FileAttributeKey: Any] = [.posixPermissions: 0o700]
        try FileManager.default.createDirectory(at: plsfixDir, withIntermediateDirectories: true, attributes: attrs)
        try FileManager.default.createDirectory(at: screenshotsDir, withIntermediateDirectories: true, attributes: attrs)
    }

    func loadScreenshotHistory() -> [ScreenshotHistoryEntry] {
        guard let screenshotsDir = screenshotsDirectory else { return [] }
        let fm = FileManager.default
        guard let files = try? fm.contentsOfDirectory(at: screenshotsDir, includingPropertiesForKeys: [.contentModificationDateKey]) else { return [] }

        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd-HHmmss"

        let entries: [ScreenshotHistoryEntry] = files.compactMap { url in
            let name = url.lastPathComponent
            guard name.hasPrefix("screenshot-"), name.hasSuffix(".png") else { return nil }
            let dateString = String(name.dropFirst("screenshot-".count).dropLast(".png".count))
            let date = formatter.date(from: dateString) ?? Date.distantPast
            return ScreenshotHistoryEntry(id: url, url: url, filename: name, date: date)
        }

        return Array(entries.sorted { $0.date > $1.date }.prefix(10))
    }
}
