import SwiftUI
import ScreenCaptureKit
import UniformTypeIdentifiers
import PlsFixCore

struct ContentView: View {
    @Environment(ProjectConnection.self) private var projectConnection
    @State private var permissionStatus: PermissionStatus = .unknown
    @State private var annotationStore: AnnotationStore = AnnotationStore()
    @State private var captureEngine: LiveCaptureEngine = LiveCaptureEngine()
    @State private var selectedWindow: SCWindow?
    @State private var selectedTool: AnnotationTool = .none
    @State private var defaultComment: String = ""
    @State private var showSidebar: Bool = true
    @State private var showHistory: Bool = false
    @State private var isExporting: Bool = false
    @State private var isDropTargeted: Bool = false
    @State private var zoomScale: CGFloat = 1.0
    @State private var lastZoomScale: CGFloat = 1.0
    @State private var panOffset: CGSize = .zero
    @State private var lastPanOffset: CGSize = .zero
    @State private var showDiff: Bool = false
    @State private var autoCaptureEngine: AutoCaptureEngine = AutoCaptureEngine()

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
                    if showHistory {
                        ScreenshotHistoryView()
                    } else {
                        AnnotationListView(store: annotationStore)
                    }
                }
            }
            Divider()
            statusBar
        }
        .onKeyPress(.init("p")) { selectTool(.pin); return .handled }
        .onKeyPress(.init("r")) { selectTool(.rect); return .handled }
        .onKeyPress(.init("a")) { selectTool(.arrow); return .handled }
        .onKeyPress(.init("f")) { selectTool(.freehand); return .handled }
        .onKeyPress(.init("e")) { performExport(); return .handled }
        .onKeyPress(characters: .init(charactersIn: "e"), phases: .down) { press in
            guard press.modifiers.contains(.command), press.modifiers.contains(.shift) else { return .ignored }
            performExport()
            return .handled
        }
        .onKeyPress(.escape) { handleEscape(); return .handled }
        .onKeyPress(.delete) { deleteSelected(); return .handled }
        .onKeyPress(characters: .init(charactersIn: "="), phases: .down) { press in
            guard press.modifiers.contains(.command) else { return .ignored }
            zoomIn(); return .handled
        }
        .onKeyPress(characters: .init(charactersIn: "+"), phases: .down) { press in
            guard press.modifiers.contains(.command) else { return .ignored }
            zoomIn(); return .handled
        }
        .onKeyPress(characters: .init(charactersIn: "-"), phases: .down) { press in
            guard press.modifiers.contains(.command) else { return .ignored }
            zoomOut(); return .handled
        }
        .onKeyPress(characters: .init(charactersIn: "0"), phases: .down) { press in
            guard press.modifiers.contains(.command) else { return .ignored }
            resetZoom(); return .handled
        }
        .onKeyPress(characters: .init(charactersIn: "z"), phases: .down) { press in
            guard press.modifiers.contains(.command) else { return .ignored }
            annotationStore.undo()
            return .handled
        }
    }

    // MARK: - Toolbar

    private var toolbarSection: some View {
        HStack {
            ToolbarView(
                selectedTool: $selectedTool,
                onExport: performExport,
                onClear: { annotationStore.clear() },
                onSelectFolder: { projectConnection.selectProject() },
                onTemplate: { template in
                    selectedTool = template.toolType
                    defaultComment = template.comment
                }
            )

            Spacer()

            Button {
                captureEngine.saveReferenceFrame()
            } label: {
                Image(systemName: "camera.badge.clock")
                    .foregroundStyle(captureEngine.referenceFrame != nil ? DesignTokens.annotationBlue : DesignTokens.textSecondary)
            }
            .buttonStyle(.plain)
            .help("Save Reference Frame")
            .disabled(captureEngine.currentFrame == nil)

            Button {
                showDiff.toggle()
            } label: {
                Image(systemName: "square.split.2x1")
                    .foregroundStyle(showDiff ? DesignTokens.annotationBlue : DesignTokens.textSecondary)
            }
            .buttonStyle(.plain)
            .help("Diff Overlay")

            Button {
                if autoCaptureEngine.isEnabled {
                    autoCaptureEngine.stop()
                } else if let window: SCWindow = selectedWindow {
                    autoCaptureEngine.start(window: window)
                }
            } label: {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: "arrow.clockwise.circle")
                        .foregroundStyle(autoCaptureEngine.isEnabled ? DesignTokens.annotationBlue : DesignTokens.textSecondary)
                    if autoCaptureEngine.changeDetected {
                        Circle()
                            .fill(.orange)
                            .frame(width: 6, height: 6)
                            .offset(x: 2, y: -2)
                    }
                }
            }
            .buttonStyle(.plain)
            .help(autoCaptureEngine.isEnabled ? "Stop Auto-Capture" : "Start Auto-Capture")
            .disabled(selectedWindow == nil)

            Button {
                showHistory.toggle()
                if showHistory { showSidebar = true }
            } label: {
                Image(systemName: "clock.arrow.circlepath")
                    .foregroundStyle(showHistory ? DesignTokens.annotationBlue : DesignTokens.textSecondary)
            }
            .buttonStyle(.plain)
            .help("Screenshot History")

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
                    if showDiff, let ref: CGImage = captureEngine.referenceFrame, let current: CGImage = captureEngine.currentFrame {
                        DiffOverlayView(referenceImage: ref, currentImage: current)
                    } else {
                        captureImageView
                        AnnotationCanvas(store: annotationStore, currentTool: $selectedTool, defaultComment: $defaultComment)
                    }
                }
                .scaleEffect(zoomScale)
                .offset(panOffset)
                .clipped()
                .gesture(magnifyGesture)
                .gesture(panGesture)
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
                .overlay(alignment: .bottomTrailing) {
                    if zoomScale != 1.0 {
                        Text("\(Int(zoomScale * 100))%")
                            .font(.caption2.monospacedDigit())
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(.ultraThinMaterial)
                            .clipShape(RoundedRectangle(cornerRadius: 4))
                            .padding(8)
                    }
                }
            } else {
                WindowPicker { window in
                    startCapture(window: window)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var magnifyGesture: some Gesture {
        MagnifyGesture()
            .onChanged { value in
                let newScale: CGFloat = lastZoomScale * value.magnification
                zoomScale = min(max(newScale, 0.5), 5.0)
            }
            .onEnded { _ in
                lastZoomScale = zoomScale
                if zoomScale == 1.0 {
                    panOffset = .zero
                    lastPanOffset = .zero
                }
            }
    }

    private var panGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                guard selectedTool == .none else { return }
                panOffset = CGSize(
                    width: lastPanOffset.width + value.translation.width,
                    height: lastPanOffset.height + value.translation.height
                )
            }
            .onEnded { _ in
                guard selectedTool == .none else { return }
                lastPanOffset = panOffset
            }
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
        .onDrop(of: [UTType.fileURL], isTargeted: $isDropTargeted) { providers in
            guard let provider: NSItemProvider = providers.first else { return false }
            _ = provider.loadObject(ofClass: URL.self) { url, _ in
                if let url: URL = url {
                    DispatchQueue.main.async {
                        _ = projectConnection.connectProject(url: url)
                    }
                }
            }
            return true
        }
        .overlay(
            RoundedRectangle(cornerRadius: 4)
                .strokeBorder(isDropTargeted ? DesignTokens.annotationBlue : Color.clear, lineWidth: 2)
        )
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

    private func zoomIn() {
        zoomScale = min(zoomScale + 0.25, 5.0)
        lastZoomScale = zoomScale
    }

    private func zoomOut() {
        zoomScale = max(zoomScale - 0.25, 0.5)
        lastZoomScale = zoomScale
        if zoomScale == 1.0 {
            panOffset = .zero
            lastPanOffset = .zero
        }
    }

    private func resetZoom() {
        zoomScale = 1.0
        lastZoomScale = 1.0
        panOffset = .zero
        lastPanOffset = .zero
    }

    private func stopCapture() {
        captureEngine.stopCapture()
        autoCaptureEngine.stop()
        selectedWindow = nil
        showDiff = false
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
