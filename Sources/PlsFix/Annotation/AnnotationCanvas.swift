import SwiftUI

enum AnnotationTool: String, Sendable {
    case pin
    case rect
    case none
}

struct AnnotationCanvas: View {
    @Bindable var store: AnnotationStore
    @Binding var currentTool: AnnotationTool

    @State private var dragStart: CGPoint?
    @State private var dragCurrent: CGPoint?
    @State private var pendingComment: String = ""
    @State private var showingCommentField: Bool = false
    @State private var pendingPosition: RelativePosition?
    @State private var pendingBounds: RelativeBounds?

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

                if showingCommentField {
                    commentFieldOverlay(in: size)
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

    // MARK: - Drag Preview

    private func dragPreview(start: CGPoint, current: CGPoint) -> some View {
        let rect: CGRect = normalizedRect(from: start, to: current)

        return Rectangle()
            .strokeBorder(DesignTokens.annotationRed.opacity(0.7), lineWidth: DesignTokens.annotationStrokeWidth)
            .background(DesignTokens.annotationRed.opacity(0.1))
            .frame(width: rect.width, height: rect.height)
            .position(x: rect.midX, y: rect.midY)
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
                guard currentTool == .rect, !showingCommentField else { return }
                dragStart = value.startLocation
                dragCurrent = value.location
            }
            .onEnded { value in
                guard currentTool == .rect, !showingCommentField else {
                    dragStart = nil
                    dragCurrent = nil
                    return
                }
                let rect: CGRect = normalizedRect(from: value.startLocation, to: value.location)
                let bounds: RelativeBounds = RelativeBounds.fromAbsolute(rect, in: size)
                pendingBounds = bounds
                pendingPosition = nil
                dragStart = nil
                dragCurrent = nil
                showingCommentField = true
            }
    }

    // MARK: - Actions

    private func submitComment() {
        let comment: String = pendingComment.trimmingCharacters(in: .whitespaces)
        guard !comment.isEmpty else { return }

        if let position = pendingPosition {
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
