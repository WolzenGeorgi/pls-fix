import Foundation

@Observable
@MainActor
final class AnnotationStore {
    var annotations: [AnnotationItem] = []
    var selectedAnnotation: UUID?

    private var nextNumber: Int {
        (annotations.map(\.number).max() ?? 0) + 1
    }

    func addPin(at position: RelativePosition, comment: String) {
        let item = AnnotationItem(
            number: nextNumber,
            type: .pin,
            comment: comment,
            position: position,
            bounds: nil
        )
        annotations.append(item)
    }

    func addRect(bounds: RelativeBounds, comment: String) {
        let item = AnnotationItem(
            number: nextNumber,
            type: .rect,
            comment: comment,
            position: RelativePosition(x: bounds.x, y: bounds.y),
            bounds: bounds
        )
        annotations.append(item)
    }

    func delete(id: UUID) {
        annotations.removeAll { $0.id == id }
        if selectedAnnotation == id {
            selectedAnnotation = nil
        }
    }

    func clear() {
        annotations.removeAll()
        selectedAnnotation = nil
    }

    func updateComment(id: UUID, comment: String) {
        guard let index = annotations.firstIndex(where: { $0.id == id }) else { return }
        annotations[index].comment = comment
    }
}
