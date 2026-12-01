import SwiftUI

/// Shown when the "Are you OK?" window elapsed with no reply.
/// The user's selected contacts will be notified to check in on them.
struct AlertedView: View {
    @EnvironmentObject var model: SafeCheckViewModel

    var body: some View {
        VStack(spacing: 20) {
            Spacer()

            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 60))
                .foregroundStyle(.orange)

            Text("No reply received")
                .font(.title.bold())
                .foregroundStyle(model.theme.primaryText)

            Text("Your selected contact\(model.selectedContacts.count == 1 ? "" : "s") "
                 + (model.selectedContacts.count == 1 ? "will be" : "will each be")
                 + " notified to check in on you.")
                .font(.title3)
                .multilineTextAlignment(.center)
                .foregroundStyle(model.theme.secondaryText)

            Text(model.selectedContacts.map(\.name).joined(separator: ", "))
                .font(.headline)
                .foregroundStyle(.orange)

            Spacer()

            Button {
                model.dismissAlert()
            } label: {
                Text("Continue")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(SCButtonStyle(filled: true, theme: model.theme))
        }
        .padding(24)
    }
}
