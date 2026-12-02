import SwiftUI

/// Choose 1–3 contacts who should be notified if a check-in times out.
/// Loads the user's real iPhone contacts; falls back to a dummy test list
/// only if the user denies permission.
struct ContactSelectionView: View {
    @EnvironmentObject var model: SafeCheckViewModel
    @State private var searchText = ""
    @State private var isLoading = true

    private var filteredContacts: [Contact] {
        let source = model.pickerContacts
        guard !searchText.isEmpty else { return source }
        return source.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Choose who to notify")
                .font(.title.bold())
                .foregroundStyle(model.theme.primaryText)

            Text("Select 1–3 people from your contacts. If you don't reply to a "
                 + "check-in alert, they'll be asked to check in on you.")
                .font(.subheadline)
                .foregroundStyle(model.theme.secondaryText)

            Text("\(model.selectedContacts.count) of 3 selected")
                .font(.callout)
                .foregroundStyle(model.canStart ? model.theme.accent : .orange)

            permissionBanner

            if model.contactsPermission == .notDetermined && !isLoading {
                requestAccessButton
            } else {
                contactList
            }

            HStack {
                Button("Back") { model.cancelToWelcome() }
                    .buttonStyle(SCButtonStyle(filled: false, theme: model.theme))

                Spacer()

                Button("Continue") { model.proceedToReady() }
                    .buttonStyle(SCButtonStyle(filled: true, theme: model.theme))
                    .disabled(!model.canStart)
            }
        }
        .padding(20)
        .task { await model.prepareContacts(); isLoading = false }
    }

    /// A prompt shown when contacts can't be read (denied) or are loading.
    @ViewBuilder private var permissionBanner: some View {
        switch model.contactsPermission {
        case .denied:
            Label("Contacts permission is off. Tap below, then allow access in Settings.",
                  systemImage: "info.circle")
                .font(.caption)
                .foregroundStyle(.orange)
        case .authorized:
            if isLoading {
                HStack(spacing: 8) {
                    ProgressView()
                    Text("Loading contacts…").font(.caption).foregroundStyle(model.theme.secondaryText)
                }
            }
        case .notDetermined:
            EmptyView()
        }
    }

    /// Button that prompts the user to grant contact access.
    private var requestAccessButton: some View {
        Button {
            isLoading = true
            Task {
                await model.requestContactsPermission()
                isLoading = false
            }
        } label: {
            Label("Allow Contacts Access", systemImage: "person.crop.circle.badge.plus")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
        }
        .buttonStyle(SCButtonStyle(filled: true, theme: model.theme))
    }

    /// The scrollable, searchable toggle list.
    private var contactList: some View {
        VStack(spacing: 8) {
            searchField
            ScrollView {
                VStack(spacing: 10) {
                    ForEach(filteredContacts) { contact in
                        ContactRow(contact: contact,
                                   selected: model.isSelected(contact)) {
                            model.toggleContact(contact)
                        }
                    }
                }
            }
        }
    }

    private var searchField: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(model.theme.secondaryText)
            TextField("Search contacts", text: $searchText)
                .foregroundStyle(model.theme.primaryText)
                .autocorrectionDisabled()
            if !searchText.isEmpty {
                Button { searchText = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(model.theme.secondaryText)
                }
            }
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 10).fill(model.theme.card))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(model.theme.secondaryText.opacity(0.4)))
    }
}

/// A single selectable contact row.
struct ContactRow: View {
    @EnvironmentObject var model: SafeCheckViewModel
    let contact: Contact
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: selected ? "largecircle.fill.circle" : "circle")
                    .foregroundStyle(selected ? model.theme.accent : model.theme.secondaryText)
                VStack(alignment: .leading) {
                    Text(contact.name).font(.headline).foregroundStyle(model.theme.primaryText)
                    Text(contact.relationship).font(.caption).foregroundStyle(model.theme.secondaryText)
                }
                Spacer()
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(selected ? model.theme.accentFill : model.theme.card)
            )
        }
        .buttonStyle(.plain)
    }
}
