import ScreenCaptureKit

enum SnapshotEngine {
    @MainActor static func captureSnapshot(of window: SCWindow) async throws -> CGImage {
        let filter: SCContentFilter = SCContentFilter(desktopIndependentWindow: window)

        let config: SCStreamConfiguration = SCStreamConfiguration()
        config.width = Int(window.frame.width)
        config.height = Int(window.frame.height)
        config.pixelFormat = kCVPixelFormatType_32BGRA

        let image: CGImage = try await SCScreenshotManager.captureImage(
            contentFilter: filter,
            configuration: config
        )
        return image
    }
}
