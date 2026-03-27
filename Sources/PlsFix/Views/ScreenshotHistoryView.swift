import SwiftUI
import AppKit

struct ScreenshotHistoryView: View {
    @Environment(ProjectConnection.self) private var projectConnection
    @State private var entries: [ScreenshotHistoryEntry] = []
    @State private var selectedEntry: ScreenshotHistoryEntry?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
                .padding(.horizontal, 12)
                .padding(.vertical, 8)

            Divider()

            if entries.isEmpty {
                emptyState
            } else {
                ScrollView {
                    LazyVStack(spacing: 1) {
                        ForEach(entries) { entry in
                            historyRow(entry)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .frame(width: 250)
        .background(DesignTokens.backgroundSecondary)
        .onAppear { loadHistory() }
        .onChange(of: projectConnection.projectURL) { _, _ in loadHistory() }
        .sheet(item: $selectedEntry) { entry in
            previewSheet(entry)
        }
    }

    private var header: some View {
        HStack {
            Text("Screenshot History")
                .font(.headline)
                .foregroundStyle(DesignTokens.textPrimary)
            Spacer()
            if !entries.isEmpty {
                Text("\(entries.count)")
                    .font(.caption.bold())
                    .foregroundStyle(.white)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(DesignTokens.annotationBlue)
                    .clipShape(Capsule())
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "photo.on.rectangle.angled")
                .font(.system(size: 28))
                .foregroundStyle(DesignTokens.textSecondary)
            Text("No screenshots yet")
                .font(.caption)
                .foregroundStyle(DesignTokens.textSecondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }

    private func historyRow(_ entry: ScreenshotHistoryEntry) -> some View {
        Button {
            selectedEntry = entry
        } label: {
            HStack(spacing: 8) {
                if let nsImage = NSImage(contentsOf: entry.url) {
                    Image(nsImage: nsImage)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: 48, height: 36)
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                } else {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(DesignTokens.backgroundPrimary)
                        .frame(width: 48, height: 36)
                        .overlay {
                            Image(systemName: "photo")
                                .font(.caption)
                                .foregroundStyle(DesignTokens.textSecondary)
                        }
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(formatDate(entry.date))
                        .font(.caption)
                        .foregroundStyle(DesignTokens.textPrimary)
                    Text(entry.filename)
                        .font(.caption2)
                        .foregroundStyle(DesignTokens.textSecondary)
                        .lineLimit(1)
                }

                Spacer()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func previewSheet(_ entry: ScreenshotHistoryEntry) -> some View {
        VStack(spacing: 12) {
            Text(entry.filename)
                .font(.headline)

            if let nsImage = NSImage(contentsOf: entry.url) {
                Image(nsImage: nsImage)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(maxWidth: 600, maxHeight: 400)
            }

            Text(formatDate(entry.date))
                .font(.caption)
                .foregroundStyle(.secondary)

            Button("Close") {
                selectedEntry = nil
            }
            .keyboardShortcut(.cancelAction)
        }
        .padding(20)
    }

    private func loadHistory() {
        entries = projectConnection.loadScreenshotHistory()
    }

    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d, HH:mm"
        return formatter.string(from: date)
    }
}
