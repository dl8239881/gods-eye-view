import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: BuckStore
    @State private var name: String = ""
    @State private var confirmReset = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ScreenHeader(title: "Settings", subtitle: "Local only. Nothing leaves this phone.")
                BuckCardSurface {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("ACCOUNT HOLDER")
                            .font(BuckTheme.display(13))
                            .foregroundStyle(BuckTheme.mute)
                        TextField("Name", text: $name)
                            .font(BuckTheme.body(18))
                            .padding(10)
                            .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.06)))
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
                    VStack(alignment: .leading, spacing: 8) {
                        Text("LONG-PRESS THE BALANCE")
                            .font(BuckTheme.display(14))
                            .foregroundStyle(BuckTheme.pink)
                        Text("Secretly edit Checking to any amount for show.")
                            .font(BuckTheme.body(13))
                            .foregroundStyle(BuckTheme.mute)
                    }
                }

                BuckGhostButton(title: "Reset BuckMe") {
                    confirmReset = true
                }

                Text("Fan-made novelty app. Not affiliated with any game publisher. No real banking, cards, or payments.")
                    .font(BuckTheme.body(12))
                    .foregroundStyle(BuckTheme.mute)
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
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.06)))
                        .accessibilityIdentifier("new-contact-field")
                    Button("Add") {
                        store.addContact(name: newName)
                        newName = ""
                    }
                    .font(BuckTheme.display(16))
                    .foregroundStyle(BuckTheme.teal)
                    .accessibilityIdentifier("add-contact")
                }

                ForEach(store.contacts) { contact in
                    BuckCardSurface {
                        HStack {
                            ContactAvatar(name: contact.name, size: 38)
                            Text(contact.name)
                                .font(BuckTheme.display(18))
                                .foregroundStyle(BuckTheme.cream)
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
            .padding(18)
        }
        .background(NeonBackground())
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarHidden(false)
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
}
