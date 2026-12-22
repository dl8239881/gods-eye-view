import Contacts
import ContactsUI
import Foundation
import SwiftUI
import UIKit

enum ContactsService {
    static func requestAccess() async -> Bool {
        let store = CNContactStore()
        do {
            return try await store.requestAccess(for: .contacts)
        } catch {
            return false
        }
    }

    static func fetchAll() throws -> [Payee] {
        let store = CNContactStore()
        let keys: [CNKeyDescriptor] = [
            CNContactGivenNameKey as CNKeyDescriptor,
            CNContactFamilyNameKey as CNKeyDescriptor,
            CNContactPhoneNumbersKey as CNKeyDescriptor,
            CNContactEmailAddressesKey as CNKeyDescriptor,
            CNContactThumbnailImageDataKey as CNKeyDescriptor,
            CNContactIdentifierKey as CNKeyDescriptor
        ]
        let request = CNContactFetchRequest(keysToFetch: keys)
        var payees: [Payee] = []
        try store.enumerateContacts(with: request) { contact, _ in
            if let payee = payee(from: contact) {
                payees.append(payee)
            }
        }
        return payees
    }

    static func payee(from contact: CNContact) -> Payee? {
        let name = [contact.givenName, contact.familyName].filter { !$0.isEmpty }.joined(separator: " ")
        let phone = contact.phoneNumbers.first?.value.stringValue ?? ""
        let email = (contact.emailAddresses.first?.value as String?) ?? ""
        guard !name.isEmpty || !phone.isEmpty || !email.isEmpty else { return nil }
        let payId = phone.filter(\.isNumber).isEmpty ? email : phone.filter(\.isNumber)
        return Payee(
            id: contact.identifier,
            name: name.isEmpty ? (phone.isEmpty ? email : phone) : name,
            phone: phone,
            email: email,
            payId: payId,
            bsb: "",
            account: "",
            thumbnail: contact.thumbnailImageData,
            source: "contacts"
        )
    }
}

struct ContactPicker: UIViewControllerRepresentable {
    var onPick: ([CNContact]) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    func makeUIViewController(context: Context) -> CNContactPickerViewController {
        let picker = CNContactPickerViewController()
        picker.delegate = context.coordinator
        picker.predicateForEnablingContact = NSPredicate(value: true)
        return picker
    }

    func updateUIViewController(_ uiViewController: CNContactPickerViewController, context: Context) {}

    final class Coordinator: NSObject, CNContactPickerDelegate {
        let parent: ContactPicker
        init(parent: ContactPicker) { self.parent = parent }

        func contactPicker(_ picker: CNContactPickerViewController, didSelect contacts: [CNContact]) {
            parent.onPick(contacts)
        }

        func contactPicker(_ picker: CNContactPickerViewController, didSelect contact: CNContact) {
            parent.onPick([contact])
        }

        func contactPickerDidCancel(_ picker: CNContactPickerViewController) {}
    }
}
