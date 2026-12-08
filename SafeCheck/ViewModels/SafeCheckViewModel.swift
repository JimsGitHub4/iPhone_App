import Foundation
import SwiftUI

/// The top-level state of the SafeCheck app.
enum AppPhase: Equatable {
    case welcome
    case contactSelection
    case okGuidance     // one-time "ways to say I'm OK" note after contacts are picked
    case ready          // set up + run the check-in
    case countingDown   // timeout countdown is running
    case areYouOK       // "Are you OK?" window, waiting for the user to tap I'm OK
    case alerted        // timeout elapsed, no reply -> contacts notified
    case restartCountdown  // 2-min pause after "I'm OK" before asking to re-start
    case restartPrompt     // "Do you want to Re-Start the Monitoring?" Yes/No
    case dormant           // after "No": Continue / Turn Off App, 30s auto-shutdown
    case turnedOff
}

/// Semantic colour tokens so every screen renders correctly in light and dark mode.
struct AppTheme {
    let background: Color
    let card: Color
    let primaryText: Color
    let secondaryText: Color
    let accent: Color
    let accentFill: Color
    let alertText: Color   // the red "Are you OK?" heading

    static let dark = AppTheme(
        background: Color(red: 0.05, green: 0.06, blue: 0.09),
        card: Color(red: 1, green: 1, blue: 1).opacity(0.06),
        primaryText: Color(red: 1, green: 1, blue: 1),
        secondaryText: Color(red: 1, green: 1, blue: 1).opacity(0.82),
        accent: Color(red: 0.20, green: 0.85, blue: 0.55),
        accentFill: Color(red: 0.20, green: 0.85, blue: 0.55).opacity(0.18),
        alertText: Color(red: 1, green: 0.18, blue: 0.18)
    )

    static let light = AppTheme(
        background: Color(red: 0.96, green: 0.97, blue: 0.98),
        card: Color(red: 0, green: 0, blue: 0).opacity(0.05),
        primaryText: Color(red: 0.10, green: 0.12, blue: 0.16),
        secondaryText: Color(red: 0.10, green: 0.12, blue: 0.16).opacity(0.72),
        accent: Color(red: 0.05, green: 0.55, blue: 0.32),
        accentFill: Color(red: 0.05, green: 0.55, blue: 0.32).opacity(0.12),
        alertText: Color(red: 0.78, green: 0.05, blue: 0.05)
    )
}

/// Three-way appearance selection.
enum AppearanceMode: String, CaseIterable {
    case dark
    case light
    case system
}

/// How we're allowed to read the user's contacts.
enum ContactsPermission {
    case notDetermined
    case authorized      // full access
    case limited         // iOS 18+: only selected contacts shared
    case denied
}

/// Drives the whole app: phases, the timeout countdown, the "Are you OK?" window,
/// and the strobe-flash behaviour that accompanies each stage.
@MainActor
final class SafeCheckViewModel: ObservableObject {

    @Published var phase: AppPhase = .welcome

    // ---- Appearance (three-way) ----
    @Published var appearance: AppearanceMode = .dark

    /// Latest resolved appearance of the phone itself (set from ContentView via
    /// the system colorScheme) — used only when appearance == .system.
    @Published var systemIsDark: Bool = true

    /// True when the app should render dark.
    var isDark: Bool {
        switch appearance {
        case .dark: return true
        case .light: return false
        case .system: return systemIsDark
        }
    }

    /// Semantic colours for the currently-resolved appearance.
    var theme: AppTheme { isDark ? .dark : .light }

    /// Cycles the appearance: Dark -> Light -> System -> Dark.
    func cycleAppearance() {
        switch appearance {
        case .dark: appearance = .light
        case .light: appearance = .system
        case .system: appearance = .dark
        }
    }

    // ---- Contact selection ----
    @Published var selectedContacts: [Contact] = []

    // ---- Timeout / check-in ----
        @Published var timeoutSeconds: Double = 30
        @Published var secondsRemaining: Int = 0
        @Published var okWindowRemaining: Int = 0

        /// Configured "Are you OK?" reply window (seconds).
        let okWindowSeconds = 30

        // ---- Re-Start pause (after a valid "I'm OK") ----
        /// 30-second pause before asking whether to re-start the Monitor.
        let restartPauseSeconds = 30
        @Published var restartSecondsRemaining: Int = 0
        /// 30s grace in the dormant state before the app shuts down on its own.
        let dormantGraceSeconds = 30

