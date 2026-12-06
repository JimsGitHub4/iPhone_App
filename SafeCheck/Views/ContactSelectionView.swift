import SwiftUI

/// Choose 1–3 contacts who should be notified if a check-in times out.
/// Shows the user's real iPhone contacts with a radio-style button beside
/// each name (and its phone number). No search field — the list is the one
/// and only way to select. Up to 3 selections; a 4th auto-replaces the oldest.
///
/// Layout: the title, "0 of 3 selected" counter, and Back/Continue row stay
/// pinned; the middle (guidance card + contact list) scrolls so the taller
/// carousel card never clips on small screens.
struct ContactSelectionView: View {
    @EnvironmentObject var model: SafeCheckViewModel
    @State private var isLoading = true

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

            replacementBanner
            permissionBanner

            // Scrollable middle: guidance card + contact list. The carousel
            // card sizes to its content (never clips); the list scrolls.
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // "Why SafeCheck asks" — shows on first load (permission
                    // not yet decided) and again after the user has continued
                    // / restarted. Auto-dismisses after 30s; Next/Back paces it.
                    if model.shouldShowShareGuidance {
                        shareAllGuidance
                    }

                    switch model.contactsPermission {
                    case .notDetermined:
                        requestAccessButton
                    case .limited:
                        limitedNotice         // picked "Select Contacts" — nudge to expand
                        contactList
                    case .authorized:
                        contactList
                    case .denied:
                        deniedView
                    }
                }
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

    /// Brief confirmation when a full (3-person) selection auto-replaces a contact.
    @ViewBuilder private var replacementBanner: some View {
        if let message = model.replacementMessage {
            Label(message, systemImage: "arrow.triangle.2.circlepath")
                .font(.caption)
                .foregroundStyle(model.theme.accent)
                .padding(8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 8).fill(model.theme.accentFill))
                .transition(.opacity)
        }
    }

    /// A prompt shown while contacts are loading.
    @ViewBuilder private var permissionBanner: some View {
        if (model.contactsPermission == .authorized
            || model.contactsPermission == .limited) && isLoading {
            HStack(spacing: 8) {
                ProgressView()
                Text("Loading contacts…").font(.caption).foregroundStyle(model.theme.secondaryText)
            }
        }
    }

    /// "Why SafeCheck asks" — a carousel of short messages explaining Apple's
    /// permission prompt. Shows on first load and again after the user has
    /// continued / restarted. Auto-dismisses after 30 seconds; Next/Back lets
    /// the user pace through it, and it frees the screen space when dismissed.
    private var shareAllGuidance: some View {
        MessageCarouselView(
            messages: [
                "When the iPhone asks, choose “Allow” then “Share All Contacts” so you can pick anyone to notify.",
                "You can change who to notify anytime — come back here and pick different contacts."
            ],
            autoAdvanceSeconds: nil,      // manual stepping only
            autoDismissSeconds: 30        // frees the space after 30s
        )
    }

    /// Shown when the user chose "Select Contacts" (iOS 18 limited access).
    /// Only the chosen subset is visible; offer a path to expand to all.
    private var limitedNotice: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Showing only the contacts you shared", systemImage: "info.circle")
                .font(.headline)
                .foregroundStyle(.orange)
            Text("You chose “Select Contacts,” so only those people appear here. "
                 + "To be able to pick from all your contacts, open Settings "
                 + "and allow full access, then come back.")
                .font(.subheadline)
                .foregroundStyle(model.theme.secondaryText)
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            .buttonStyle(SCButtonStyle(filled: false, theme: model.theme))
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12).fill(model.theme.card))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.orange.opacity(0.6), lineWidth: 1))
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

    /// Shown when the user denied contacts access — offers to open Settings.
    private var deniedView: some View {
        VStack(spacing: 12) {
            Image(systemName: "person.crop.circle.badge.xmark")
                .font(.title2)
                .foregroundStyle(.orange)
            Text("Contacts access is off.")
                .font(.headline)
                .foregroundStyle(model.theme.primaryText)
            Text("To choose who to notify, allow SafeCheck to read your contacts "
                 + "in Settings, then come back here.")
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(model.theme.secondaryText)
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            .buttonStyle(SCButtonStyle(filled: true, theme: model.theme))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
    }

    /// The list of real contacts with radio-style selection. Plain VStack —
    /// the outer ScrollView handles scrolling (no nested scroll views).
    private var contactList: some View {
        VStack(spacing: 10) {
            ForEach(model.realContacts) { contact in
                ContactRow(contact: contact,
                           selected: model.isSelected(contact)) {
                    model.toggleContact(contact)
                }
            }
        }
    }
}

/// A single selectable contact row — radio-style button, name, and phone number.
struct ContactRow: View {
    @EnvironmentObject var model: SafeCheckViewModel
    let contact: Contact
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: selected ? "largecircle.fill.circle" : "circle")
                    .font(.title3)
                    .foregroundStyle(selected ? model.theme.accent : model.theme.secondaryText)
                VStack(alignment: .leading, spacing: 2) {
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
