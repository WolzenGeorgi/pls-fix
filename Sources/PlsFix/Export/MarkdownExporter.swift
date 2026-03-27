import Foundation

enum MarkdownExporter {
    static func export(
        annotations: [AnnotationItem],
        sourceApp: String,
        sourceTitle: String,
        screenshotFilename: String,
        annotatedFilename: String
    ) -> String {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd HH:mm"
        let dateString: String = dateFormatter.string(from: Date())

        var lines: [String] = []
        lines.append("# UI Annotations — \(sourceTitle)")
        lines.append("Exported: \(dateString)")
        lines.append("")
        lines.append("Screenshot: screenshots/\(screenshotFilename)")
        lines.append("Annotated: screenshots/\(annotatedFilename)")
        lines.append("")
        lines.append("## Tasks")
        lines.append("")

        let sorted: [AnnotationItem] = annotations.sorted { $0.number < $1.number }
        for annotation in sorted {
            let locationString: String = formatLocation(annotation)
            lines.append("- [ ] **#\(annotation.number)** \(locationString) — \(annotation.comment)")
        }

        return lines.joined(separator: "\n") + "\n"
    }

    private static func formatLocation(_ annotation: AnnotationItem) -> String {
        switch annotation.type {
        case .pin:
            let x: Int = Int((annotation.position.x * 100).rounded())
            let y: Int = Int((annotation.position.y * 100).rounded())
            return "(Pin @ \(x)%, \(y)%)"
        case .rect:
            guard let bounds: RelativeBounds = annotation.bounds else {
                let x: Int = Int((annotation.position.x * 100).rounded())
                let y: Int = Int((annotation.position.y * 100).rounded())
                return "(Rect @ \(x)%, \(y)%)"
            }
            let x1: Int = Int((bounds.x * 100).rounded())
            let x2: Int = Int(((bounds.x + bounds.width) * 100).rounded())
            let y1: Int = Int((bounds.y * 100).rounded())
            let y2: Int = Int(((bounds.y + bounds.height) * 100).rounded())
            return "(Rect @ \(x1)%-\(x2)%, \(y1)%-\(y2)%)"
        }
    }
}
