import Foundation

struct AnnotationExport: Codable, Sendable {
    let version: Int
    let exportedAt: Date
    let sourceWindow: SourceWindow
    let screenshot: String
    let screenshotAnnotated: String
    let annotations: [AnnotationItem]

    struct SourceWindow: Codable, Sendable {
        let app: String
        let title: String
        let size: WindowSize
    }

    struct WindowSize: Codable, Sendable {
        let width: Int
        let height: Int
    }
}
