import SwiftUI
import PlsFixCore

enum AnnotationTool: String, Sendable {
    case pin
    case rect
    case arrow
    case freehand
    case none
}

struct AnnotationCanvas: View {
    @Bindable var store: AnnotationStore
    @Binding var currentTool: AnnotationTool
    @Binding var defaultComment: String

    @State private var dragStart: CGPoint?
    @State private var dragCurrent: CGPoint?
    @State private var pendingComment: String = ""
    @State private var showingCommentField: Bool = false
    @State private var pendingPosition: RelativePosition?
    @State private var pendingBounds: RelativeBounds?
    @State private var pendingEndPosition: RelativePosition?
    @State private var pendingPoints: [CGPoint] = []
    @State private var pendingFreehandRelativePoints: [RelativePosition] = []

    var body: some View {
        GeometryReader { geometry in
            let size: CGSize = geometry.size

            ZStack {
                Color.clear
                    .contentShape(Rectangle())
                    .gesture(tapGesture(in: size))
                    .gesture(dragGesture(in: size))

                ForEach(store.annotations) { annotation in
                    annotationView(for: annotation, in: size)
                }

                if currentTool == .rect, let start = dragStart, let current = dragCurrent {
                    dragPreview(start: start, current: current)
                }

                if currentTool == .arrow, let start = dragStart, let current = dragCurrent {
                    arrowPreview(start: start, end: current)
                }

                if currentTool == .freehand, !pendingPoints.isEmpty {
                    freehandPreview(points: pendingPoints)
                }

                if showingCommentField {
                    commentFieldOverlay(in: size)
                }
            }
            .onChange(of: showingCommentField) { _, newValue in
                if newValue, !defaultComment.isEmpty {
                    pendingComment = defaultComment
                    defaultComment = ""
                }
            }
        }
    }

    // MARK: - Annotation Views

    @ViewBuilder
    private func annotationView(for annotation: AnnotationItem, in size: CGSize) -> some View {
        let color: Color = DesignTokens.annotationColor(for: annotation.number)
        let isSelected: Bool = store.selectedAnnotation == annotation.id

        switch annotation.type {
        case .pin:
            pinView(annotation: annotation, color: color, isSelected: isSelected, in: size)
        case .rect:
            if let bounds = annotation.bounds {
                rectView(annotation: annotation, bounds: bounds, color: color, isSelected: isSelected, in: size)
            }
        case .arrow:
            arrowView(annotation: annotation, color: color, isSelected: isSelected, in: size)
        case .freehand:
            freehandView(annotation: annotation, color: color, isSelected: isSelected, in: size)
        }
    }

    private func pinView(annotation: AnnotationItem, color: Color, isSelected: Bool, in size: CGSize) -> some View {
        let point: CGPoint = annotation.position.toAbsolute(in: size)

        return Circle()
            .fill(color)
            .frame(width: DesignTokens.pinSize, height: DesignTokens.pinSize)
            .overlay {
                Text("\(annotation.number)")
                    .font(.caption2.bold())
                    .foregroundStyle(.white)
            }
            .shadow(color: isSelected ? color.opacity(0.8) : .clear, radius: isSelected ? 6 : 0)
            .position(x: point.x, y: point.y)
            .onTapGesture {
                store.selectedAnnotation = annotation.id
            }
    }

    private func rectView(annotation: AnnotationItem, bounds: RelativeBounds, color: Color, isSelected: Bool, in size: CGSize) -> some View {
        let rect: CGRect = bounds.toAbsolute(in: size)

        return Rectangle()
            .strokeBorder(color, lineWidth: isSelected ? DesignTokens.annotationStrokeWidth * 2 : DesignTokens.annotationStrokeWidth)
            .frame(width: rect.width, height: rect.height)
            .overlay(alignment: .topLeading) {
                Text("\(annotation.number)")
                    .font(.caption2.bold())
                    .foregroundStyle(.white)
                    .padding(.horizontal, 4)
                    .padding(.vertical, 2)
                    .background(color)
                    .clipShape(RoundedRectangle(cornerRadius: 3))
                    .offset(x: -1, y: -1)
            }
            .shadow(color: isSelected ? color.opacity(0.8) : .clear, radius: isSelected ? 6 : 0)
            .position(x: rect.midX, y: rect.midY)
            .onTapGesture {
                store.selectedAnnotation = annotation.id
            }
    }

