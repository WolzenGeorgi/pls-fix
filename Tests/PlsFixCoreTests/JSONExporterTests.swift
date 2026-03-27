import CoreGraphics
import Testing
@testable import PlsFixCore

/// Helper to decode exported JSON back for verification
private struct DecodedExport: Decodable {
    let version: Int
    let exportedAt: Date
    let sourceWindow: SourceWindow
    let screenshot: String
    let screenshotAnnotated: String
    let annotations: [DecodedAnnotation]

    struct SourceWindow: Decodable {
        let app: String
        let title: String
        let size: WindowSize
    }

    struct WindowSize: Decodable {
        let width: Int
        let height: Int
    }

    struct DecodedAnnotation: Decodable {
        let number: Int
        let comment: String
    }
}

private func decodeExport(_ data: Data) throws -> DecodedExport {
    let decoder = JSONDecoder()
    decoder.keyDecodingStrategy = .convertFromSnakeCase
    decoder.dateDecodingStrategy = .iso8601
    return try decoder.decode(DecodedExport.self, from: data)
}

@Suite("JSONExporter")
struct JSONExporterTests {
    private func makeSampleAnnotations() -> [AnnotationItem] {
        [
            AnnotationItem(number: 2, type: .rect, comment: "Second",
                           position: RelativePosition(x: 0.1, y: 0.2),
                           bounds: RelativeBounds(x: 0.1, y: 0.2, width: 0.3, height: 0.4)),
            AnnotationItem(number: 1, type: .pin, comment: "First",
                           position: RelativePosition(x: 0.5, y: 0.5)),
        ]
    }

    @Test func exportProducesValidJSON() throws {
        let annotations = makeSampleAnnotations()
        let data = try JSONExporter.export(
            annotations: annotations,
            sourceApp: "Safari",
            sourceTitle: "Test Page",
            windowSize: CGSize(width: 1920, height: 1080),
            screenshotFilename: "shot.png",
            annotatedFilename: "shot_annotated.png"
        )
        // If decoding succeeds, the JSON is valid
        let export = try decodeExport(data)
        #expect(export.version == 1)
    }

    @Test func jsonUsesSnakeCaseKeys() throws {
        let annotations = makeSampleAnnotations()
        let data = try JSONExporter.export(
            annotations: annotations,
            sourceApp: "Safari",
            sourceTitle: "Test Page",
            windowSize: CGSize(width: 1920, height: 1080),
            screenshotFilename: "shot.png",
            annotatedFilename: "shot_annotated.png"
        )
        let jsonString = String(data: data, encoding: .utf8)!
        #expect(jsonString.contains("source_window"))
        #expect(jsonString.contains("exported_at"))
        #expect(jsonString.contains("screenshot_annotated"))
        #expect(jsonString.contains("created_at"))
        #expect(!jsonString.contains("\"sourceWindow\""))
        #expect(!jsonString.contains("\"exportedAt\""))
    }

    @Test func datesAreISO8601() throws {
        let annotations = [
            AnnotationItem(number: 1, type: .pin, comment: "Test",
                           position: RelativePosition(x: 0.5, y: 0.5))
        ]
        let data = try JSONExporter.export(
            annotations: annotations,
            sourceApp: "App",
            sourceTitle: "Title",
            windowSize: CGSize(width: 800, height: 600),
            screenshotFilename: "s.png",
            annotatedFilename: "a.png"
        )
        let jsonString = String(data: data, encoding: .utf8)!
        // ISO8601 dates contain "T" between date and time, and end with "Z"
        #expect(jsonString.contains("T"))
        #expect(jsonString.contains("Z"))
    }

    @Test func annotationsSortedByNumber() throws {
        let annotations = makeSampleAnnotations() // number 2 first, then 1
        let data = try JSONExporter.export(
            annotations: annotations,
            sourceApp: "App",
            sourceTitle: "Title",
            windowSize: CGSize(width: 800, height: 600),
            screenshotFilename: "s.png",
            annotatedFilename: "a.png"
        )
        let jsonString = String(data: data, encoding: .utf8)!
        // "First" (number 1) should appear before "Second" (number 2)
        let firstRange = jsonString.range(of: "First")!
        let secondRange = jsonString.range(of: "Second")!
        #expect(firstRange.lowerBound < secondRange.lowerBound)
    }

    @Test func sourceWindowInfoIsCorrect() throws {
        let data = try JSONExporter.export(
            annotations: [],
            sourceApp: "Terminal",
            sourceTitle: "My Window",
            windowSize: CGSize(width: 1920, height: 1080),
            screenshotFilename: "s.png",
            annotatedFilename: "a.png"
        )
        let export = try decodeExport(data)
        #expect(export.sourceWindow.app == "Terminal")
        #expect(export.sourceWindow.title == "My Window")
        #expect(export.sourceWindow.size.width == 1920)
        #expect(export.sourceWindow.size.height == 1080)
    }

    @Test func screenshotPathsIncludePrefix() throws {
        let data = try JSONExporter.export(
            annotations: [],
            sourceApp: "App",
            sourceTitle: "Title",
            windowSize: CGSize(width: 800, height: 600),
            screenshotFilename: "capture.png",
            annotatedFilename: "capture_annotated.png"
        )
        let export = try decodeExport(data)
        #expect(export.screenshot == "screenshots/capture.png")
        #expect(export.screenshotAnnotated == "screenshots/capture_annotated.png")
    }
}
