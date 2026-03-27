import ScreenCaptureKit
import CoreMedia
import CoreImage

@Observable
@MainActor
final class LiveCaptureEngine: NSObject, @unchecked Sendable {
    var currentFrame: CGImage?
    var isCapturing: Bool = false
    var referenceFrame: CGImage?

    private var stream: SCStream?
    private let ciContext: CIContext = CIContext()

    func startCapture(window: SCWindow) async throws {
        stopCaptureSync()

        let filter: SCContentFilter = SCContentFilter(desktopIndependentWindow: window)

        let config: SCStreamConfiguration = SCStreamConfiguration()
        config.width = Int(window.frame.width)
        config.height = Int(window.frame.height)
        config.minimumFrameInterval = CMTime(value: 1, timescale: 15)
        config.pixelFormat = kCVPixelFormatType_32BGRA

        let newStream: SCStream = SCStream(filter: filter, configuration: config, delegate: self)
        try newStream.addStreamOutput(self, type: .screen, sampleHandlerQueue: .main)
        try await newStream.startCapture()

        stream = newStream
        isCapturing = true
    }

    func stopCapture() {
        stopCaptureSync()
    }

    func saveReferenceFrame() {
        referenceFrame = currentFrame
    }

    private func stopCaptureSync() {
        guard let activeStream: SCStream = stream else { return }
        let streamToStop: SCStream = activeStream
        stream = nil
        currentFrame = nil
        isCapturing = false
        Task {
            try? await streamToStop.stopCapture()
        }
    }
}

extension LiveCaptureEngine: SCStreamOutput {
    nonisolated func stream(
        _ stream: SCStream,
        didOutputSampleBuffer sampleBuffer: CMSampleBuffer,
        of type: SCStreamOutputType
    ) {
        guard type == .screen else { return }
        guard let pixelBuffer: CVPixelBuffer = sampleBuffer.imageBuffer else { return }

        let ciImage: CIImage = CIImage(cvPixelBuffer: pixelBuffer)
        let width: Int = CVPixelBufferGetWidth(pixelBuffer)
        let height: Int = CVPixelBufferGetHeight(pixelBuffer)
        let rect: CGRect = CGRect(x: 0, y: 0, width: width, height: height)

        guard let cgImage: CGImage = ciContext.createCGImage(ciImage, from: rect) else { return }

        Task { @MainActor [weak self] in
            self?.currentFrame = cgImage
        }
    }
}

extension LiveCaptureEngine: SCStreamDelegate {
    nonisolated func stream(_ stream: SCStream, didStopWithError error: any Error) {
        Task { @MainActor [weak self] in
            self?.isCapturing = false
            self?.currentFrame = nil
            self?.stream = nil
        }
    }
}
