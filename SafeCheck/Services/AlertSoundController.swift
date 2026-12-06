import Foundation
import AVFoundation
import AudioToolbox

/// Plays the repeating auditory alert during the "Are you OK?" window:
///   1. Tri-tone   — the classic iPhone text-message sound (system ID 1007)
///   2. Vibration  — system vibrate
///   3. Spoken     — the iPhone's built-in voice says "Are you OK?"
/// 8-second cycle: 2s tone, 1.5s vibration, 2s speech, 2.5s quiet gap.
/// All sounds are free, built into iOS, and need no bundled assets.
@MainActor
final class AlertSoundController {

    /// The classic iPhone tri-tone (text-message alert), system sound ID 1007.
    private let triToneID: SystemSoundID = 1007

    private let synthesizer = AVSpeechSynthesizer()
    private var cycleTask: Task<Void, Never>?

    init() {
        // Playback category so the spoken prompt is audible.
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
        try? AVAudioSession.sharedInstance().setActive(true)
    }

    /// Begin the repeating 8-second auditory cycle.
    func start() {
        stop()
        cycleTask = Task { [weak self] in
            while let self, !Task.isCancelled {
                // 1. Tri-tone (~2s)
                AudioServicesPlaySystemSound(self.triToneID)
                await Task.sleep(seconds: 2.0)
                guard !Task.isCancelled else { break }

                // 2. Vibration (~1.5s)
                AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
                await Task.sleep(seconds: 1.5)
                guard !Task.isCancelled else { break }

                // 3. Spoken "Are you OK?" (~2s)
                self.speak("Are you OK?")
                await Task.sleep(seconds: 2.0)
                guard !Task.isCancelled else { break }

                // 4. Quiet gap (2.5s) — completes the 8s cycle
                await Task.sleep(seconds: 2.5)
            }
        }
    }

    /// Stop the cycle immediately and cut off any speech in progress.
    func stop() {
        cycleTask?.cancel()
        cycleTask = nil
        synthesizer.stopSpeaking(at: .immediate)
    }

    private func speak(_ text: String) {
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate
        synthesizer.speak(utterance)
    }
}
