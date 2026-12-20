import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: BuckStore
    @State private var name: String = ""
    @State private var confirmReset = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ScreenHeader(title: "Settings", subtitle: "Account holder and contacts")
                BuckCardSurface {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("ACCOUNT HOLDER")
                            .font(BuckTheme.display(13))
                            .foregroundStyle(BuckTheme.mute)
                        TextField("Name", text: $name)
                            .font(BuckTheme.body(18))
                            .padding(10)
                            .background(RoundedRectangle(cornerRadius: 10).fill(BuckTheme.lavender))
                            .accessibilityIdentifier("holder-name-field")
                        BuckPrimaryButton(title: "Save Name") {
                            store.setHolderName(name)
                        }
                    }
                }

                NavigationLink(value: BuckRoute.contacts) {
                    BuckCardSurface {
                        HStack {
                            Text("CONTACTS")
                                .font(BuckTheme.display(18))
                                .foregroundStyle(BuckTheme.cream)
                            Spacer()
                            Text("\(store.contacts.count)")
                                .foregroundStyle(BuckTheme.teal)
                            Image(systemName: "chevron.right")
                                .foregroundStyle(.white.opacity(0.35))
                        }
                    }
                }

                BuckCardSurface {
                    VStack(alignment: .leading, spacing: 12) {
                        Toggle(isOn: Binding(
                            get: { store.alertsEnabled },
                            set: {
                                BuckHaptics.tap()
                                store.setAlertsEnabled($0)
                            }
                        )) {
                            Text("BANK ALERTS")
                                .font(BuckTheme.display(16))
                                .foregroundStyle(BuckTheme.cream)
                        }
                        .tint(BuckTheme.teal)

                        Toggle(isOn: Binding(
                            get: { store.simulatedAlertsEnabled },
                            set: {
                                BuckHaptics.tap()
                                store.setSimulatedAlertsEnabled($0)
                            }
                        )) {
                            Text("INCOMING ACTIVITY")
                                .font(BuckTheme.display(16))
                                .foregroundStyle(BuckTheme.cream)
                        }
                        .tint(BuckTheme.teal)
                        .disabled(!store.alertsEnabled)

                        Text("FREQUENCY")
                            .font(BuckTheme.display(13))
                            .foregroundStyle(BuckTheme.mute)
                        Picker("Frequency", selection: Binding(
                            get: { store.alertFrequency },
                            set: { store.setAlertFrequency($0) }
                        )) {
                            ForEach(AlertFrequency.allCases) { frequency in
                                Text(frequency.title).tag(frequency)
                            }
                        }
                        .pickerStyle(.segmented)
                        .disabled(!store.alertsEnabled || !store.simulatedAlertsEnabled)
                    }
                }

                BuckGhostButton(title: "Reset BuckMe") {
                    confirmReset = true
                }
            }
            .padding(18)
        }
        .background(NeonBackground())
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarHidden(false)
        .onAppear { name = store.holderName }
        .alert("Reset everything?", isPresented: $confirmReset) {
            Button("Reset", role: .destructive) { store.reset(); name = store.holderName }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Restores the seeded balances, contacts, and transactions.")
        }
    }
}

struct ContactsView: View {
    @EnvironmentObject private var store: BuckStore
    @State private var newName = ""
    @State private var renaming: Contact?
    @State private var renameText = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                ScreenHeader(title: "Contacts", subtitle: "Pay and request from this list")
                HStack {
                    TextField("Add contact", text: $newName)
                        .padding(10)
                        .background(RoundedRectangle(cornerRadius: 10).fill(BuckTheme.lavender))
                        .accessibilityIdentifier("new-contact-field")
                    Button("Add") {
                        store.addContact(name: newName)
                        newName = ""
                    }
                    .font(BuckTheme.display(16))
                    .foregroundStyle(BuckTheme.teal)
                    .accessibilityIdentifier("add-contact")
                }

                contactSection("People", store.peopleContacts)
                contactSection("Businesses", store.businessContacts)
            }
            .padding(18)
        }
        .background(NeonBackground())
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarHidden(false)
        .accessibilityIdentifier("contacts-list")
        .alert("Rename contact", isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) {
            TextField("Name", text: $renameText)
            Button("Save") {
                if let renaming {
                    store.renameContact(renaming, to: renameText)
                }
                renaming = nil
            }
            Button("Cancel", role: .cancel) { renaming = nil }
        }
    }

    private func contactSection(_ title: String, _ contacts: [Contact]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title.uppercased())
                .font(BuckTheme.display(13))
                .foregroundStyle(BuckTheme.mute)
            ForEach(contacts) { contact in
                BuckCardSurface {
                    HStack {
                        ContactAvatar(contact: contact, size: 38)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(contact.name)
                                .font(BuckTheme.display(18))
                                .foregroundStyle(BuckTheme.cream)
                            Text("@\(contact.handle)")
                                .font(BuckTheme.body(12))
                                .foregroundStyle(BuckTheme.mute)
                        }
                        Spacer()
                        Button("Rename") {
                            renaming = contact
                            renameText = contact.name
                        }
                        .font(BuckTheme.display(13))
                        .foregroundStyle(BuckTheme.teal)
                        Button("Delete") {
                            store.deleteContact(contact)
                        }
                        .font(BuckTheme.display(13))
                        .foregroundStyle(BuckTheme.danger)
                    }
                }
            }
        }
    }
}
