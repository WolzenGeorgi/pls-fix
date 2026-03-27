import CoreGraphics
import Testing
@testable import PlsFixCore

@Suite("RelativePosition")
struct RelativePositionTests {
    @Test func toAbsoluteConvertsCorrectly() {
        let pos = RelativePosition(x: 0.5, y: 0.25)
        let size = CGSize(width: 1000, height: 800)
        let absolute = pos.toAbsolute(in: size)
        #expect(absolute.x == 500.0)
        #expect(absolute.y == 200.0)
    }

    @Test func fromAbsoluteConvertsCorrectly() {
        let point = CGPoint(x: 300, y: 600)
        let size = CGSize(width: 1000, height: 800)
        let relative = RelativePosition.fromAbsolute(point, in: size)
        #expect(relative.x == 0.3)
        #expect(relative.y == 0.75)
    }

    @Test func roundtripPreservesValues() {
        let original = RelativePosition(x: 0.33, y: 0.77)
        let size = CGSize(width: 1920, height: 1080)
        let absolute = original.toAbsolute(in: size)
        let roundtripped = RelativePosition.fromAbsolute(absolute, in: size)
        #expect(abs(roundtripped.x - original.x) < 1e-10)
        #expect(abs(roundtripped.y - original.y) < 1e-10)
    }

    @Test func zeroPosition() {
        let pos = RelativePosition(x: 0.0, y: 0.0)
        let size = CGSize(width: 500, height: 500)
        let absolute = pos.toAbsolute(in: size)
        #expect(absolute.x == 0.0)
        #expect(absolute.y == 0.0)
    }

    @Test func boundaryOnePosition() {
        let pos = RelativePosition(x: 1.0, y: 1.0)
        let size = CGSize(width: 800, height: 600)
        let absolute = pos.toAbsolute(in: size)
        #expect(absolute.x == 800.0)
        #expect(absolute.y == 600.0)
    }

    @Test func fromAbsoluteAtOrigin() {
        let point = CGPoint(x: 0, y: 0)
        let size = CGSize(width: 1000, height: 1000)
        let relative = RelativePosition.fromAbsolute(point, in: size)
        #expect(relative.x == 0.0)
        #expect(relative.y == 0.0)
    }

    @Test func fromAbsoluteAtFullSize() {
        let size = CGSize(width: 1920, height: 1080)
        let point = CGPoint(x: 1920, y: 1080)
        let relative = RelativePosition.fromAbsolute(point, in: size)
        #expect(relative.x == 1.0)
        #expect(relative.y == 1.0)
    }
}

@Suite("RelativeBounds")
struct RelativeBoundsTests {
    @Test func toAbsoluteConvertsCorrectly() {
        let bounds = RelativeBounds(x: 0.1, y: 0.2, width: 0.5, height: 0.3)
        let size = CGSize(width: 1000, height: 800)
        let rect = bounds.toAbsolute(in: size)
        #expect(rect.origin.x == 100.0)
        #expect(rect.origin.y == 160.0)
        #expect(rect.size.width == 500.0)
        #expect(rect.size.height == 240.0)
    }

    @Test func fromAbsoluteConvertsCorrectly() {
        let rect = CGRect(x: 200, y: 100, width: 400, height: 300)
        let size = CGSize(width: 1000, height: 1000)
        let bounds = RelativeBounds.fromAbsolute(rect, in: size)
        #expect(bounds.x == 0.2)
        #expect(bounds.y == 0.1)
        #expect(bounds.width == 0.4)
        #expect(bounds.height == 0.3)
    }

    @Test func roundtripPreservesValues() {
        let original = RelativeBounds(x: 0.15, y: 0.25, width: 0.6, height: 0.4)
        let size = CGSize(width: 1920, height: 1080)
        let absolute = original.toAbsolute(in: size)
        let roundtripped = RelativeBounds.fromAbsolute(absolute, in: size)
        #expect(abs(roundtripped.x - original.x) < 1e-10)
        #expect(abs(roundtripped.y - original.y) < 1e-10)
        #expect(abs(roundtripped.width - original.width) < 1e-10)
        #expect(abs(roundtripped.height - original.height) < 1e-10)
    }

    @Test func zeroSize() {
        let bounds = RelativeBounds(x: 0.5, y: 0.5, width: 0.0, height: 0.0)
        let size = CGSize(width: 1000, height: 1000)
        let rect = bounds.toAbsolute(in: size)
        #expect(rect.size.width == 0.0)
        #expect(rect.size.height == 0.0)
        #expect(rect.origin.x == 500.0)
        #expect(rect.origin.y == 500.0)
    }

    @Test func fullCoverage() {
        let bounds = RelativeBounds(x: 0.0, y: 0.0, width: 1.0, height: 1.0)
        let size = CGSize(width: 800, height: 600)
        let rect = bounds.toAbsolute(in: size)
        #expect(rect.origin.x == 0.0)
        #expect(rect.origin.y == 0.0)
        #expect(rect.size.width == 800.0)
        #expect(rect.size.height == 600.0)
    }
}

@Suite("AnnotationItem")
struct AnnotationItemTests {
    @Test func creationSetsAllFields() {
        let pos = RelativePosition(x: 0.5, y: 0.5)
        let item = AnnotationItem(number: 1, type: .pin, comment: "Test pin", position: pos)
        #expect(item.number == 1)
        #expect(item.type == .pin)
        #expect(item.comment == "Test pin")
        #expect(item.position.x == 0.5)
        #expect(item.position.y == 0.5)
        #expect(item.bounds == nil)
        #expect(item.endPosition == nil)
        #expect(item.points == nil)
    }

    @Test func creationWithBounds() {
        let pos = RelativePosition(x: 0.1, y: 0.2)
        let bounds = RelativeBounds(x: 0.1, y: 0.2, width: 0.3, height: 0.4)
        let item = AnnotationItem(number: 2, type: .rect, comment: "Test rect", position: pos, bounds: bounds)
        #expect(item.type == .rect)
        #expect(item.bounds != nil)
        #expect(item.bounds?.width == 0.3)
        #expect(item.bounds?.height == 0.4)
    }

    @Test func creationWithEndPosition() {
        let start = RelativePosition(x: 0.1, y: 0.1)
        let end = RelativePosition(x: 0.9, y: 0.9)
        let item = AnnotationItem(number: 3, type: .arrow, comment: "Arrow", position: start, endPosition: end)
        #expect(item.endPosition != nil)
        #expect(item.endPosition?.x == 0.9)
        #expect(item.endPosition?.y == 0.9)
    }

    @Test func creationWithPoints() {
        let pos = RelativePosition(x: 0.0, y: 0.0)
        let points = [
            RelativePosition(x: 0.1, y: 0.2),
            RelativePosition(x: 0.3, y: 0.4),
            RelativePosition(x: 0.5, y: 0.6),
        ]
        let item = AnnotationItem(number: 4, type: .freehand, comment: "Draw", position: pos, points: points)
        #expect(item.points?.count == 3)
    }

    @Test func idIsUnique() {
        let pos = RelativePosition(x: 0.5, y: 0.5)
        let item1 = AnnotationItem(number: 1, type: .pin, comment: "A", position: pos)
        let item2 = AnnotationItem(number: 2, type: .pin, comment: "B", position: pos)
        #expect(item1.id != item2.id)
    }
}
