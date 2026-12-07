import SwiftUI

/// The 2-minute pause after a valid "I'm OK" response. Shows a prominent
/// circular progress ring (option C) with the digital seconds in the centre;
/// the ring depletes as the time counts down to 0.
struct RestartCountdownView: View {
    @EnvironmentObject var model: SafeCheckViewModel

    /// Ring progress 1.0 (full) -> 0.0 (empty) as the pause counts down.
    private var progress: Double {
        guard model.restartPauseSeconds > 0 else { return 0 }
        return Double(model.restartSecondsRemaining) / Double(model.restartPauseSeconds)
    }

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            Text("Pause")
                .font(.title2.bold())
                .foregroundStyle(model.theme.primaryText)

            Text("You're OK. Taking a short break before asking about re-starting the Monitor.")
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(model.theme.secondaryText)

            // ---- Circular progress ring with digital countdown in the centre ----
            ZStack {
                Circle()
                    .stroke(model.theme.card, lineWidth: 14)

                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(model.theme.accent,
                            style: StrokeStyle(lineWidth: 14, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 1), value: model.restartSecondsRemaining)

                Text("\(model.restartSecondsRemaining)")
                    .font(.system(size: 64, weight: .heavy))
                    .foregroundStyle(model.theme.primaryText)
                    .monospacedDigit()
            }
            .frame(width: 220, height: 220)

            Text("seconds until we ask about re-starting")
                .font(.caption)
                .foregroundStyle(model.theme.secondaryText)

            Spacer()
        }
        .padding(24)
    }
}
