import SwiftUI

/// Red "Are you OK?" alert window. Strobe flashes while this is shown.
/// The user has `okWindowSeconds` to tap "I'm OK".
struct AreYouOKView: View {
    @EnvironmentObject var model: SafeCheckViewModel

    var body: some View {
        VStack(spacing: 20) {
            Spacer()

            Text("Are you OK?")
                .font(.system(size: 46, weight: .heavy))
                .foregroundStyle(.red)
                .multilineTextAlignment(.center)

            Text("Reply within \(model.okWindowRemaining) seconds\nto stop the alert.")
                .font(.title3)
                .foregroundStyle(.red.opacity(0.9))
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
            .buttonStyle(.borderedProminent)
            .tint(.green)
            .padding(.horizontal, 24)

            Spacer()
        }
        .padding(20)
    }
}
