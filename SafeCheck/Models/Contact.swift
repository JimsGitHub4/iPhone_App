import Foundation

/// A person the user can select as a check-in contact.
struct Contact: Identifiable, Hashable {
    let id: String
    let name: String
    let relationship: String
}

extension Contact {
    /// Dummy test list used in early development.
    /// Later replaced by the user's real iPhone contacts (Contacts framework).
    static let dummyTestList: [Contact] = [
        Contact(id: "p1", name: "Alex Morgan",   relationship: "Friend"),
        Contact(id: "p2", name: "Priya Sharma",  relationship: "Sister"),
        Contact(id: "p3", name: "Sam Whitfield", relationship: "Colleague"),
        Contact(id: "p4", name: "Jordan Lee",    relationship: "Neighbour"),
        Contact(id: "p5", name: "Taylor Brooks", relationship: "Friend"),
    ]
}
