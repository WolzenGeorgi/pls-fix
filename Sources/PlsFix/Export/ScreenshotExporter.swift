import AppKit
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers
import PlsFixCore

enum ScreenshotExporter {
    static func saveClean(image: CGImage, to url: URL) throws {
        guard let destination: CGImageDestination = CGImageDestinationCreateWithURL(
            url as CFURL,
            UTType.png.identifier as CFString,
            1,
            nil
        ) else {
            throw ExportError.cannotCreateImageDestination
        }
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else {
            throw ExportError.cannotFinalizeImage
        }
    }

    static func saveAnnotated(image: CGImage, annotations: [AnnotationItem], to url: URL) throws {
        let width: Int = image.width
        let height: Int = image.height
        let colorSpace: CGColorSpace = CGColorSpaceCreateDeviceRGB()

        guard let context: CGContext = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            throw ExportError.cannotCreateContext
        }

        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))

        let sorted: [AnnotationItem] = annotations.sorted { $0.number < $1.number }
        for annotation in sorted {
            let color: CGColor = annotationCGColor(for: annotation.number)
            drawAnnotation(annotation, in: context, width: width, height: height, color: color)
        }

        guard let resultImage: CGImage = context.makeImage() else {
            throw ExportError.cannotCreateImage
        }
        try saveClean(image: resultImage, to: url)
    }

    private static func drawAnnotation(
        _ annotation: AnnotationItem,
        in context: CGContext,
        width: Int,
        height: Int,
        color: CGColor
    ) {
        let size = CGSize(width: CGFloat(width), height: CGFloat(height))

        switch annotation.type {
        case .pin:
            let absPoint: CGPoint = annotation.position.toAbsolute(in: size)
            let flippedY: CGFloat = CGFloat(height) - absPoint.y
            let pinRadius: CGFloat = 12.0

            context.setFillColor(color)
            context.fillEllipse(in: CGRect(
                x: absPoint.x - pinRadius,
                y: flippedY - pinRadius,
                width: pinRadius * 2,
                height: pinRadius * 2
            ))

            drawNumber(annotation.number, at: CGPoint(x: absPoint.x, y: flippedY), in: context)

        case .rect:
            if let bounds: RelativeBounds = annotation.bounds {
                let absRect: CGRect = bounds.toAbsolute(in: size)
                let flippedRect = CGRect(
                    x: absRect.origin.x,
                    y: CGFloat(height) - absRect.origin.y - absRect.height,
                    width: absRect.width,
                    height: absRect.height
                )

                context.setStrokeColor(color)
                context.setLineWidth(2.0)
                context.stroke(flippedRect)

                let labelPoint = CGPoint(
                    x: flippedRect.origin.x + 14,
                    y: flippedRect.origin.y + flippedRect.height - 8
                )
                drawNumber(annotation.number, at: labelPoint, in: context)
            }

        case .arrow:
            let startPoint: CGPoint = annotation.position.toAbsolute(in: size)
            let flippedStartY: CGFloat = CGFloat(height) - startPoint.y
            if let endPos = annotation.endPosition {
                let endPoint: CGPoint = endPos.toAbsolute(in: size)
                let flippedEndY: CGFloat = CGFloat(height) - endPoint.y

                context.setStrokeColor(color)
                context.setLineWidth(2.0)
                context.move(to: CGPoint(x: startPoint.x, y: flippedStartY))
                context.addLine(to: CGPoint(x: endPoint.x, y: flippedEndY))
                context.strokePath()

                let angle: CGFloat = atan2(flippedEndY - flippedStartY, endPoint.x - startPoint.x)
                let arrowLength: CGFloat = 12.0
                let arrowAngle: CGFloat = CGFloat.pi / 6
                let tip = CGPoint(x: endPoint.x, y: flippedEndY)
                let left = CGPoint(
                    x: tip.x - arrowLength * cos(angle - arrowAngle),
                    y: tip.y - arrowLength * sin(angle - arrowAngle)
                )
                let right = CGPoint(
                    x: tip.x - arrowLength * cos(angle + arrowAngle),
                    y: tip.y - arrowLength * sin(angle + arrowAngle)
                )
                context.setFillColor(color)
                context.move(to: tip)
                context.addLine(to: left)
                context.addLine(to: right)
                context.closePath()
                context.fillPath()
            }
            drawNumber(annotation.number, at: CGPoint(x: startPoint.x, y: flippedStartY), in: context)

        case .freehand:
            if let points = annotation.points, points.count >= 2 {
                context.setStrokeColor(color)
                context.setLineWidth(2.0)
                context.setLineCap(.round)
                context.setLineJoin(.round)

                let firstAbs: CGPoint = points[0].toAbsolute(in: size)
                context.move(to: CGPoint(x: firstAbs.x, y: CGFloat(height) - firstAbs.y))
                for i in 1..<points.count {
                    let p: CGPoint = points[i].toAbsolute(in: size)
                    context.addLine(to: CGPoint(x: p.x, y: CGFloat(height) - p.y))
                }
                context.strokePath()

                let labelAbs: CGPoint = annotation.position.toAbsolute(in: size)
                drawNumber(annotation.number, at: CGPoint(x: labelAbs.x, y: CGFloat(height) - labelAbs.y), in: context)
            }
        }
    }

    private static func drawNumber(_ number: Int, at point: CGPoint, in context: CGContext) {
        let text: NSString = "\(number)" as NSString
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.boldSystemFont(ofSize: 14),
            .foregroundColor: NSColor.white,
        ]
        let textSize: CGSize = text.size(withAttributes: attributes)

        context.saveGState()
        let transform = CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: CGFloat(context.height))
        context.concatenate(transform)

        let flippedY: CGFloat = CGFloat(context.height) - point.y
        let drawPoint = CGPoint(
            x: point.x - textSize.width / 2,
            y: flippedY - textSize.height / 2
        )

        let nsContext = NSGraphicsContext(cgContext: context, flipped: false)
        NSGraphicsContext.current = nsContext
        text.draw(at: drawPoint, withAttributes: attributes)
        NSGraphicsContext.current = nil

        context.restoreGState()
    }

    private static let annotationColors: [CGColor] = [
        CGColor(red: 1.0, green: 0.23, blue: 0.19, alpha: 1.0),
        CGColor(red: 0.0, green: 0.48, blue: 1.0, alpha: 1.0),
        CGColor(red: 1.0, green: 0.8, blue: 0.0, alpha: 1.0),
        CGColor(red: 0.0, green: 0.8, blue: 0.4, alpha: 1.0),
        CGColor(red: 0.6, green: 0.2, blue: 0.8, alpha: 1.0),
        CGColor(red: 1.0, green: 0.6, blue: 0.0, alpha: 1.0),
    ]

    private static func annotationCGColor(for number: Int) -> CGColor {
        annotationColors[(number - 1) % annotationColors.count]
    }
}

enum ExportError: Error, LocalizedError {
    case cannotCreateImageDestination
    case cannotFinalizeImage
    case cannotCreateContext
    case cannotCreateImage
    case missingProjectConnection

    var errorDescription: String? {
        switch self {
        case .cannotCreateImageDestination: "Cannot create image destination"
        case .cannotFinalizeImage: "Cannot finalize image"
        case .cannotCreateContext: "Cannot create graphics context"
        case .cannotCreateImage: "Cannot create image from context"
        case .missingProjectConnection: "No project directory connected"
        }
    }
}
