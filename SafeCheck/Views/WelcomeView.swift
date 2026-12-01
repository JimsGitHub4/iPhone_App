import SwiftUI

/// Landing page welcoming the user to SafeCheck.
struct WelcomeView: View {
    @EnvironmentObject var model: SafeCheckViewModel

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            Text("SafeCheck")
                .font(.system(size: 44, weight: .heavy))
                .foregroundStyle(.white)

            Text("A reassuring check-in companion.\nStay connected — and stay safe.")
                .font(.title3)
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.9))

            Spacer()

            Button {
                model.goToContacts()
            } label: {
                Text("Get Started")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.borderedProminent)
            .tint(.green)

            Button(role: .destructive) {
                model.turnOff()
            } label: {
                Text("Turn Off App")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
            }
            .buttonStyle(.bordered)
            .padding(.bottom, 12)
        }
        .padding(.horizontal, 24)
    }
}
