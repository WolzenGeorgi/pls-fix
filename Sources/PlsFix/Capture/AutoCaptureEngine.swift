import ScreenCaptureKit
import CoreGraphics

@Observable
@MainActor
final class AutoCaptureEngine {
    var isEnabled: Bool = false
    var captureInterval: TimeInterval = 30.0
    var lastCaptureTime: Date?
    var changeDetected: Bool = false

    private var previousFrame: CGImage?
    private var timer: Task<Void, Never>?

    func start(window: SCWindow) {
        stop()
        isEnabled = true
        timer = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(self?.captureInterval ?? 30))
                guard !Task.isCancelled else { break }
                await self?.captureAndCompare(window: window)
            }
        }
    }

    func stop() {
        timer?.cancel()
        timer = nil
        isEnabled = false
        changeDetected = false
        previousFrame = nil
    }

    private func captureAndCompare(window: SCWindow) async {
        do {
            let snapshot: CGImage = try await SnapshotEngine.captureSnapshot(of: window)
            lastCaptureTime = Date()

            if let previous: CGImage = previousFrame {
                changeDetected = framesAreDifferent(previous, snapshot)
            }
            previousFrame = snapshot
        } catch {
            // Capture failed, skip this cycle
        }
    }

    private func framesAreDifferent(_ a: CGImage, _ b: CGImage, threshold: Double = 0.01) -> Bool {
        let size: Int = 64
        let bytesPerPixel: Int = 4
        let bytesPerRow: Int = size * bytesPerPixel
        let totalBytes: Int = bytesPerRow * size

        guard let colorSpace: CGColorSpace = CGColorSpace(name: CGColorSpace.sRGB) else { return true }

        var dataA: [UInt8] = [UInt8](repeating: 0, count: totalBytes)
        var dataB: [UInt8] = [UInt8](repeating: 0, count: totalBytes)

        guard let ctxA: CGContext = CGContext(
            data: &dataA,
            width: size,
            height: size,
            bitsPerComponent: 8,
            bytesPerRow: bytesPerRow,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return true }

        guard let ctxB: CGContext = CGContext(
            data: &dataB,
            width: size,
            height: size,
            bitsPerComponent: 8,
            bytesPerRow: bytesPerRow,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return true }

        let rect: CGRect = CGRect(x: 0, y: 0, width: size, height: size)
        ctxA.draw(a, in: rect)
        ctxB.draw(b, in: rect)

        var diffCount: Int = 0
        let totalPixels: Int = size * size
        let pixelThreshold: Int = 30

        for i in stride(from: 0, to: totalBytes, by: bytesPerPixel) {
            let rDiff: Int = abs(Int(dataA[i]) - Int(dataB[i]))
            let gDiff: Int = abs(Int(dataA[i + 1]) - Int(dataB[i + 1]))
            let bDiff: Int = abs(Int(dataA[i + 2]) - Int(dataB[i + 2]))
            if rDiff > pixelThreshold || gDiff > pixelThreshold || bDiff > pixelThreshold {
                diffCount += 1
            }
        }

        return Double(diffCount) / Double(totalPixels) > threshold
    }
}
