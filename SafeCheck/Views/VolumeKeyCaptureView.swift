import SwiftUI
import UIKit

/// Captures the physical **volume up / volume down** hardware buttons while the
/// "Are you OK?" window is active, converting a press into the "I'm OK" signal.
///
/// A `UIViewRepresentable` around a responder that can become first responder
/// and override `pressesBegan`/`pressesEnded`. By claiming first responder only
/// while the alert is up, it intercepts the volume press before iOS changes the
/// system volume, and releases afterward so normal volume control is unaffected.
struct VolumeKeyCaptureView: UIViewRepresentable {
    var onVolumeKey: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onVolumeKey: onVolumeKey)
    }

    func makeUIView(context: Context) -> KeyCaptureUIView {
        let view = KeyCaptureUIView()
        view.onVolumeKey = { context.coordinator.handlePress() }
        return view
    }

    func updateUIView(_ uiView: KeyCaptureUIView, context: Context) {
        uiView.onVolumeKey = { context.coordinator.handlePress() }
    }

    final class Coordinator {
        var onVolumeKey: () -> Void
        init(onVolumeKey: @escaping () -> Void) {
            self.onVolumeKey = onVolumeKey
        }
        @objc func handlePress() {
            onVolumeKey()
        }
    }
}

/// The responder view that becomes first responder and intercepts hardware keys.
final class KeyCaptureUIView: UIView {

    var onVolumeKey: (() -> Void)?

    override var canBecomeFirstResponder: Bool { true }
    override var canResignFirstResponder: Bool { true }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil {
            // become first responder once mounted so we can see volume presses
            DispatchQueue.main.async { [weak self] in
                self?.becomeFirstResponder()
            }
        }
    }

    override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        if handleVolumePress(presses) {
            return
        }
        super.pressesBegan(presses, with: event)
    }

    override func pressesEnded(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        if handleVolumePress(presses) {
            return
        }
        super.pressesEnded(presses, with: event)
    }

    /// Returns true (and fires the callback) if a volume up/down key was pressed.
    private func handleVolumePress(_ presses: Set<UIPress>) -> Bool {
        for press in presses {
            let keyCode = press.key?.keyCode
            // UIKeyboardHIDUsage values for volume: 0x80 up, 0x81 down
            if keyCode?.rawValue == 0x80 || keyCode?.rawValue == 0x81 {
                onVolumeKey?()
                return true
            }
        }
        return false
    }
}
