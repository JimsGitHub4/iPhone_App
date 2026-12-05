import SwiftUI

/// One-time note shown right after the user picks their contacts, informing
/// them of the ways to say "I'm OK" during a check-in. Shown only once.
struct OKGuidanceView: View {
    @EnvironmentObject var model: SafeCheckViewModel

    var body: some View {
        VStack(spacing: 20) {
            Spacer()

            Image(systemName: "checkmark.shield.fill")
                .font(.system(size: 60))
                .foregroundStyle(Color(red: 0.16, green: 0.51, blue: 0.92))

            Text("How to say \"I'm OK\"")
                .font(.title.bold())
                .foregroundStyle(model.theme.primaryText)

            Text("During a check-in alert, you can reply by:\n\n"
                 + "• Tapping anywhere on the screen, or\n"
                 + "• Pressing the Volume Up or Volume Down button, or\n"
                 + "• Tapping the Home button (then coming back to the app).")
                .font(.title3)
                .multilineTextAlignment(.leading)
                .foregroundStyle(model.theme.secondaryText)

            Spacer()

            Button {
                model.dismissOKGuidance()
            } label: {
                Text("Got It")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(SCButtonStyle(filled: true, theme: model.theme))
        }
        .padding(24)
    }
}
