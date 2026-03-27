import SwiftUI
import ScreenCaptureKit

struct ContentView: View {
    @Environment(ProjectConnection.self) private var projectConnection
    @State private var permissionStatus: PermissionStatus = .unknown
    @State private var annotationStore: AnnotationStore = AnnotationStore()
    @State private var captureEngine: LiveCaptureEngine = LiveCaptureEngine()
    @State private var selectedWindow: SCWindow?
    @State private var selectedTool: AnnotationTool = .none
    @State private var showSidebar: Bool = true
    @State private var isExporting: Bool = false

    private let exportService: ExportService = ExportService()

    var body: some View {
        Group {
            switch permissionStatus {
            case .unknown:
                ProgressView("Checking permissions...")
                    .task {
                        permissionStatus = await PermissionManager.checkScreenRecording()
                    }
            case .denied:
                permissionDeniedView
            case .granted:
                mainView
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(DesignTokens.backgroundPrimary)
    }

    // MARK: - Main View

    private var mainView: some View {
        VStack(spacing: 0) {
            toolbarSection
            Divider()
            HStack(spacing: 0) {
                captureArea
                if showSidebar {
                    Divider()
                    AnnotationListView(store: annotationStore)
                }
            }
            Divider()
            statusBar
        }
        .onKeyPress(.init("p")) { selectTool(.pin); return .handled }
        .onKeyPress(.init("r")) { selectTool(.rect); return .handled }
        .onKeyPress(.init("e")) { performExport(); return .handled }
        .onKeyPress(.escape) { handleEscape(); return .handled }
        .onKeyPress(.delete) { deleteSelected(); return .handled }
    }

    // MARK: - Toolbar

    private var toolbarSection: some View {
        HStack {
            ToolbarView(
                selectedTool: $selectedTool,
                onExport: performExport,
                onClear: { annotationStore.clear() },
                onSelectFolder: { projectConnection.selectProject() }
            )

            Spacer()

            Button {
                showSidebar.toggle()
            } label: {
                Image(systemName: "sidebar.right")
                    .foregroundStyle(showSidebar ? DesignTokens.annotationBlue : DesignTokens.textSecondary)
            }
            .buttonStyle(.plain)
            .help("Toggle sidebar")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
    }

    // MARK: - Capture Area

    private var captureArea: some View {
        Group {
            if let _ = selectedWindow {
                ZStack {
                    captureImageView
                    AnnotationCanvas(store: annotationStore, currentTool: $selectedTool)
                }
                .overlay(alignment: .topLeading) {
                    Button {
                        stopCapture()
                    } label: {
                        Label("Change Window", systemImage: "arrow.uturn.backward")
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(.ultraThinMaterial)
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                    }
                    .buttonStyle(.plain)
                    .padding(8)
                }
            } else {
                WindowPicker { window in
                    startCapture(window: window)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var captureImageView: some View {
        Group {
            if let frame: CGImage = captureEngine.currentFrame {
                Image(decorative: frame, scale: 1.0)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
            } else if captureEngine.isCapturing {
                ProgressView("Capturing...")
            } else {
                Text("No capture")
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Status Bar

    private var statusBar: some View {
        HStack {
            ProjectPickerView()

            Spacer()

            if isExporting {
                ProgressView()
                    .scaleEffect(0.6)
                Text("Exporting...")
                    .font(.caption)
                    .foregroundStyle(DesignTokens.textSecondary)
            }

            Text("\(annotationStore.annotations.count) annotations")
                .font(.caption)
                .foregroundStyle(DesignTokens.textSecondary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 4)
    }

    // MARK: - Permission Denied

    private var permissionDeniedView: some View {
        VStack(spacing: 16) {
            Image(systemName: "rectangle.inset.filled.and.person.filled")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)
            Text("Screen Recording Permission Required")
                .font(.headline)
            Text("Open System Settings > Privacy & Security > Screen Recording and enable pls fix.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button("Check Again") {
                Task {
                    permissionStatus = await PermissionManager.checkScreenRecording()
                }
            }
        }
        .padding(40)
    }

    // MARK: - Actions

    private func selectTool(_ tool: AnnotationTool) {
        selectedTool = selectedTool == tool ? .none : tool
    }

    private func handleEscape() {
        if annotationStore.selectedAnnotation != nil {
            annotationStore.selectedAnnotation = nil
        } else {
            selectedTool = .none
        }
    }

    private func deleteSelected() {
        if let id: UUID = annotationStore.selectedAnnotation {
            annotationStore.delete(id: id)
        }
    }

    private func startCapture(window: SCWindow) {
        selectedWindow = window
        Task {
            try? await captureEngine.startCapture(window: window)
        }
    }

    private func stopCapture() {
        captureEngine.stopCapture()
        selectedWindow = nil
    }

    private func performExport() {
        guard let window: SCWindow = selectedWindow,
              projectConnection.isConnected,
              !annotationStore.annotations.isEmpty else { return }

        isExporting = true
        Task {
            defer { isExporting = false }
            do {
                let snapshot: CGImage = try await SnapshotEngine.captureSnapshot(of: window)
                try await exportService.export(
                    annotations: annotationStore.annotations,
                    captureImage: snapshot,
                    window: window,
                    projectConnection: projectConnection
                )
            } catch {
                // Export failed silently for now
            }
        }
    }
}
