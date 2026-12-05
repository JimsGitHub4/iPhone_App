import SwiftUI

/// Landing page welcoming the user to SafeCheck.
struct WelcomeView: View {
    @EnvironmentObject var model: SafeCheckViewModel

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "checkmark.shield.fill")
                .font(.system(size: 72))
                .foregroundStyle(Color(red: 0.16, green: 0.51, blue: 0.92)) // SafeCheck blue

            Text("SafeCheck")
                .font(.system(size: 44, weight: .heavy))
                .foregroundStyle(model.theme.primaryText)

            Text("A reassuring check-in companion.")
                .font(.title3)
                .multilineTextAlignment(.center)
                .foregroundStyle(model.theme.secondaryText)

            Spacer()

            Button {
                model.goToContacts()
            } label: {
                Text("Get Started")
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
                    .padding(.vertical, 10)
            }
            .buttonStyle(SCButtonStyle(filled: false, theme: model.theme))
            .padding(.bottom, 12)
        }
        .padding(.horizontal, 24)
    }
}
