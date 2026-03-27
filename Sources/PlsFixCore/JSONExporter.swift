import CoreGraphics
import Foundation

public enum JSONExporter {
    public static func export(
        annotations: [AnnotationItem],
        sourceApp: String,
        sourceTitle: String,
        windowSize: CGSize,
        screenshotFilename: String,
        annotatedFilename: String
    ) throws -> Data {
        let exportData = AnnotationExport(
            version: 1,
            exportedAt: Date(),
            sourceWindow: AnnotationExport.SourceWindow(
                app: sourceApp,
                title: sourceTitle,
                size: AnnotationExport.WindowSize(
                    width: Int(windowSize.width),
                    height: Int(windowSize.height)
                )
            ),
            screenshot: "screenshots/\(screenshotFilename)",
            screenshotAnnotated: "screenshots/\(annotatedFilename)",
            annotations: annotations.sorted { $0.number < $1.number }
        )

        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

        return try encoder.encode(exportData)
    }
}
