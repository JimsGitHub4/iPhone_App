import SwiftUI

/// Dormant state after the user answers "No" to re-starting the Monitor.
/// Shows Continue and Turn Off App near the bottom; if neither is tapped
/// within 30 seconds, the app shuts down on its own.
struct DormantView: View {
    @EnvironmentObject var model: SafeCheckViewModel

    var body: some View {
        VStack(spacing: 20) {
            Spacer()

            Image(systemName: "moon.zzz.fill")
                .font(.system(size: 50))
                .foregroundStyle(model.theme.secondaryText)

            Text("Monitoring paused")
                .font(.title.bold())
                .foregroundStyle(model.theme.primaryText)

            Text("The app will shut down in \(model.dormantGraceSeconds) seconds if you don't choose.")
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(model.theme.secondaryText)

            Spacer()

            Button {
                model.continueFromDormant()
            } label: {
                Text("Continue")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(SCButtonStyle(filled: true, theme: model.theme))

            Button {
                model.turnOff()
            } label: {
                Text("Turn Off App")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(SCButtonStyle(filled: false, theme: model.theme))
        }
        .padding(24)
    }
}