        // ---- Auto-restart cap (Option A) ----
        /// Max consecutive automatic Monitor restarts per manual start. Once a
        /// full run reaches this cap, the restart prompt's default flips from
        /// "Yes" (restart) to "stand down" — breaking the silent loop.
        let restartAutoCap = 1
        /// Seconds the restart prompt waits, with no user choice, before it
        /// auto-selects the current default.
        let restartDefaultSeconds = 30
        /// Counts auto-selected "Yes" restarts since the last manual Start.
        @Published var consecAutoRestarts = 0
        private var restartDefaultTask: Task<Void, Never>?
        private var restartDefaultDeadline: Date?

        private let flashlight = FlashlightController.shared
        private var countdownTask: Task<Void, Never>?
        private var okWindowTask: Task<Void, Never>?
        private var strobeTask: Task<Void, Never>?
        private var presenceSensor: PresenceSensor?
        private var alertSound: AlertSoundController?
        private var restartTask: Task<Void, Never>?
        private var dormantTask: Task<Void, Never>?
        /// When the dormant auto-shutdown should fire (nil when not dormant).
        /// Used to catch up if the app was backgrounded past the deadline.
        private var dormantDeadline: Date?

    /// Whether the one-time "ways to say I'm OK" guidance has been shown.
    var hasSeenOKGuidance: Bool {
        get { UserDefaults.standard.bool(forKey: "hasSeenOKGuidance") }
        set { UserDefaults.standard.set(newValue, forKey: "hasSeenOKGuidance") }
    }

    /// Whether the user has tapped Continue at least once. Drives the
    /// "Why SafeCheck asks" notice: it shows on first load (permission not
    /// determined) and again after the user has continued (and after restart).
    var hasContinuedOnce: Bool {
        get { UserDefaults.standard.bool(forKey: "hasContinuedOnce") }
        set { UserDefaults.standard.set(newValue, forKey: "hasContinuedOnce") }
    }

    /// True when the "Why SafeCheck asks" notice should be visible:
    /// first-time (permission not yet decided) or after the user has
    /// continued at least once (covers contact changes + app restarts).
    var shouldShowShareGuidance: Bool {
        contactsPermission == .notDetermined || hasContinuedOnce
    }

    /// QA hook: if launched with SAFECHECK_PHASE=areYouOK (etc.), start on that
    /// screen directly, so each screen can be tested without tapping through.
    /// E.g. xcrun simctl launch booted com.jimsdigitaljourney.SafeCheck \
    ///      --env SAFECHECK_PHASE=areYouOK
    init() {
        if let raw = ProcessInfo.processInfo.environment["SAFECHECK_PHASE"] {
            switch raw {
            case "areYouOK":
                phase = .areYouOK
                okWindowRemaining = okWindowSeconds
            case "alerted":
                phase = .alerted
            case "countdown":
                phase = .countingDown
                secondsRemaining = 5
            case "ready":
                phase = .ready
                selectedContacts = Array(Contact.dummyTestList.prefix(2))
            case "okGuidance":
                            phase = .okGuidance
                        case "contactSelection":
                            phase = .contactSelection
                        case "restartCountdown":
                            phase = .restartCountdown
                            restartSecondsRemaining = restartPauseSeconds
                        case "restartPrompt":
                            phase = .restartPrompt
                            // start the auto-default timer so the QA screen
                            // actually auto-selects after the window
                            startRestartDefaultTimer()
                        case "restartPromptAtCap":
                            consecAutoRestarts = restartAutoCap   // simulate cap reached
                            phase = .restartPrompt
                            startRestartDefaultTimer()
                        case "dormant":
                            declineRestart()   // QA: start the real dormant task
                        default:
                            break
            }
        }
        if let theme = ProcessInfo.processInfo.environment["SAFECHECK_THEME"],
           let mode = AppearanceMode(rawValue: theme) {
            appearance = mode
        }
    }

    // MARK: - Contact selection

    /// Real contacts loaded after permission is granted.
    @Published var realContacts: [Contact] = []
    /// Whether we can read contacts, and what to show in the picker.
    @Published var contactsPermission: ContactsPermission = .notDetermined

    /// List the picker shows — the loaded real contacts when we have any
    /// access (full or iOS 18 limited), falling back to the dummy test list
    /// only when permission is not granted.
    var pickerContacts: [Contact] {
        (contactsPermission == .authorized || contactsPermission == .limited)
            ? realContacts : Contact.dummyTestList
    }

    /// The contacts framework service.
    private var contactsService = ContactsService()

    var canStart: Bool {
        (1...3).contains(selectedContacts.count)
    }

