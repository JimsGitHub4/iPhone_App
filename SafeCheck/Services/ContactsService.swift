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
    var permission: ContactsPermission {
        switch authorizationStatus {
        case .authorized: return .authorized
        case .denied, .restricted: return .denied
        default: return .notDetermined
        }
    }

    /// True when the user has already granted (or cannot change) access.
    var hasPermission: Bool {
        authorizationStatus == .authorized
    }

    /// Requests permission; returns true only if granted.
    func requestPermission() async -> Bool {
        guard authorizationStatus != .authorized else { return true }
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
