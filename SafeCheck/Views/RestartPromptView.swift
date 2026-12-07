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
                    model.restartMonitor()
                } label: {
                    Text("Yes")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                }
                .buttonStyle(SCButtonStyle(filled: true, theme: model.theme))
            }

            Spacer()
        }
        .padding(24)
    }
}
