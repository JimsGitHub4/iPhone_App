import Foundation
import AVFoundation

/// Controls the iPhone flashlight/torch and drives strobe patterns.
@MainActor
final class FlashlightController {

    static let shared = FlashlightController()

    /// False when torch is unavailable (e.g. iOS Simulator, or no camera).
    var isAvailable: Bool {
        guard let device = AVCaptureDevice.default(for: .video) else { return false }
        return device.hasTorch
    }

    private init() {}

    private func torch(_ device: AVCaptureDevice, to level: Float) -> Bool {
        do {
            try device.lockForConfiguration()
            defer { device.unlockForConfiguration() }
            if level > 0 {
                try device.setTorchModeOn(level: min(level, AVCaptureDevice.maxAvailableTorchLevel))
            } else {
                device.torchMode = .off
            }
            return true
        } catch {
            return false
        }
    }

    /// Turns the torch on (level 1.0) or off.
    func setOn(_ on: Bool) {
        guard let device = AVCaptureDevice.default(for: .video), device.hasTorch else { return }
        _ = torch(device, to: on ? 1.0 : 0)
    }

    /// Runs one strobe burst: on for `onSeconds`, off for `offSeconds`, `cycles` times.
    /// Returns once the whole burst has completed (or early if `cancelled` flips true).
    func strobe(onSeconds: Double,
                offSeconds: Double,
                cycles: Int,
                cancelled: () -> Bool = { false }) async {
        guard isAvailable else { return }
        for _ in 0..<cycles {
            if cancelled() { break }
            setOn(true)
            await Task.sleep(seconds: onSeconds)
            if cancelled() { setOn(false); break }
            setOn(false)
            await Task.sleep(seconds: offSeconds)
        }
        // ensure the torch ends off
        setOn(false)
    }
}

extension Task where Success == Never, Failure == Never {
    /// Sleep for a duration in seconds, tolerating cancellation.
    static func sleep(seconds: Double) async {
        let nanoseconds = UInt64(seconds * 1_000_000_000)
        do {
            try await Task.sleep(nanoseconds: nanoseconds)
        } catch {
            // cancelled — just return
        }
    }
}
