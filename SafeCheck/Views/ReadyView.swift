import SwiftUI

/// Main screen: set the timeout, test the strobe, and start a check-in.
struct ReadyView: View {
    @EnvironmentObject var model: SafeCheckViewModel

    var body: some View {
        VStack(spacing: 20) {
            Text("Ready")
                .font(.largeTitle.bold())
                .foregroundStyle(.white)

            Text("Contacts: " + model.selectedContacts.map(\.name).joined(separator: ", "))
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.85))
                .multilineTextAlignment(.center)

            Spacer()

            // ---- Check-in timeout slider ----
            VStack(spacing: 8) {
                Text("Check-in timeout: \(Int(model.timeoutSeconds))s")
                    .font(.title3.bold())
                    .foregroundStyle(.white)
                Text("Starts when you press \"Start Check-In\".")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.7))
                Slider(value: $model.timeoutSeconds, in: 10...60, step: 1)
                    .tint(.green)
                HStack {
                    Text("10s").foregroundStyle(.white.opacity(0.6))
                    Spacer()
                    Text("60s").foregroundStyle(.white.opacity(0.6))
                }
                .font(.caption2)
            }
            .padding()
            .background(RoundedRectangle(cornerRadius: 16).fill(Color.white.opacity(0.06)))

            // ---- Manual strobe test ----
            Button {
                model.runManualStrobe()
            } label: {
                Label("Run Strobe (flash 4×)", systemImage: "bolt.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.bordered)
            .tint(.yellow)

            // ---- Start ----
            Button {
                model.startCheckIn()
            } label: {
                Text("Start Check-In")
                    .font(.title3.bold())
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
            }
            .buttonStyle(.borderedProminent)
            .tint(.green)

            Button(role: .destructive) {
                model.turnOff()
            } label: {
                Text("Turn Off App")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
            .buttonStyle(.bordered)
        }
        .padding(20)
    }
}
