import SwiftUI

/// The app has been turned off.
struct TurnedOffView: View {
    @EnvironmentObject var model: SafeCheckViewModel

    var body: some View {
        VStack(spacing: 20) {
            Spacer()

            Image(systemName: "power")
                .font(.system(size: 54))
                .foregroundStyle(.gray)

            Text("SafeCheck is off")
                .font(.title.bold())
                .foregroundStyle(model.theme.primaryText)

            Text("No alerts or notifications are active.")
                .font(.subheadline)
                .foregroundStyle(model.theme.secondaryText)

            Spacer()

            Button {
                model.restart()
            } label: {
                Text("Restart SafeCheck")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(SCButtonStyle(filled: true, theme: model.theme))
        }
        .padding(24)
    }
}
