import SwiftUI

/// Pop-up shown when the 2-minute pause reaches 0: asks whether to re-start
/// the Monitor. Yes re-starts with the previously selected timeout; No sends
/// the app dormant (Continue / Turn Off App).
struct RestartPromptView: View {
    @EnvironmentObject var model: SafeCheckViewModel

    var body: some View {
        VStack(spacing: 20) {
            Spacer()

            Image(systemName: "arrow.clockwise.circle.fill")
                .font(.system(size: 60))
                .foregroundStyle(model.theme.accent)

            Text("Do you want to Re-Start the Monitoring?")
                .font(.title2.bold())
                .multilineTextAlignment(.center)
                .foregroundStyle(model.theme.primaryText)
                .padding(16)
                .frame(maxWidth: .infinity)
                .background(RoundedRectangle(cornerRadius: 14).fill(model.theme.card))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(model.theme.accent.opacity(0.5), lineWidth: 1))

            HStack(spacing: 12) {
                Button {
                    model.declineRestart()
                } label: {
                    Text("No")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                }
                .buttonStyle(SCButtonStyle(filled: false, theme: model.theme))

                Button {
                    model.restart()
                } label: {
                    Text("Yes")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                }
                .buttonStyle(SCButtonStyle(filled: true, theme: model.theme))
            }

            // Tells the user which choice will be auto-selected if they do
            // nothing for the default window. Flips to "pausing" once the
            // auto-restart cap is reached (breaks the silent loop).
            Text(defaultHint)
                .font(.caption)
                .multilineTextAlignment(.center)
                .foregroundStyle(model.theme.secondaryText)

            Spacer()
        }
        .padding(24)
    }

    private var defaultHint: String {
        let seconds = model.restartDefaultSeconds
        if model.consecAutoRestarts >= model.restartAutoCap {
            return "If you don't choose, monitoring will pause automatically in \(seconds)s."
        }
        return "If you don't choose, the Monitor will re-start automatically in \(seconds)s."
    }
}
