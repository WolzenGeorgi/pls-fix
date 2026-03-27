import Foundation
import ScreenCaptureKit
import PlsFixCore

@MainActor
final class ExportService {
    private static let timestampFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyyMMdd-HHmmss"
        return f
    }()

    func export(
        annotations: [AnnotationItem],
        captureImage: CGImage,
        window: SCWindow,
        projectConnection: ProjectConnection
    ) async throws {
        guard let plsfixDir: URL = projectConnection.plsfixDirectory,
              let screenshotsDir: URL = projectConnection.screenshotsDirectory else {
            throw ExportError.missingProjectConnection
        }

        try projectConnection.ensureDirectories()

        let timestamp: String = Self.timestampFormatter.string(from: Date())

        let screenshotFilename: String = "screenshot-\(timestamp).png"
        let annotatedFilename: String = "annotated-\(timestamp).png"

        let screenshotURL: URL = screenshotsDir.appendingPathComponent(screenshotFilename)
        let annotatedURL: URL = screenshotsDir.appendingPathComponent(annotatedFilename)

        try ScreenshotExporter.saveClean(image: captureImage, to: screenshotURL)
        try ScreenshotExporter.saveAnnotated(image: captureImage, annotations: annotations, to: annotatedURL)

        let sourceApp: String = window.owningApplication?.applicationName ?? "Unknown"
        let sourceTitle: String = window.title ?? "Untitled"
        let windowSize = CGSize(width: window.frame.size.width, height: window.frame.size.height)

        let jsonData: Data = try JSONExporter.export(
            annotations: annotations,
            sourceApp: sourceApp,
            sourceTitle: sourceTitle,
            windowSize: windowSize,
            screenshotFilename: screenshotFilename,
            annotatedFilename: annotatedFilename
        )
        try jsonData.write(to: plsfixDir.appendingPathComponent("tasks.json"))

        let markdown: String = MarkdownExporter.export(
            annotations: annotations,
            sourceApp: sourceApp,
            sourceTitle: sourceTitle,
            screenshotFilename: screenshotFilename,
            annotatedFilename: annotatedFilename
        )
        try markdown.write(
            to: plsfixDir.appendingPathComponent("tasks.md"),
            atomically: true,
            encoding: .utf8
        )
    }
}
