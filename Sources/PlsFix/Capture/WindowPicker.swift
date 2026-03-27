import SwiftUI
import ScreenCaptureKit

struct WindowPicker: View {
    var onSelect: (SCWindow) -> Void

    @State private var windows: [SCWindow] = []
    @State private var isLoading: Bool = true

    var body: some View {
        Group {
            if isLoading {
                ProgressView("Loading windows...")
            } else if windows.isEmpty {
                Text("No windows found")
                    .foregroundStyle(.secondary)
            } else {
                List(windows, id: \.windowID) { window in
                    Button {
                        onSelect(window)
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "macwindow")
                                .foregroundStyle(.secondary)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(window.owningApplication?.applicationName ?? "Unknown")
                                    .font(.headline)
                                Text(window.title ?? "")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .task {
            await loadWindows()
        }
    }

    private func loadWindows() async {
        isLoading = true
        defer { isLoading = false }

        do {
            let content: SCShareableContent = try await SCShareableContent.excludingDesktopWindows(
                false,
                onScreenWindowsOnly: true
            )
            let ownBundleID: String? = Bundle.main.bundleIdentifier

            windows = content.windows.filter { window in
                guard let title: String = window.title, !title.isEmpty else {
                    return false
                }
                if let ownID: String = ownBundleID,
                   window.owningApplication?.bundleIdentifier == ownID {
                    return false
                }
                return true
            }
        } catch {
            windows = []
        }
    }
}
