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

/// Presents the system contact picker from the top view controller.
/// Nesting `CNContactPickerViewController` inside a SwiftUI sheet leaves Done unresponsive.
enum ContactPickerPresenter {
    @MainActor
    static func present(onPick: @escaping ([CNContact]) -> Void) {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let window = scenes.flatMap(\.windows).first(where: \.isKeyWindow) ?? scenes.flatMap(\.windows).first
        guard var top = window?.rootViewController else { return }
        while let presented = top.presentedViewController {
            top = presented
        }
        let session = Session(onPick: onPick)
        Session.current = session
        let picker = CNContactPickerViewController()
        picker.delegate = session
        picker.predicateForEnablingContact = NSPredicate(value: true)
        top.present(picker, animated: true)
    }

    private final class Session: NSObject, CNContactPickerDelegate {
        static var current: Session?
        let onPick: ([CNContact]) -> Void

        init(onPick: @escaping ([CNContact]) -> Void) {
            self.onPick = onPick
        }

        func contactPicker(_ picker: CNContactPickerViewController, didSelect contacts: [CNContact]) {
            onPick(contacts)
            Session.current = nil
        }

        func contactPicker(_ picker: CNContactPickerViewController, didSelect contact: CNContact) {
            onPick([contact])
            Session.current = nil
        }

        func contactPickerDidCancel(_ picker: CNContactPickerViewController) {
            Session.current = nil
        }
    }
}
