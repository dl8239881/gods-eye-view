import SwiftUI

struct NotificationsView: View {
    @EnvironmentObject private var store: FleecaStore

    var body: some View {
        SheetChrome(title: "Notifications", onClose: {
            store.markInboxRead()
            store.presentedSheet = nil
        }) {
            List {
                if store.inbox.isEmpty {
                    Text("No notices yet. Fees will appear here.")
                        .foregroundColor(FleecaTheme.ink.opacity(0.5))
                }
                ForEach(store.inbox) { item in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(item.title)
                                .font(.system(size: 15, weight: .semibold))
                            Spacer()
                            if let amount = item.amount {
                                Text(FleecaFormat.usd(amount, signed: true))
                                    .font(.system(size: 13, weight: .semibold).monospacedDigit())
                                    .foregroundColor(amount < 0 ? FleecaTheme.ink : FleecaTheme.fleeca)
                            }
                        }
                        Text(item.body)
                            .font(.system(size: 13))
                            .foregroundColor(FleecaTheme.ink.opacity(0.55))
                        Text(FleecaFormat.dayLabel(item.date))
                            .font(.system(size: 11))
                            .foregroundColor(FleecaTheme.ink.opacity(0.35))
                    }
                    .padding(.vertical, 4)
                    .listRowBackground(item.read ? FleecaTheme.surface : FleecaTheme.mintSoft)
                }
            }
            .scrollContentBackground(.hidden)
            .onAppear {
                store.markInboxRead()
            }
        }
    }
}

struct SettingsView: View {
    @EnvironmentObject private var store: FleecaStore
    @State private var newName = ""
    @State private var newHandle = ""

    var body: some View {
        SheetChrome(title: "Account", onClose: { store.presentedSheet = nil }) {
            Form {
                Section("Account holder") {
                    TextField("Name", text: $store.holderName)
                        .onChange(of: store.holderName) { _ in store.persist() }
                    HStack {
                        Text("Free Money Checking")
                        Spacer()
                        Text("··\(store.accountLast4)")
                            .foregroundColor(.secondary)
                    }
                }

                Section("Notifications") {
                    Toggle("Charge notifications", isOn: $store.chargeNotifications)
                        .onChange(of: store.chargeNotifications) { _ in
                            store.persist()
                            store.scheduleIncomingActivity()
                        }
                    Toggle("Notification fees", isOn: $store.notificationFees)
                        .onChange(of: store.notificationFees) { _ in store.persist() }
                    Toggle("Incoming activity", isOn: $store.incomingActivity)
                        .onChange(of: store.incomingActivity) { _ in
                            store.persist()
                            store.scheduleIncomingActivity()
                        }
                    Picker("Incoming pace", selection: $store.incomingPace) {
                        ForEach(IncomingPace.allCases) { pace in
                            Text(pace.title).tag(pace)
                        }
                    }
                    .onChange(of: store.incomingPace) { _ in
                        store.persist()
                        store.scheduleIncomingActivity()
                    }
                    if store.notificationStatus == .denied {
                        Button("Enable notifications in Settings") {
                            FeeNotifier.shared.openSystemSettings()
                        }
                    } else if store.notificationStatus != .authorized {
                        Button("Allow notifications") {
                            store.requestNotificationPermission()
                        }
                    }
                    Text("Each notice is $0.08. The fee itself sends another notice.")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
                .onAppear { store.refreshNotificationStatus() }

                Section("Contacts") {
                    ForEach(store.contacts) { contact in
                        VStack(alignment: .leading) {
                            Text(contact.name)
                            Text("@\(contact.handle)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .onDelete { indexSet in
                        indexSet.map { store.contacts[$0] }.forEach(store.deleteContact)
                    }
                    TextField("Name", text: $newName)
                    TextField("Handle", text: $newHandle)
                    Button("Add contact") {
                        let name = newName.trimmingCharacters(in: .whitespaces)
                        let handle = newHandle.trimmingCharacters(in: .whitespaces)
                        guard !name.isEmpty else { return }
                        store.addContact(name: name, handle: handle.isEmpty ? name.lowercased() : handle)
                        newName = ""
                        newHandle = ""
                    }
                }

                Section {
                    Button("Reset account") {
                        store.resetAll()
                        store.presentedSheet = nil
                    }
                    .foregroundColor(.red)
                }
            }
        }
    }
}
