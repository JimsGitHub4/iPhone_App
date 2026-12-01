import SwiftUI

/// Main screen: set the timeout, test the strobe, and start a check-in.
struct ReadyView: View {
    @EnvironmentObject var model: SafeCheckViewModel

    var body: some View {
        VStack(spacing: 20) {
            Text("Ready")
                .font(.largeTitle.bold())
                .foregroundStyle(model.theme.primaryText)

            Text("Contacts: " + model.selectedContacts.map(\.name).joined(separator: ", "))
                .font(.subheadline)
                .foregroundStyle(model.theme.secondaryText)
                .multilineTextAlignment(.center)

            Spacer()

            // ---- Check-in timeout slider ----
            VStack(spacing: 8) {
                Text("Check-in timeout: \(Int(model.timeoutSeconds))s")
                    .font(.title3.bold())
                    .foregroundStyle(model.theme.primaryText)
                Text("Starts when you press \"Start Check-In\".")
                    .font(.caption)
                    .foregroundStyle(model.theme.secondaryText)
                Slider(value: $model.timeoutSeconds, in: 10...60, step: 1)
                    .tint(model.theme.accent)
                HStack {
                    Text("10s").foregroundStyle(model.theme.secondaryText)
                    Spacer()
                    Text("60s").foregroundStyle(model.theme.secondaryText)
                }
                .font(.caption2)
            }
            .padding()
            .background(RoundedRectangle(cornerRadius: 16).fill(model.theme.card))

            // ---- Manual strobe test ----
            Button {
                model.runManualStrobe()
            } label: {
                Label("Run Strobe (flash 4×)", systemImage: "bolt.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .buttonStyle(SCButtonStyle(filled: false, theme: model.theme))

            // ---- Start ----
            Button {
                model.startCheckIn()
            } label: {
                Text("Start Check-In")
                    .font(.title3.bold())
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
            }
            .buttonStyle(SCButtonStyle(filled: true, theme: model.theme))

            Button {
                model.turnOff()
            } label: {
                Text("Turn Off App")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
            .buttonStyle(SCButtonStyle(filled: false, theme: model.theme))
        }
        .padding(20)
    }
}
