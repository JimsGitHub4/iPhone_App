import SwiftUI

/// A check-in is running; the timeout is counting down.
struct CountdownView: View {
    @EnvironmentObject var model: SafeCheckViewModel

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Text("Check-In Active")
                .font(.title2.bold())
                .foregroundStyle(.white)
            Text("Keep going — you're doing fine.")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.8))

            Text("\(max(model.secondsRemaining, 0))")
                .font(.system(size: 84, weight: .heavy, design: .rounded))
                .foregroundStyle(.green)
                .contentTransition(.numericText())

            Text("seconds until I'm asked if I'm OK")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.7))

            Spacer()
        }
        .padding(20)
    }
}
