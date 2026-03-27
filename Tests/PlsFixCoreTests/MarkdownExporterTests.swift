import Testing
@testable import PlsFixCore

@Suite("MarkdownExporter")
struct MarkdownExporterTests {
    @Test func outputStartsWithHeader() {
        let output = MarkdownExporter.export(
            annotations: [],
            sourceApp: "App",
            sourceTitle: "My Window",
            screenshotFilename: "s.png",
            annotatedFilename: "a.png"
        )
        #expect(output.hasPrefix("# UI Annotations — My Window"))
    }

    @Test func containsTasksSection() {
        let output = MarkdownExporter.export(
            annotations: [],
            sourceApp: "App",
            sourceTitle: "Title",
            screenshotFilename: "s.png",
            annotatedFilename: "a.png"
        )
        #expect(output.contains("## Tasks"))
    }

    @Test func annotationsAreCheckboxItems() {
        let annotations = [
            AnnotationItem(number: 1, type: .pin, comment: "Fix this",
                           position: RelativePosition(x: 0.5, y: 0.5))
        ]
        let output = MarkdownExporter.export(
            annotations: annotations,
            sourceApp: "App",
            sourceTitle: "Title",
            screenshotFilename: "s.png",
            annotatedFilename: "a.png"
        )
        #expect(output.contains("- [ ] **#1**"))
    }

    @Test func pinFormat() {
        let annotations = [
            AnnotationItem(number: 1, type: .pin, comment: "Pin comment",
                           position: RelativePosition(x: 0.25, y: 0.75))
        ]
        let output = MarkdownExporter.export(
            annotations: annotations,
            sourceApp: "App",
            sourceTitle: "Title",
            screenshotFilename: "s.png",
            annotatedFilename: "a.png"
        )
        #expect(output.contains("(Pin @ 25%, 75%)"))
    }

    @Test func rectFormat() {
        let annotations = [
            AnnotationItem(number: 1, type: .rect, comment: "Rect comment",
                           position: RelativePosition(x: 0.1, y: 0.2),
                           bounds: RelativeBounds(x: 0.1, y: 0.2, width: 0.3, height: 0.4))
        ]
        let output = MarkdownExporter.export(
            annotations: annotations,
            sourceApp: "App",
            sourceTitle: "Title",
            screenshotFilename: "s.png",
            annotatedFilename: "a.png"
        )
        // x1=10%, x2=10+30=40%, y1=20%, y2=20+40=60%
        #expect(output.contains("(Rect @ 10%-40%, 20%-60%)"))
    }

    @Test func arrowFormat() {
        let annotations = [
            AnnotationItem(number: 1, type: .arrow, comment: "Arrow comment",
                           position: RelativePosition(x: 0.1, y: 0.2),
                           endPosition: RelativePosition(x: 0.8, y: 0.9))
        ]
        let output = MarkdownExporter.export(
            annotations: annotations,
            sourceApp: "App",
            sourceTitle: "Title",
            screenshotFilename: "s.png",
            annotatedFilename: "a.png"
        )
        #expect(output.contains("(Arrow 10%,20% → 80%,90%)"))
    }

    @Test func freehandFormat() {
        let points = [
            RelativePosition(x: 0.3, y: 0.4),
            RelativePosition(x: 0.5, y: 0.6),
            RelativePosition(x: 0.7, y: 0.8),
        ]
        let annotations = [
            AnnotationItem(number: 1, type: .freehand, comment: "Free comment",
                           position: RelativePosition(x: 0.3, y: 0.4),
                           points: points)
        ]
        let output = MarkdownExporter.export(
            annotations: annotations,
            sourceApp: "App",
            sourceTitle: "Title",
            screenshotFilename: "s.png",
            annotatedFilename: "a.png"
        )
        #expect(output.contains("(Freehand @ 30%, 40% — 3 points)"))
    }

    @Test func annotationsSortedByNumber() {
        let annotations = [
            AnnotationItem(number: 3, type: .pin, comment: "Third",
                           position: RelativePosition(x: 0.1, y: 0.1)),
            AnnotationItem(number: 1, type: .pin, comment: "First",
                           position: RelativePosition(x: 0.2, y: 0.2)),
            AnnotationItem(number: 2, type: .pin, comment: "Second",
                           position: RelativePosition(x: 0.3, y: 0.3)),
        ]
        let output = MarkdownExporter.export(
            annotations: annotations,
            sourceApp: "App",
            sourceTitle: "Title",
            screenshotFilename: "s.png",
            annotatedFilename: "a.png"
        )
        let firstRange = output.range(of: "First")!
        let secondRange = output.range(of: "Second")!
        let thirdRange = output.range(of: "Third")!
        #expect(firstRange.lowerBound < secondRange.lowerBound)
        #expect(secondRange.lowerBound < thirdRange.lowerBound)
    }

    @Test func containsScreenshotFilenames() {
        let output = MarkdownExporter.export(
            annotations: [],
            sourceApp: "App",
            sourceTitle: "Title",
            screenshotFilename: "capture.png",
            annotatedFilename: "capture_annotated.png"
        )
        #expect(output.contains("screenshots/capture.png"))
        #expect(output.contains("screenshots/capture_annotated.png"))
    }
}
