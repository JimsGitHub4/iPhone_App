import Foundation
import CoreMotion
import UIKit

/// Detects physical signals that a user is OK during the "Are you OK?" window:
///   1. Motion — the phone being picked up off a table (CoreMotion accelerometer).
///   2. Volume keys — handled by `VolumeKeyCaptureView` (hardware-key responder).
///   3. Home button — iOS won't let a foreground app see the Home press, so we
///      treat *returning to the app* (foreground) as "OK".
/// All signals funnel to a single `onOK` callback; `stop()` tears down.
@MainActor
final class PresenceSensor {

    private let motion = CMMotionManager()
    private let onOK: () -> Void
    private var isRunning = false

    /// Acceleration (in g) that counts as "picked up." ~1.5x gravity is a clear
    /// nudge; tuned so a phone resting on a table never false-fires.
    private let pickupThreshold: Double = 1.4

    init(onOK: @escaping () -> Void) {
        self.onOK = onOK
    }

    /// Begin listening for motion and foreground-return (Home).
    func start() {
        guard !isRunning else { return }
        isRunning = true

        // ---- Motion (pick-up) ----
        if motion.isAccelerometerAvailable {
            motion.accelerometerUpdateInterval = 0.15
            let threshold = pickupThreshold
            motion.startAccelerometerUpdates(to: .main) { [weak self] data, _ in
                guard let self, self.isRunning, let acc = data?.acceleration else { return }
                let magnitude = sqrt(acc.x * acc.x + acc.y * acc.y + acc.z * acc.z)
                if magnitude > threshold {
                    self.fireOK()
                }
            }
        }

        // ---- Home button (fire when returning to the app) ----
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(didEnterForeground),
            name: UIApplication.willEnterForegroundNotification,
            object: nil
        )
    }

    func stop() {
        isRunning = false
        motion.stopAccelerometerUpdates()
        NotificationCenter.default.removeObserver(self)
    }

    @objc private func didEnterForeground() {
        guard isRunning else { return }
        fireOK()
    }

    private func fireOK() {
        stop()
        onOK()
    }
}