    private func arrowView(annotation: AnnotationItem, color: Color, isSelected: Bool, in size: CGSize) -> some View {
        let startPoint: CGPoint = annotation.position.toAbsolute(in: size)
        let endPoint: CGPoint = annotation.endPosition?.toAbsolute(in: size) ?? startPoint

        return Canvas { ctx, canvasSize in
            let strokeWidth: CGFloat = isSelected ? DesignTokens.annotationStrokeWidth * 2 : DesignTokens.annotationStrokeWidth

            var linePath = Path()
            linePath.move(to: startPoint)
            linePath.addLine(to: endPoint)
            ctx.stroke(linePath, with: .color(color), lineWidth: strokeWidth)

            let angle: CGFloat = atan2(endPoint.y - startPoint.y, endPoint.x - startPoint.x)
            let arrowLength: CGFloat = 12.0
            let arrowAngle: CGFloat = CGFloat.pi / 6
            let left = CGPoint(
                x: endPoint.x - arrowLength * cos(angle - arrowAngle),
                y: endPoint.y - arrowLength * sin(angle - arrowAngle)
            )
            let right = CGPoint(
                x: endPoint.x - arrowLength * cos(angle + arrowAngle),
                y: endPoint.y - arrowLength * sin(angle + arrowAngle)
            )
            var arrowHead = Path()
            arrowHead.move(to: endPoint)
            arrowHead.addLine(to: left)
            arrowHead.addLine(to: right)
            arrowHead.closeSubpath()
            ctx.fill(arrowHead, with: .color(color))
        }
        .allowsHitTesting(true)
        .onTapGesture {
            store.selectedAnnotation = annotation.id
        }
    }

