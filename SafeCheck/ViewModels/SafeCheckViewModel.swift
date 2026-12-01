import Foundation
import SwiftUI

/// The top-level state of the SafeCheck app.
enum AppPhase: Equatable {
    case welcome
    case contactSelection
    case ready          // set up + run the check-in
    case countingDown   // timeout countdown is running
    case areYouOK       // "Are you OK?" window, waiting for the user to tap I'm OK
    case alerted        // timeout elapsed, no reply -> contacts notified
    case turnedOff
}

/// Drives the whole app: phases, the timeout countdown, the "Are you OK?" window,
/// and the strobe-flash behaviour that accompanies each stage.
@MainActor
final class SafeCheckViewModel: ObservableObject {

    @Published var phase: AppPhase = .welcome

    // ---- Contact selection ----
    @Published var selectedContacts: [Contact] = []

    // ---- Timeout / check-in ----
    @Published var timeoutSeconds: Double = 30
    @Published var secondsRemaining: Int = 0
    @Published var okWindowRemaining: Int = 0

    /// Configured "Are you OK?" reply window (seconds).
    let okWindowSeconds = 30

    private let flashlight = FlashlightController.shared
    private var countdownTask: Task<Void, Never>?
    private var okWindowTask: Task<Void, Never>?
    private var strobeTask: Task<Void, Never>?

    // MARK: - Contact selection

    var canStart: Bool {
        (1...3).contains(selectedContacts.count)
    }

    func toggleContact(_ contact: Contact) {
        if let idx = selectedContacts.firstIndex(of: contact) {
            selectedContacts.remove(at: idx)
        } else if selectedContacts.count < 3 {
            selectedContacts.append(contact)
        }
    }

    func isSelected(_ contact: Contact) -> Bool {
        selectedContacts.contains(contact)
    }

    // MARK: - Navigation

    func goToContacts() {
        phase = .contactSelection
    }

    func proceedToReady() {
        phase = .ready
    }

    func cancelToWelcome() {
        stopTimers()
        flashlight.setOn(false)
        phase = .welcome
    }

    /// Turn the app off.
    func turnOff() {
        stopTimers()
        flashlight.setOn(false)
        phase = .turnedOff
    }

    func restart() {
        stopTimers()
        selectedContacts = []
        timeoutSeconds = 30
        phase = .welcome
    }

    // MARK: - Check-in lifecycle

    func startCheckIn() {
        stopTimers()
        secondsRemaining = Int(timeoutSeconds)
        phase = .countingDown
        // run a one-off demonstration strobe while the timeout counts down
        strobeTask = Task {
            await flashlight.strobe(onSeconds: 1, offSeconds: 2.5, cycles: 4)
        }
        countdownTask = Task { [weak self] in
            while let self, self.phase == .countingDown, self.secondsRemaining > 0 {
                await Task.sleep(seconds: 1)
                guard !Task.isCancelled else { return }
                self.secondsRemaining -= 1
            }
            guard let self, self.phase == .countingDown else { return }
            self.enterAreYouOK()
        }
    }

    /// User tapped "I'm OK" during the alert window.
    func confirmOK() {
        guard phase == .areYouOK else { return }
        okWindowTask?.cancel()
        strobeTask?.cancel()
        flashlight.setOn(false)
        // back to a fresh ready screen
        secondsRemaining = 0
        phase = .ready
    }

    private func enterAreYouOK() {
        phase = .areYouOK
        okWindowRemaining = okWindowSeconds
        // strobe repeatedly during the whole "Are you OK?" window
        strobeTask = Task { [weak self] in
            while let self, !Task.isCancelled {
                await self.flashlight.strobe(onSeconds: 1, offSeconds: 2.5, cycles: 1,
                                             cancelled: { self.phase != .areYouOK })
            }
            self?.flashlight.setOn(false)
        }
        okWindowTask = Task { [weak self] in
            while let self, self.phase == .areYouOK, self.okWindowRemaining > 0 {
                await Task.sleep(seconds: 1)
                guard !Task.isCancelled else { return }
                self.okWindowRemaining -= 1
            }
            guard let self, self.phase == .areYouOK else { return }
            self.timeoutForAlert()
        }
    }

    private func timeoutForAlert() {
        // no reply within the window — contacts are notified
        stopStrobe()
        flashlight.setOn(false)
        phase = .alerted
    }

    func dismissAlert() {
        stopTimers()
        flashlight.setOn(false)
        phase = .ready
    }

    // MARK: - Serial strobe burst control

    func runManualStrobe() {
        strobeTask?.cancel()
        strobeTask = Task { [weak self] in
            guard let self else { return }
            await self.flashlight.strobe(onSeconds: 1, offSeconds: 2.5, cycles: 4)
        }
    }

    // MARK: - Helpers

    private func stopStrobe() {
        strobeTask?.cancel()
        strobeTask = nil
    }

    private func stopTimers() {
        countdownTask?.cancel()
        okWindowTask?.cancel()
        countdownTask = nil
        okWindowTask = nil
    }
}
