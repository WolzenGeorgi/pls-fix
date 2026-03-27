import Foundation

enum AnnotationType: String, Codable, Sendable {
    case pin
    case rect
}

struct RelativePosition: Codable, Sendable, Hashable {
    var x: Double
    var y: Double

    func toAbsolute(in size: CGSize) -> CGPoint {
        CGPoint(x: x * size.width, y: y * size.height)
    }

    static func fromAbsolute(_ point: CGPoint, in size: CGSize) -> RelativePosition {
        RelativePosition(
            x: point.x / size.width,
            y: point.y / size.height
        )
    }
}

struct RelativeBounds: Codable, Sendable, Hashable {
    var x: Double
    var y: Double
    var width: Double
    var height: Double

    func toAbsolute(in size: CGSize) -> CGRect {
        CGRect(
            x: x * size.width,
            y: y * size.height,
            width: width * size.width,
            height: height * size.height
        )
    }

    static func fromAbsolute(_ rect: CGRect, in size: CGSize) -> RelativeBounds {
        RelativeBounds(
            x: rect.origin.x / size.width,
            y: rect.origin.y / size.height,
            width: rect.size.width / size.width,
            height: rect.size.height / size.height
        )
    }
}

struct AnnotationItem: Identifiable, Codable, Sendable, Hashable {
    let id: UUID
    var number: Int
    var type: AnnotationType
    var comment: String
    var position: RelativePosition
    var bounds: RelativeBounds?
    let createdAt: Date

    init(number: Int, type: AnnotationType, comment: String, position: RelativePosition, bounds: RelativeBounds? = nil) {
        self.id = UUID()
        self.number = number
        self.type = type
        self.comment = comment
        self.position = position
        self.bounds = bounds
        self.createdAt = Date()
    }
}
