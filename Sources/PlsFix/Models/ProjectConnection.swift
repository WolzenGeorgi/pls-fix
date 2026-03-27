import Foundation
import SwiftUI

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

    func ensureDirectories() throws {
        guard let plsfixDir = plsfixDirectory,
              let screenshotsDir = screenshotsDirectory else { return }
        try FileManager.default.createDirectory(at: plsfixDir, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: screenshotsDir, withIntermediateDirectories: true)
    }
}