    /// Toggle one contact on/off. Selection is keyed by the contact's unique
    /// `id`, never by comparing the whole struct — so two contacts that happen
    /// to share a name/number still select independently, and re-fetched
    /// contact objects behave identically. Allows 1, 2, or 3 selections.
    /// When 3 are already selected and a NEW contact is tapped, the oldest
    /// selection is automatically replaced (option #1) with a confirmation.
    func toggleContact(_ contact: Contact) {
        if let idx = selectedContacts.firstIndex(where: { $0.id == contact.id }) {
            selectedContacts.remove(at: idx)
            replacementMessage = nil
        } else if selectedContacts.count < 3 {
            selectedContacts.append(contact)
            replacementMessage = nil
        } else {
            // Full (3 selected): replace the oldest with the new one.
            let replaced = selectedContacts.removeFirst()
            selectedContacts.append(contact)
            replacementMessage = "Replaced \(replaced.name) with \(contact.name)"
        }
    }

    /// Brief confirmation shown when a full selection auto-replaces a contact.
    @Published var replacementMessage: String?

    func isSelected(_ contact: Contact) -> Bool {
        selectedContacts.contains { $0.id == contact.id }
    }

    /// Called when the picker appears. Refreshes permission and loads contacts.
    /// Both full (authorized) and iOS 18 limited access let us read names.
    func prepareContacts() async {
        contactsPermission = contactsService.permission
        if contactsPermission == .authorized || contactsPermission == .limited {
            await loadRealContacts()
        }
    }

    /// Re-request permission (e.g. after the user returns from Settings).
    /// IMPORTANT: re-read the REAL status after the dialog. iOS "Not Now"
    /// returns not-granted but leaves the status .notDetermined (ask again
    /// later) — only "Don't Allow" makes it .denied. iOS 18's "Select
    /// Contacts" flow returns .limited, which we treat as having access.
    func requestContactsPermission() async {
        let granted = await contactsService.requestPermission()
        contactsPermission = contactsService.permission
        if granted {
            await loadRealContacts()
        }
    }

    private func loadRealContacts() async {
        realContacts = await contactsService.fetchContacts()
    }

    // MARK: - Navigation

    func goToContacts() {
        phase = .contactSelection
    }

    func proceedToReady() {
        // Mark that the user has continued at least once — this makes the
        // "Why SafeCheck asks" notice reappear on later visits/restarts.
        hasContinuedOnce = true
        // Show the one-time "ways to say I'm OK" note the first time the
        // user finishes picking contacts; after that, go straight to Ready.
        if !hasSeenOKGuidance {
            hasSeenOKGuidance = true
            phase = .okGuidance
        } else {
            phase = .ready
        }
    }

    /// Dismisses the one-time guidance note and proceeds to the Ready screen.
    func dismissOKGuidance() {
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
        dormantDeadline = nil
        NotificationCenter.default.removeObserver(self, name: UIApplication.didBecomeActiveNotification, object: nil)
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
        // NOTE: no strobe here — the light stays OFF during the Monitor
        // period. The flash only runs during the "Are you OK?" window
        // (see enterAreYouOK).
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

    /// User tapped "I'm OK" (or a physical signal fired) during the alert window.
    func confirmOK() {
        guard phase == .areYouOK else { return }
        okWindowTask?.cancel()
        strobeTask?.cancel()
        presenceSensor?.stop()
        presenceSensor = nil
        alertSound?.stop()
        alertSound = nil
        flashlight.setOn(false)
        // A valid "I'm OK" starts a 2-minute pause, then asks whether to
        // re-start the Monitor.
        secondsRemaining = 0
        startRestartPause()
    }

    /// Begins the 2-minute pause after a valid "I'm OK" response.
    private func startRestartPause() {
        restartSecondsRemaining = restartPauseSeconds
        phase = .restartCountdown
        restartTask = Task { [weak self] in
            while let self, self.phase == .restartCountdown, self.restartSecondsRemaining > 0 {
                await Task.sleep(seconds: 1)
                guard !Task.isCancelled else { return }
                self.restartSecondsRemaining -= 1
            }
            guard let self, self.phase == .restartCountdown else { return }
            self.phase = .restartPrompt
            // Show Yes/No AND start the auto-default timer. If the user does
            // nothing for `restartDefaultSeconds`, the current default is
            // auto-selected (Yes while under the cap, stand-down at the cap).
            self.startRestartDefaultTimer()
        }
    }

    /// Starts the restart-prompt auto-default timer (with a deadline so the
    /// default still fires correctly if the app was backgrounded).
    private func startRestartDefaultTimer() {
        cancelRestartDefaultTimer()
        restartDefaultDeadline = Date().addingTimeInterval(TimeInterval(restartDefaultSeconds))
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(restartDefaultForegroundCheck),
            name: UIApplication.didBecomeActiveNotification,
            object: nil
        )
        restartDefaultTask = Task { [weak self] in
            await Task.sleep(seconds: Double(self?.restartDefaultSeconds ?? 30))
            guard let self, self.phase == .restartPrompt else { return }
            self.autoSelectRestartDefault()
        }
    }

