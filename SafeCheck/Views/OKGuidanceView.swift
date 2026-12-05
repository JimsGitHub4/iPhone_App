import SwiftUI

/// One-time note shown right after the user picks their contacts, informing
/// them of the ways to say "I'm OK" during a check-in. Shown only once.
/// One message at a time, auto-advancing every 4 seconds, with manual
/// Next/Back stepping so the user can pace it themselves.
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

            // One message at a time, 4s auto-advance, manual Next/Back.
            MessageCarouselView(
                messages: [
                    "Tap anywhere on the screen to say you're OK.",
                    "Pick the phone up — motion tells us you're OK.",
                    "Tap the Home button, then come back to the app."
                ],
                autoAdvanceSeconds: 4,
                autoDismissSeconds: nil,   // stays until the user taps Got It
                onDismiss: { model.dismissOKGuidance() }
            )

            Spacer()
        }
        .padding(24)
    }
}
