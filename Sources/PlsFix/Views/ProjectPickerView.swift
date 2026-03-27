import SwiftUI

struct ProjectPickerView: View {
    @Environment(ProjectConnection.self) private var projectConnection

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: projectConnection.isConnected ? "folder.fill" : "folder")
                .font(.caption)
                .foregroundStyle(projectConnection.isConnected ? DesignTokens.annotationBlue : DesignTokens.textSecondary)

            if let url: URL = projectConnection.projectURL {
                Text(url.lastPathComponent)
                    .font(.caption)
                    .foregroundStyle(DesignTokens.textPrimary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            } else {
                Text("No project selected")
                    .font(.caption)
                    .foregroundStyle(DesignTokens.textSecondary)
            }

            Button("Select...") {
                projectConnection.selectProject()
            }
            .font(.caption)
            .buttonStyle(.plain)
            .foregroundStyle(DesignTokens.annotationBlue)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
    }
}
