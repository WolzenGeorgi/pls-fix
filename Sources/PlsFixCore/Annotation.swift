import CoreGraphics
import Foundation

public enum AnnotationType: String, Codable, Sendable {
    case pin
    case rect
    case arrow
    case freehand
}

public struct RelativePosition: Codable, Sendable, Hashable {
    public var x: Double
    public var y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }

    public func toAbsolute(in size: CGSize) -> CGPoint {
        CGPoint(x: x * size.width, y: y * size.height)
    }

    public static func fromAbsolute(_ point: CGPoint, in size: CGSize) -> RelativePosition {
        RelativePosition(
            x: point.x / size.width,
            y: point.y / size.height
        )
    }
}

public struct RelativeBounds: Codable, Sendable, Hashable {
    public var x: Double
    public var y: Double
    public var width: Double
    public var height: Double

    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }

    public func toAbsolute(in size: CGSize) -> CGRect {
        CGRect(
            x: x * size.width,
            y: y * size.height,
            width: width * size.width,
            height: height * size.height
        )
    }

    public static func fromAbsolute(_ rect: CGRect, in size: CGSize) -> RelativeBounds {
        RelativeBounds(
            x: rect.origin.x / size.width,
            y: rect.origin.y / size.height,
            width: rect.size.width / size.width,
            height: rect.size.height / size.height
        )
    }
}

public struct AnnotationItem: Identifiable, Codable, Sendable, Hashable {
    public let id: UUID
    public var number: Int
    public var type: AnnotationType
    public var comment: String
    public var position: RelativePosition
    public var bounds: RelativeBounds?
    public var endPosition: RelativePosition?
    public var points: [RelativePosition]?
    public let createdAt: Date

    public init(number: Int, type: AnnotationType, comment: String, position: RelativePosition, bounds: RelativeBounds? = nil, endPosition: RelativePosition? = nil, points: [RelativePosition]? = nil) {
        self.id = UUID()
        self.number = number
        self.type = type
        self.comment = comment
        self.position = position
        self.bounds = bounds
        self.endPosition = endPosition
        self.points = points
        self.createdAt = Date()
    }
}
