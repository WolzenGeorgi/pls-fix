import Foundation
import Observation

@Observable
@MainActor
public final class AnnotationStore {
    public var annotations: [AnnotationItem] = []
    public var selectedAnnotation: UUID?

    private var undoStack: [[AnnotationItem]] = []
    private let maxUndoSteps: Int = 20

    public init() {}

    public var canUndo: Bool {
        !undoStack.isEmpty
    }

    private var nextNumber: Int {
        (annotations.map(\.number).max() ?? 0) + 1
    }

    private func saveState() {
        undoStack.append(annotations)
        if undoStack.count > maxUndoSteps {
            undoStack.removeFirst()
        }
    }

    public func undo() {
        guard let previous = undoStack.popLast() else { return }
        annotations = previous
        selectedAnnotation = nil
    }

    public func addPin(at position: RelativePosition, comment: String) {
        saveState()
        let item = AnnotationItem(
            number: nextNumber,
            type: .pin,
            comment: comment,
            position: position,
            bounds: nil
        )
        annotations.append(item)
    }

    public func addRect(bounds: RelativeBounds, comment: String) {
        saveState()
        let item = AnnotationItem(
            number: nextNumber,
            type: .rect,
            comment: comment,
            position: RelativePosition(x: bounds.x, y: bounds.y),
            bounds: bounds
        )
        annotations.append(item)
    }

    public func addArrow(from start: RelativePosition, to end: RelativePosition, comment: String) {
        saveState()
        let item = AnnotationItem(
            number: nextNumber,
            type: .arrow,
            comment: comment,
            position: start,
            endPosition: end
        )
        annotations.append(item)
    }

    public func addFreehand(points: [RelativePosition], comment: String) {
        guard let first = points.first else { return }
        saveState()
        let xs = points.map(\.x)
        let ys = points.map(\.y)
        let minX = xs.min() ?? first.x
        let minY = ys.min() ?? first.y
        let item = AnnotationItem(
            number: nextNumber,
            type: .freehand,
            comment: comment,
            position: RelativePosition(x: minX, y: minY),
            points: points
        )
        annotations.append(item)
    }

    public func delete(id: UUID) {
        saveState()
        annotations.removeAll { $0.id == id }
        if selectedAnnotation == id {
            selectedAnnotation = nil
        }
    }

    public func clear() {
        saveState()
        annotations.removeAll()
        selectedAnnotation = nil
    }

    public func updateComment(id: UUID, comment: String) {
        guard let index = annotations.firstIndex(where: { $0.id == id }) else { return }
        saveState()
        annotations[index].comment = comment
    }
}