    /// If the app was backgrounded past the restart-default deadline, apply
    /// the default as soon as it returns to the foreground.
    @objc private func restartDefaultForegroundCheck() {
        guard phase == .restartPrompt,
              let deadline = restartDefaultDeadline,
              Date() >= deadline else { return }
        autoSelectRestartDefault()
    }

    /// Auto-selects the prompt's current default: "Yes" (restart) while under
    /// the cap, or "stand down" (dormant) once the cap is reached.
    private func autoSelectRestartDefault() {
        guard phase == .restartPrompt else { return }
        if consecAutoRestarts < restartAutoCap {
            consecAutoRestarts += 1
            restart(auto: true)
        } else {
            declineRestart()
        }
    }

    private func cancelRestartDefaultTimer() {
        restartDefaultTask?.cancel()
        restartDefaultTask = nil
        restartDefaultDeadline = nil
        NotificationCenter.default.removeObserver(self, name: UIApplication.didBecomeActiveNotification, object: nil)
    }

    /// "Yes" — re-start the Monitor with the previously selected timeout.
    /// `auto` marks a silent auto-selected default; manual Yes resets the cap.
    func restart(auto: Bool = false) {
        cancelRestartDefaultTimer()
        restartTask?.cancel()
        restartTask = nil
        if !auto {
            consecAutoRestarts = 0   // explicit user choice resets the chain
        }
        startCheckIn()
    }

    /// Manual "Start Monitor" from the Ready screen — a fresh start resets the
    /// auto-restart counter.
    func startMonitor() {
        consecAutoRestarts = 0
        startCheckIn()
    }

    /// "No" — the app goes dormant: Continue / Turn Off App, with a 30s
    /// auto-shutdown grace if the user does nothing.
    func declineRestart() {
        cancelRestartDefaultTimer()   // stop any pending auto-default
        restartTask?.cancel()
        restartTask = nil
        phase = .dormant
        // Record the shutdown deadline so we can catch up if the app is
        // backgrounded (Task.sleep freezes while suspended).
        dormantDeadline = Date().addingTimeInterval(TimeInterval(dormantGraceSeconds))
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(dormantForegroundCheck),
            name: UIApplication.didBecomeActiveNotification,
            object: nil
        )
        dormantTask = Task { [weak self] in
            await Task.sleep(seconds: Double(self?.dormantGraceSeconds ?? 30))
            guard let self, self.phase == .dormant else { return }
            self.turnOff()
        }
    }

    /// If the app was backgrounded past the dormant deadline, shut down as
    /// soon as it returns to the foreground (the sleep task froze meanwhile).
    @objc private func dormantForegroundCheck() {
        guard phase == .dormant,
              let deadline = dormantDeadline,
              Date() >= deadline else { return }
        turnOff()
    }

    /// "Continue" from the dormant state — back to the Home (Ready) screen.
    func continueFromDormant() {
        dormantTask?.cancel()
        dormantTask = nil
        dormantDeadline = nil
        NotificationCenter.default.removeObserver(self, name: UIApplication.didBecomeActiveNotification, object: nil)
        phase = .ready
    }

    private func enterAreYouOK() {
        phase = .areYouOK
        okWindowRemaining = okWindowSeconds
        // Listen for any physical "I'm OK" signal: motion (pick-up), volume
        // keys (handled by the view), or returning to the app (Home button).
        presenceSensor?.stop()
        presenceSensor = PresenceSensor { [weak self] in self?.confirmOK() }
        presenceSensor?.start()
        // Auditory alert: tri-tone -> vibration -> spoken "Are you OK?",
        // repeating on an 8-second cycle for the whole window.
        alertSound?.stop()
        alertSound = AlertSoundController()
        alertSound?.start()
        // Strobe repeatedly during the whole "Are you OK?" window.
        // CRITICAL: only start the loop when the torch is available. On the
        // simulator there is no camera, so strobe() returns immediately — a
        // `while !isCancelled { await strobe() }` loop would then spin the
        // MainActor without ever suspending and freeze the UI black.
        if flashlight.isAvailable {
            strobeTask = Task { [weak self] in
                while let self, !Task.isCancelled {
                    await self.flashlight.strobe(onSeconds: 1, offSeconds: 2.5, cycles: 1,
                                                 cancelled: { self.phase != .areYouOK })
                }
                self?.flashlight.setOn(false)
            }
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
        presenceSensor?.stop()
        presenceSensor = nil
        alertSound?.stop()
        alertSound = nil
        flashlight.setOn(false)
        phase = .alerted
    }

    func dismissAlert() {
        stopTimers()
        presenceSensor?.stop()
        presenceSensor = nil
        alertSound?.stop()
        alertSound = nil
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
        restartTask?.cancel()
        dormantTask?.cancel()
        countdownTask = nil
        okWindowTask = nil
        restartTask = nil
        dormantTask = nil
    }
}
