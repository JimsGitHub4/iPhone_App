import SwiftUI

/// Red "Are you OK?" alert window. Strobe flashes while this is shown.
/// The user can confirm "I'm OK" by:
///   - tapping the visible "I'm OK" button,
///   - tapping anywhere on the screen,
///   - pressing Volume Up or Volume Down,
///   - picking the phone up (motion),
///   - or (on return from Home) simply coming back to the app.
struct AreYouOKView: View {
    @EnvironmentObject var model: SafeCheckViewModel

    var body: some View {
        ZStack {
            // Full-screen tap target — tapping anywhere says "I'm OK".
            // Sits BELOW the explicit button so the button still wins.
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture {
                    model.confirmOK()
                }

            // Volume-key capture — claims first responder while alert is up.
            VolumeKeyCaptureView {
                model.confirmOK()
            }
            .frame(width: 0, height: 0)   // is there just to intercept hardware keys

            VStack(spacing: 20) {
                Spacer()

                Text("Are you OK?")
                    .font(.system(size: 46, weight: .heavy))
                    .foregroundStyle(model.theme.alertText)
                    .multilineTextAlignment(.center)

                Text("Reply within \(model.okWindowRemaining) seconds\nto stop the alert.")
                    .font(.title3)
                    .foregroundStyle(model.theme.alertText.opacity(0.9))
                    .multilineTextAlignment(.center)

                Text("Tap anywhere, press a volume button,\nor just come back to the app.")
                    .font(.subheadline)
                    .foregroundStyle(model.theme.secondaryText)
                    .multilineTextAlignment(.center)

                Spacer()

                Button {
                    model.confirmOK()
                } label: {
                    Text("I'm OK")
                        .font(.title.bold())
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 20)
                }
                .buttonStyle(SCButtonStyle(filled: true, theme: model.theme))
                .padding(.horizontal, 24)

                Spacer()
            }
            .padding(20)
        }
    }
}