    private func freehandView(annotation: AnnotationItem, color: Color, isSelected: Bool, in size: CGSize) -> some View {
        let pathPoints: [CGPoint] = (annotation.points ?? []).map { $0.toAbsolute(in: size) }

        return Canvas { ctx, canvasSize in
            guard pathPoints.count >= 2 else { return }
            let strokeWidth: CGFloat = isSelected ? DesignTokens.annotationStrokeWidth * 2 : DesignTokens.annotationStrokeWidth

            var path = Path()
            path.move(to: pathPoints[0])
            for i in 1..<pathPoints.count {
                path.addLine(to: pathPoints[i])
            }
            ctx.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: strokeWidth, lineCap: .round, lineJoin: .round))
        }
        .allowsHitTesting(true)
        .onTapGesture {
            store.selectedAnnotation = annotation.id
        }
    }

    // MARK: - Drag Preview

    private func dragPreview(start: CGPoint, current: CGPoint) -> some View {
        let rect: CGRect = normalizedRect(from: start, to: current)

        return Rectangle()
            .strokeBorder(DesignTokens.annotationRed.opacity(0.7), lineWidth: DesignTokens.annotationStrokeWidth)
            .background(DesignTokens.annotationRed.opacity(0.1))
            .frame(width: rect.width, height: rect.height)
            .position(x: rect.midX, y: rect.midY)
    }

    private func arrowPreview(start: CGPoint, end: CGPoint) -> some View {
        Canvas { ctx, _ in
            var linePath = Path()
            linePath.move(to: start)
            linePath.addLine(to: end)
            ctx.stroke(linePath, with: .color(DesignTokens.annotationRed.opacity(0.7)), lineWidth: DesignTokens.annotationStrokeWidth)

            let angle: CGFloat = atan2(end.y - start.y, end.x - start.x)
            let arrowLength: CGFloat = 12.0
            let arrowAngle: CGFloat = CGFloat.pi / 6
            let left = CGPoint(
                x: end.x - arrowLength * cos(angle - arrowAngle),
                y: end.y - arrowLength * sin(angle - arrowAngle)
            )
            let right = CGPoint(
                x: end.x - arrowLength * cos(angle + arrowAngle),
                y: end.y - arrowLength * sin(angle + arrowAngle)
            )
            var head = Path()
            head.move(to: end)
            head.addLine(to: left)
            head.addLine(to: right)
            head.closeSubpath()
            ctx.fill(head, with: .color(DesignTokens.annotationRed.opacity(0.7)))
        }
    }

    private func freehandPreview(points: [CGPoint]) -> some View {
        Canvas { ctx, _ in
            guard points.count >= 2 else { return }
            var path = Path()
            path.move(to: points[0])
            for i in 1..<points.count {
                path.addLine(to: points[i])
            }
            ctx.stroke(path, with: .color(DesignTokens.annotationRed.opacity(0.7)), style: StrokeStyle(lineWidth: DesignTokens.annotationStrokeWidth, lineCap: .round, lineJoin: .round))
        }
    }

    // MARK: - Comment Field

    private func commentFieldOverlay(in size: CGSize) -> some View {
        VStack(spacing: 8) {
            TextField("Comment...", text: $pendingComment)
                .textFieldStyle(.roundedBorder)
                .frame(width: 220)
                .onSubmit {
                    submitComment()
                }

            HStack(spacing: 8) {
                Button("Cancel") {
                    resetPendingState()
                }
                .keyboardShortcut(.cancelAction)

                Button("Add") {
                    submitComment()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(pendingComment.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(12)
        .background(DesignTokens.backgroundSecondary)
        .clipShape(RoundedRectangle(cornerRadius: DesignTokens.cornerRadius))
        .shadow(radius: 4)
        .position(commentFieldPosition(in: size))
    }

    private func commentFieldPosition(in size: CGSize) -> CGPoint {
        if let pos = pendingPosition {
            let absolute: CGPoint = pos.toAbsolute(in: size)
            return CGPoint(x: absolute.x, y: min(absolute.y + 40, size.height - 60))
        }
        if let bounds = pendingBounds {
            let rect: CGRect = bounds.toAbsolute(in: size)
            return CGPoint(x: rect.midX, y: min(rect.maxY + 40, size.height - 60))
        }
        return CGPoint(x: size.width / 2, y: size.height / 2)
    }

    // MARK: - Gestures

    private func tapGesture(in size: CGSize) -> some Gesture {
        SpatialTapGesture()
            .onEnded { value in
                guard currentTool == .pin, !showingCommentField else { return }
                let position: RelativePosition = RelativePosition.fromAbsolute(value.location, in: size)
                pendingPosition = position
                pendingBounds = nil
                showingCommentField = true
            }
    }

    private func dragGesture(in size: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 4)
            .onChanged { value in
                guard !showingCommentField else { return }
                switch currentTool {
                case .rect:
                    dragStart = value.startLocation
                    dragCurrent = value.location
                case .arrow:
                    dragStart = value.startLocation
                    dragCurrent = value.location
                case .freehand:
                    if pendingPoints.isEmpty {
                        pendingPoints.append(value.startLocation)
                    }
                    pendingPoints.append(value.location)
                default:
                    break
                }
            }
            .onEnded { value in
                guard !showingCommentField else {
                    dragStart = nil
                    dragCurrent = nil
                    pendingPoints = []
                    return
                }
                switch currentTool {
                case .rect:
                    let rect: CGRect = normalizedRect(from: value.startLocation, to: value.location)
                    let bounds: RelativeBounds = RelativeBounds.fromAbsolute(rect, in: size)
                    pendingBounds = bounds
                    pendingPosition = nil
                    dragStart = nil
                    dragCurrent = nil
                    showingCommentField = true
                case .arrow:
                    let startPos: RelativePosition = RelativePosition.fromAbsolute(value.startLocation, in: size)
                    let endPos: RelativePosition = RelativePosition.fromAbsolute(value.location, in: size)
                    pendingPosition = startPos
                    pendingEndPosition = endPos
                    dragStart = nil
                    dragCurrent = nil
                    showingCommentField = true
                case .freehand:
                    guard pendingPoints.count >= 2 else {
                        pendingPoints = []
                        return
                    }
                    pendingFreehandRelativePoints = pendingPoints.map { RelativePosition.fromAbsolute($0, in: size) }
                    pendingPosition = pendingFreehandRelativePoints.first
                    showingCommentField = true
                default:
                    dragStart = nil
                    dragCurrent = nil
                }
            }
    }

    // MARK: - Actions

    private func submitComment() {
        let comment: String = pendingComment.trimmingCharacters(in: .whitespaces)
        guard !comment.isEmpty else { return }

        if let endPos = pendingEndPosition, let startPos = pendingPosition {
            store.addArrow(from: startPos, to: endPos, comment: comment)
        } else if !pendingFreehandRelativePoints.isEmpty {
            store.addFreehand(points: pendingFreehandRelativePoints, comment: comment)
        } else if let position = pendingPosition {
            store.addPin(at: position, comment: comment)
        } else if let bounds = pendingBounds {
            store.addRect(bounds: bounds, comment: comment)
        }

        resetPendingState()
    }

    private func resetPendingState() {
        pendingComment = ""
        showingCommentField = false
        pendingPosition = nil
        pendingBounds = nil
        pendingEndPosition = nil
        pendingPoints = []
        pendingFreehandRelativePoints = []
        dragStart = nil
        dragCurrent = nil
    }

    // MARK: - Helpers

    private func normalizedRect(from start: CGPoint, to end: CGPoint) -> CGRect {
        let x: CGFloat = min(start.x, end.x)
        let y: CGFloat = min(start.y, end.y)
        let width: CGFloat = abs(end.x - start.x)
        let height: CGFloat = abs(end.y - start.y)
        return CGRect(x: x, y: y, width: width, height: height)
    }
}
