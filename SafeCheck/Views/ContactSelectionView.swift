import SwiftUI

/// Choose 1–3 contacts who should be notified if a check-in times out.
/// Uses a dummy test list for early development (later: real iPhone contacts).
struct ContactSelectionView: View {
    @EnvironmentObject var model: SafeCheckViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Choose who to notify")
                .font(.title.bold())
                .foregroundStyle(.white)

            Text("Select 1–3 people from your contacts. If you don't reply to a "
                 + "check-in alert, they'll be asked to check in on you.")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.85))

            Text("\(model.selectedContacts.count) of 3 selected")
                .font(.callout)
                .foregroundStyle(model.canStart ? .green : .orange)

            ScrollView {
                VStack(spacing: 10) {
                    ForEach(Contact.dummyTestList) { contact in
                        ContactRow(contact: contact,
                                   selected: model.isSelected(contact)) {
                            model.toggleContact(contact)
                        }
                    }
                }
            }

            HStack {
                Button("Back") { model.cancelToWelcome() }
                    .buttonStyle(.bordered)

                Spacer()

                Button("Continue") { model.proceedToReady() }
                    .buttonStyle(.borderedProminent)
                    .tint(.green)
                    .disabled(!model.canStart)
            }
        }
        .padding(20)
    }
}

/// A single selectable contact row.
struct ContactRow: View {
    let contact: Contact
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: selected ? "largecircle.fill.circle" : "circle")
                    .foregroundStyle(selected ? .green : .white.opacity(0.6))
                VStack(alignment: .leading) {
                    Text(contact.name).font(.headline).foregroundStyle(.white)
                    Text(contact.relationship).font(.caption).foregroundStyle(.white.opacity(0.7))
                }
                Spacer()
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(selected ? Color.green.opacity(0.18) : Color.white.opacity(0.06))
            )
        }
        .buttonStyle(.plain)
    }
}
