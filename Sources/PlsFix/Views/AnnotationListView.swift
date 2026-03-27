import SwiftUI
import PlsFixCore

struct AnnotationListView: View {
    @Bindable var store: AnnotationStore
    @State private var editingId: UUID?
    @State private var editText: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
                .padding(.horizontal, 12)
                .padding(.vertical, 8)

            Divider()

            if store.annotations.isEmpty {
                emptyState
            } else {
                ScrollView {
                    LazyVStack(spacing: 1) {
                        ForEach(store.annotations) { annotation in
                            annotationRow(annotation)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .frame(width: 250)
        .background(DesignTokens.backgroundSecondary)
    }

    private var header: some View {
        HStack {
            Text("Annotations")
                .font(.headline)
                .foregroundStyle(DesignTokens.textPrimary)

            Spacer()

            if !store.annotations.isEmpty {
                Text("\(store.annotations.count)")
                    .font(.caption.bold())
                    .foregroundStyle(.white)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(DesignTokens.annotationRed)
                    .clipShape(Capsule())
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "plus.circle.dashed")
                .font(.system(size: 28))
                .foregroundStyle(DesignTokens.textSecondary)
            Text("No annotations yet")
                .font(.caption)
                .foregroundStyle(DesignTokens.textSecondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }

    private func annotationRow(_ annotation: AnnotationItem) -> some View {
        let isSelected: Bool = store.selectedAnnotation == annotation.id
        let isEditing: Bool = editingId == annotation.id
        let color: Color = DesignTokens.annotationColor(for: annotation.number)

        return HStack(spacing: 8) {
            Circle()
                .fill(color)
                .frame(width: 22, height: 22)
                .overlay {
                    Text("\(annotation.number)")
                        .font(.caption2.bold())
                        .foregroundStyle(.white)
                }

            Image(systemName: annotationIcon(for: annotation.type))
                .font(.caption)
                .foregroundStyle(DesignTokens.textSecondary)
                .frame(width: 14)

            if isEditing {
                TextField("Comment", text: $editText)
                    .textFieldStyle(.plain)
                    .font(.caption)
                    .onSubmit {
                        store.updateComment(id: annotation.id, comment: editText)
                        editingId = nil
                    }
            } else {
                Text(annotation.comment)
                    .font(.caption)
                    .foregroundStyle(DesignTokens.textPrimary)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Spacer(minLength: 0)

            Button {
                store.delete(id: annotation.id)
            } label: {
                Image(systemName: "xmark")
                    .font(.caption2)
                    .foregroundStyle(DesignTokens.textSecondary)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(isSelected ? DesignTokens.annotationRed.opacity(0.15) : Color.clear)
        .contentShape(Rectangle())
        .onTapGesture {
            store.selectedAnnotation = annotation.id
        }
        .onTapGesture(count: 2) {
            editingId = annotation.id
            editText = annotation.comment
        }
    }

    private func annotationIcon(for type: AnnotationType) -> String {
        switch type {
        case .pin: "mappin"
        case .rect: "rectangle"
        case .arrow: "arrow.right"
        case .freehand: "scribble"
        }
    }
}
