import Contacts
import SwiftUI

struct ContactsImportView: View {
    @EnvironmentObject private var store: BankStore
    @Environment(\.dismiss) private var dismiss
    @State private var showPicker = false
    @State private var status = "Import people from Contacts as PayID payees."
    @State private var editing: Payee?
    @State private var showEditor = false

    var body: some View {
        NavigationView {
            List {
                Section {
                    Button("Choose contacts") {
                        SCBHaptics.tap()
                        showPicker = true
                    }
                    Button("Import all contacts") {
                        Task { await importAll() }
                    }
                    Button("Add payee manually") {
                        editing = Payee(id: UUID().uuidString, name: "", phone: "", email: "", payId: "", bsb: "", account: "", thumbnail: nil, source: "manual")
                        showEditor = true
                    }
                }
                Section("Payees") {
                    ForEach(store.payees) { payee in
                        Button {
                            editing = payee
                            showEditor = true
                        } label: {
                            HStack {
                                payeeAvatar(payee)
                                VStack(alignment: .leading) {
                                    Text(payee.name).foregroundColor(SCBTheme.ink)
                                    Text(payee.payId.isEmpty ? payee.phone : payee.payId)
                                        .font(.caption).foregroundColor(SCBTheme.muted)
                                }
                            }
                        }
                    }
                    .onDelete { index in
                        index.map { store.payees[$0].id }.forEach(store.deletePayee)
                    }
                }
                Section { Text(status).font(.footnote).foregroundColor(SCBTheme.muted) }
            }
            .navigationTitle("Contacts")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
            .sheet(isPresented: $showPicker) {
                ContactPicker { contacts in
                    let payees = contacts.compactMap(ContactsService.payee(from:))
                    store.importPayees(payees)
                    status = "Imported \(payees.count) selected contact\(payees.count == 1 ? "" : "s")."
                    showPicker = false
                }
            }
            .sheet(isPresented: $showEditor) {
                if let editing {
                    PayeeEditor(payee: editing)
                }
            }
        }
    }

    private func importAll() async {
        let granted = await ContactsService.requestAccess()
        guard granted else {
            status = "Contacts access is needed to import payees."
            return
        }
        do {
            let payees = try ContactsService.fetchAll()
            store.importPayees(payees)
            status = "Imported \(payees.count) contacts."
            SCBHaptics.success()
        } catch {
            status = "Contacts could not be read."
        }
    }
}

struct PayeeEditor: View {
    @EnvironmentObject private var store: BankStore
    @Environment(\.dismiss) private var dismiss
    @State var payee: Payee

    var body: some View {
        NavigationView {
            Form {
                TextField("Name", text: $payee.name)
                TextField("Mobile", text: $payee.phone)
                TextField("Email", text: $payee.email)
                TextField("PayID", text: $payee.payId)
                TextField("BSB", text: $payee.bsb)
                TextField("Account", text: $payee.account)
                Button("Delete payee", role: .destructive) {
                    store.deletePayee(payee.id)
                    dismiss()
                }
            }
            .navigationTitle("Payee")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if payee.payId.isEmpty {
                            payee.payId = payee.phone.filter(\.isNumber).isEmpty ? payee.email : payee.phone.filter(\.isNumber)
                        }
                        store.upsertPayee(payee)
                        dismiss()
                    }
                }
            }
        }
    }
}
