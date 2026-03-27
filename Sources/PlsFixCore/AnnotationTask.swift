import Foundation

public struct AnnotationExport: Codable, Sendable {
    public let version: Int
    public let exportedAt: Date
    public let sourceWindow: SourceWindow
    public let screenshot: String
    public let screenshotAnnotated: String
    public let annotations: [AnnotationItem]

    public init(version: Int, exportedAt: Date, sourceWindow: SourceWindow, screenshot: String, screenshotAnnotated: String, annotations: [AnnotationItem]) {
        self.version = version
        self.exportedAt = exportedAt
        self.sourceWindow = sourceWindow
        self.screenshot = screenshot
        self.screenshotAnnotated = screenshotAnnotated
        self.annotations = annotations
    }

    public struct SourceWindow: Codable, Sendable {
        public let app: String
        public let title: String
        public let size: WindowSize

        public init(app: String, title: String, size: WindowSize) {
            self.app = app
            self.title = title
            self.size = size
        }
    }

    public struct WindowSize: Codable, Sendable {
        public let width: Int
        public let height: Int

        public init(width: Int, height: Int) {
            self.width = width
            self.height = height
        }
    }
}
