import SwiftUI

struct ToolbarView: View {
    @Binding var selectedTool: AnnotationTool
    var onExport: () -> Void
    var onClear: () -> Void
    var onSelectFolder: () -> Void

    var body: some View {
        HStack(spacing: 4) {
            toolButton(
                icon: "mappin",
                label: "Pin",
                hint: "P",
                isActive: selectedTool == .pin
            ) {
                selectedTool = selectedTool == .pin ? .none : .pin
            }

            toolButton(
                icon: "rectangle.dashed",
                label: "Rect",
                hint: "R",
                isActive: selectedTool == .rect
            ) {
                selectedTool = selectedTool == .rect ? .none : .rect
            }

            Divider()
                .frame(height: 20)
                .padding(.horizontal, 4)

            actionButton(icon: "square.and.arrow.up", label: "Export", action: onExport)
            actionButton(icon: "trash", label: "Clear", action: onClear)
            actionButton(icon: "folder", label: "Folder", action: onSelectFolder)
        }
        .padding(8)
        .background(DesignTokens.backgroundSecondary)
        .clipShape(RoundedRectangle(cornerRadius: DesignTokens.cornerRadius))
    }

    private func toolButton(icon: String, label: String, hint: String, isActive: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Image(systemName: icon)
                    .font(.system(size: 14))
                Text(label)
                    .font(.caption2)
            }
            .frame(width: 44, height: 36)
            .background(isActive ? DesignTokens.annotationRed.opacity(0.8) : Color.clear)
            .foregroundStyle(isActive ? .white : DesignTokens.textPrimary)
            .clipShape(RoundedRectangle(cornerRadius: 6))
        }
        .buttonStyle(.plain)
        .help("\(label) (\(hint))")
    }

    private func actionButton(icon: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Image(systemName: icon)
                    .font(.system(size: 14))
                Text(label)
                    .font(.caption2)
            }
            .frame(width: 44, height: 36)
            .foregroundStyle(DesignTokens.textPrimary)
        }
        .buttonStyle(.plain)
        .help(label)
    }
}
