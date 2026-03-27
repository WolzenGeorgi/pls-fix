import Testing
@testable import PlsFixCore

@Suite("AnnotationStore")
struct AnnotationStoreTests {
    @Test @MainActor func addPinCreatesAnnotation() {
        let store = AnnotationStore()
        store.addPin(at: RelativePosition(x: 0.5, y: 0.5), comment: "Pin here")
        #expect(store.annotations.count == 1)
        #expect(store.annotations[0].type == .pin)
        #expect(store.annotations[0].comment == "Pin here")
        #expect(store.annotations[0].number == 1)
    }

    @Test @MainActor func addRectCreatesBoundedAnnotation() {
        let store = AnnotationStore()
        let bounds = RelativeBounds(x: 0.1, y: 0.2, width: 0.3, height: 0.4)
        store.addRect(bounds: bounds, comment: "Rect area")
        #expect(store.annotations.count == 1)
        #expect(store.annotations[0].type == .rect)
        #expect(store.annotations[0].bounds != nil)
        #expect(store.annotations[0].bounds?.width == 0.3)
        #expect(store.annotations[0].position.x == 0.1)
        #expect(store.annotations[0].position.y == 0.2)
    }

    @Test @MainActor func addArrowSetsStartAndEnd() {
        let store = AnnotationStore()
        let start = RelativePosition(x: 0.1, y: 0.2)
        let end = RelativePosition(x: 0.8, y: 0.9)
        store.addArrow(from: start, to: end, comment: "Arrow here")
        #expect(store.annotations.count == 1)
        #expect(store.annotations[0].type == .arrow)
        #expect(store.annotations[0].position.x == 0.1)
        #expect(store.annotations[0].endPosition?.x == 0.8)
        #expect(store.annotations[0].endPosition?.y == 0.9)
    }

    @Test @MainActor func addFreehandComputesMinPosition() {
        let store = AnnotationStore()
        let points = [
            RelativePosition(x: 0.5, y: 0.3),
            RelativePosition(x: 0.2, y: 0.7),
            RelativePosition(x: 0.8, y: 0.1),
        ]
        store.addFreehand(points: points, comment: "Drawing")
        #expect(store.annotations.count == 1)
        #expect(store.annotations[0].type == .freehand)
        #expect(store.annotations[0].position.x == 0.2)
        #expect(store.annotations[0].position.y == 0.1)
        #expect(store.annotations[0].points?.count == 3)
    }

    @Test @MainActor func addFreehandWithEmptyPointsDoesNotAdd() {
        let store = AnnotationStore()
        store.addFreehand(points: [], comment: "Empty")
        #expect(store.annotations.isEmpty)
    }

    @Test @MainActor func deleteRemovesAnnotation() {
        let store = AnnotationStore()
        store.addPin(at: RelativePosition(x: 0.5, y: 0.5), comment: "A")
        store.addPin(at: RelativePosition(x: 0.3, y: 0.3), comment: "B")
        let idToDelete = store.annotations[0].id
        store.delete(id: idToDelete)
        #expect(store.annotations.count == 1)
        #expect(store.annotations[0].comment == "B")
    }

    @Test @MainActor func deleteClearsSelectedIfDeleted() {
        let store = AnnotationStore()
        store.addPin(at: RelativePosition(x: 0.5, y: 0.5), comment: "A")
        let id = store.annotations[0].id
        store.selectedAnnotation = id
        store.delete(id: id)
        #expect(store.selectedAnnotation == nil)
    }

    @Test @MainActor func deleteDoesNotClearSelectedIfDifferent() {
        let store = AnnotationStore()
        store.addPin(at: RelativePosition(x: 0.1, y: 0.1), comment: "A")
        store.addPin(at: RelativePosition(x: 0.5, y: 0.5), comment: "B")
        let firstId = store.annotations[0].id
        let secondId = store.annotations[1].id
        store.selectedAnnotation = secondId
        store.delete(id: firstId)
        #expect(store.selectedAnnotation == secondId)
    }

    @Test @MainActor func clearRemovesAll() {
        let store = AnnotationStore()
        store.addPin(at: RelativePosition(x: 0.1, y: 0.1), comment: "A")
        store.addPin(at: RelativePosition(x: 0.2, y: 0.2), comment: "B")
        store.addPin(at: RelativePosition(x: 0.3, y: 0.3), comment: "C")
        store.selectedAnnotation = store.annotations[1].id
        store.clear()
        #expect(store.annotations.isEmpty)
        #expect(store.selectedAnnotation == nil)
    }

    @Test @MainActor func canUndoFalseInitially() {
        let store = AnnotationStore()
        #expect(store.canUndo == false)
    }

    @Test @MainActor func canUndoTrueAfterAdd() {
        let store = AnnotationStore()
        store.addPin(at: RelativePosition(x: 0.5, y: 0.5), comment: "A")
        #expect(store.canUndo == true)
    }

    @Test @MainActor func undoRestoresPreviousState() {
        let store = AnnotationStore()
        store.addPin(at: RelativePosition(x: 0.5, y: 0.5), comment: "A")
        #expect(store.annotations.count == 1)
        store.undo()
        #expect(store.annotations.isEmpty)
        #expect(store.canUndo == false)
    }

    @Test @MainActor func undoAfterDeleteRestoresAnnotation() {
        let store = AnnotationStore()
        store.addPin(at: RelativePosition(x: 0.5, y: 0.5), comment: "A")
        let id = store.annotations[0].id
        store.delete(id: id)
        #expect(store.annotations.isEmpty)
        store.undo()
        #expect(store.annotations.count == 1)
        #expect(store.annotations[0].comment == "A")
    }

    @Test @MainActor func updateCommentChangesText() {
        let store = AnnotationStore()
        store.addPin(at: RelativePosition(x: 0.5, y: 0.5), comment: "Original")
        let id = store.annotations[0].id
        store.updateComment(id: id, comment: "Updated")
        #expect(store.annotations[0].comment == "Updated")
    }

    @Test @MainActor func numbersIncrementCorrectly() {
        let store = AnnotationStore()
        store.addPin(at: RelativePosition(x: 0.1, y: 0.1), comment: "A")
        store.addPin(at: RelativePosition(x: 0.2, y: 0.2), comment: "B")
        store.addPin(at: RelativePosition(x: 0.3, y: 0.3), comment: "C")
        #expect(store.annotations[0].number == 1)
        #expect(store.annotations[1].number == 2)
        #expect(store.annotations[2].number == 3)
    }

    @Test @MainActor func numbersIncrementAfterDelete() {
        let store = AnnotationStore()
        store.addPin(at: RelativePosition(x: 0.1, y: 0.1), comment: "A")
        store.addPin(at: RelativePosition(x: 0.2, y: 0.2), comment: "B")
        let firstId = store.annotations[0].id
        store.delete(id: firstId)
        store.addPin(at: RelativePosition(x: 0.3, y: 0.3), comment: "C")
        // nextNumber is max(existing) + 1, so after deleting #1 we have #2, next is #3
        #expect(store.annotations.last?.number == 3)
    }
}
