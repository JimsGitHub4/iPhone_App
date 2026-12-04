import Foundation
import Contacts

/// Loads the user's real iPhone contacts via the Contacts framework.
/// The native picker doesn't enforce a 1–3 cap, so SafeCheck builds its own
/// toggleable list and enforces the limit itself.
@MainActor
final class ContactsService {

    private let store = CNContactStore()

    /// Current permission status for reading contacts.
    var authorizationStatus: CNAuthorizationStatus {
        CNContactStore.authorizationStatus(for: .contacts)
    }

    /// SafeCheck's simplified permission value, derived from the OS status.
    /// iOS 18+ can return `.limited` (user chose "Select Contacts" instead of
    /// "Share All"): the app CAN read contacts, but only the chosen subset.
    /// Treat it as having access so the flow never breaks — the guidance
    /// message steers users toward full ("Share All") access instead.
    var permission: ContactsPermission {
        let status = authorizationStatus
        switch status {
        case .authorized: return .authorized
        case .denied, .restricted: return .denied
        default:
            if #available(iOS 18.0, *) {
                if status == .limited { return .limited }
            }
            return .notDetermined
        }
    }

    /// True when the app can read at least some contacts (full or limited).
    var hasPermission: Bool {
        if authorizationStatus == .authorized { return true }
        if #available(iOS 18.0, *) {
            return authorizationStatus == .limited
        }
        return false
    }

    /// Requests permission. Returns true for both full (authorized) and
    /// limited (selected-contacts) access — either lets the app read contact
    /// names; limiting simply narrows which ones.
    func requestPermission() async -> Bool {
        switch authorizationStatus {
        case .authorized: return true
        default: break
        }
        if #available(iOS 18.0, *), authorizationStatus == .limited { return true }
        do {
            return try await store.requestAccess(for: .contacts)
        } catch {
            return false
        }
    }

    /// Fetches contacts with a phone number, sorted by given name.
    func fetchContacts() async -> [Contact] {
        let keys: [CNKeyDescriptor] = [
            CNContactGivenNameKey as CNKeyDescriptor,
            CNContactFamilyNameKey as CNKeyDescriptor,
            CNContactPhoneNumbersKey as CNKeyDescriptor,
        ]
        let request = CNContactFetchRequest(keysToFetch: keys)
        request.sortOrder = .givenName

        var result: [Contact] = []
        do {
            try store.enumerateContacts(with: request) { cn, _ in
                let fullName = [cn.givenName, cn.familyName]
                    .filter { !$0.isEmpty }
                    .joined(separator: " ")
                guard !fullName.isEmpty else { return }

                let phone = cn.phoneNumbers.first?.value.stringValue ?? ""
                guard !phone.isEmpty else { return } // only contacts reachable by phone

                result.append(Contact(
                    id: cn.identifier,
                    name: fullName,
                    relationship: phone
                ))
            }
        } catch {
            return []
        }
        return result
    }
}
