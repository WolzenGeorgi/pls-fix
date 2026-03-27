import ScreenCaptureKit

enum PermissionStatus: Sendable {
    case granted
    case denied
    case unknown
}

enum PermissionManager {
    static func checkScreenRecording() async -> PermissionStatus {
        do {
            _ = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
            return .granted
        } catch {
            return .denied
        }
    }

    static func requestScreenRecording() async -> PermissionStatus {
        await checkScreenRecording()
    }
}
