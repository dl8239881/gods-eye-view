import Charts
import MapKit
import SwiftUI

struct MoreView: View {
    @EnvironmentObject private var store: BankStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("More")
                    .font(.system(size: 28, weight: .semibold, design: .serif))
                    .foregroundColor(SCBTheme.ink)
                moreRow("Savings goals", "target") { store.presentedSheet = .goals }
                moreRow("Round-up history", "arrow.up.circle") { store.presentedSheet = .roundUps }
                moreRow("Widgets", "square.grid.2x2") { store.presentedSheet = .widgets }
                moreRow("Price alerts", "bell.badge") { store.presentedSheet = .alerts }
                moreRow("Spending insights", "chart.pie.fill") { store.presentedSheet = .insights }
                moreRow("Branches & ATMs", "mappin.and.ellipse") { store.presentedSheet = .branches }
                moreRow("Contacts & PayID", "person.crop.circle") { store.presentedSheet = .contacts }
                moreRow("Scheduled payments", "calendar") { store.presentedSheet = .scheduled }
                moreRow("Apple Wallet pass", "wallet.pass") { store.presentedSheet = .wallet }
                moreRow("Settings", "gearshape") { store.presentedSheet = .settings }
            }
            .padding(20)
        }
        .background(SCBTheme.paper.ignoresSafeArea())
    }

    private func moreRow(_ title: String, _ symbol: String, _ action: @escaping () -> Void) -> some View {
        Button {
            SCBHaptics.tap()
            action()
        } label: {
            HStack {
                Image(systemName: symbol).foregroundColor(SCBTheme.gold).frame(width: 28)
                Text(title).foregroundColor(SCBTheme.ink).font(.system(size: 16, weight: .semibold))
                Spacer()
                Image(systemName: "chevron.right").foregroundColor(SCBTheme.muted)
            }
            .padding(16)
            .background(SCBTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(PressScaleStyle())
    }
}

struct InsightsView: View {
    @EnvironmentObject private var store: BankStore
    @Environment(\.dismiss) private var dismiss

    var spendByCategory: [(TxCategory, Double)] {
        let spends = store.transactions.filter { $0.amount < 0 }
        let grouped = Dictionary(grouping: spends, by: \.category)
        return grouped.map { ($0.key, abs($0.value.reduce(0) { $0 + $1.amount })) }.sorted { $0.1 > $1.1 }
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Chart(spendByCategory, id: \.0) { item in
                        BarMark(x: .value("Category", item.0.title), y: .value("Spend", item.1))
                            .foregroundStyle(item.0.tint)
                    }
                    .frame(height: 240)
                    ForEach(spendByCategory, id: \.0) { item in
                        HStack {
                            Text(item.0.title)
                            Spacer()
                            Text(SCBFormat.money(item.1)).monospacedDigit()
                        }
                        .foregroundColor(SCBTheme.ink)
                    }
                }
                .padding(20)
            }
            .navigationTitle("Insights")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
        }
    }
}

struct BranchesView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var region = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: -28.7744, longitude: 114.6089),
        span: MKCoordinateSpan(latitudeDelta: 0.18, longitudeDelta: 0.18)
    )

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                Map(coordinateRegion: $region, annotationItems: SeedData.geraldtonBranches) { branch in
                    MapAnnotation(coordinate: CLLocationCoordinate2D(latitude: branch.latitude, longitude: branch.longitude)) {
                        VStack(spacing: 2) {
                            Image(systemName: branch.kind == "ATM" ? "banknote" : "building.columns.fill")
                                .foregroundColor(.white)
                                .padding(6)
                                .background(SCBTheme.navy)
                                .clipShape(Circle())
                            Text(branch.kind).font(.system(size: 9, weight: .bold)).foregroundColor(SCBTheme.navy)
                        }
                    }
                }
                .frame(height: 280)
                List(SeedData.geraldtonBranches) { branch in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(branch.name).font(.headline)
                        Text("\(branch.address), \(branch.suburb)").font(.caption).foregroundColor(SCBTheme.muted)
                        Text(branch.hours).font(.caption2).foregroundColor(SCBTheme.gold)
                    }
                }
            }
            .navigationTitle("Branches")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
        }
    }
}

struct NotificationsView: View {
    @EnvironmentObject private var store: BankStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            List {
                ForEach(store.notices) { notice in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(notice.title).font(.headline)
                        Text(notice.body).font(.subheadline).foregroundColor(SCBTheme.muted)
                        Text(SCBFormat.dayTime.string(from: notice.date)).font(.caption2).foregroundColor(SCBTheme.muted)
                    }
                }
            }
            .navigationTitle("Notifications")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
            .onAppear { store.markNoticesRead() }
        }
    }
}

struct SettingsView: View {
    @EnvironmentObject private var store: BankStore
    @EnvironmentObject private var lock: LockController
    @Environment(\.dismiss) private var dismiss
    @State private var holder = ""
    @State private var newPIN = ""
    @State private var changingPIN = false

    var body: some View {
        NavigationView {
            Form {
                Section("Profile") {
                    TextField("Account holder", text: $holder)
                    Button("Save name") {
                        store.updateHolder(holder)
                        SCBHaptics.success()
                    }
                }
                Section("Security") {
                    Toggle("Unlock with \(lock.biometryName)", isOn: Binding(
                        get: { lock.faceIDEnabled },
                        set: { lock.setFaceIDEnabled($0) }
                    ))
                    Picker("Auto-lock", selection: Binding(
                        get: { lock.autoLock },
                        set: { lock.setAutoLock($0) }
                    )) {
                        ForEach(AutoLockTimeout.allCases) { Text($0.title).tag($0) }
                    }
                    Button("Change PIN") { changingPIN = true }
                }
                Section("Incoming payments") {
                    Toggle("Payment alerts", isOn: $store.incomingEnabled)
                    Picker("Pace", selection: $store.incomingPace) {
                        ForEach(IncomingPace.allCases) { Text($0.title).tag($0) }
                    }
                }
                Section("Apple Wallet") {
                    Button("Pass certificate & IDs") { store.presentedSheet = .wallet }
                }
            }
            .navigationTitle("Settings")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
            .onAppear { holder = store.holderName }
            .onChange(of: store.incomingEnabled) { _ in store.persist(); store.scheduleIncomingIfNeeded() }
            .onChange(of: store.incomingPace) { _ in store.persist(); store.scheduleIncomingIfNeeded() }
            .sheet(isPresented: $changingPIN) {
                ChangePINView()
            }
        }
    }
}

struct ChangePINView: View {
    @EnvironmentObject private var lock: LockController
    @Environment(\.dismiss) private var dismiss
    @State private var current = ""
    @State private var next = ""
    @State private var stage = 0
    @State private var message = "Enter current PIN"

    var body: some View {
        ZStack {
            SCBTheme.heroGradient.ignoresSafeArea()
            VStack(spacing: 18) {
                Text(message).foregroundColor(.white)
                PINPad(pin: stage == 0 ? $current : $next, length: lock.pinLength) { value in
                    if stage == 0 {
                        if lock.verifyPIN(value) {
                            lock.lock()
                            stage = 1
                            message = "Enter a new PIN"
                        } else {
                            current = ""
                        }
                    } else {
                        lock.setPIN(value)
                        dismiss()
                    }
                }
                Button("Cancel") { dismiss() }.foregroundColor(SCBTheme.goldBright)
            }
        }
    }
}

struct WalletSettingsView: View {
    @EnvironmentObject private var store: BankStore
    @EnvironmentObject private var wallet: WalletPassController
    @Environment(\.dismiss) private var dismiss
    @State private var password = ""
    @State private var showPicker = false

    var body: some View {
        NavigationView {
            Form {
                Section {
                    Text("Import your Pass Type ID certificate (.p12) and enter its Pass Type ID + Team ID. Southern Cross then builds a store card with your name, last 4, Everyday balance, account QR, and nearby branches.")
                        .font(.footnote)
                        .foregroundColor(SCBTheme.muted)
                    TextField("Pass Type ID", text: $store.passTypeID)
                        .textInputAutocapitalization(.never)
                    TextField("Team ID", text: $store.teamID)
                        .textInputAutocapitalization(.never)
                    SecureField("Certificate password", text: $password)
                    Button(wallet.hasCertificate ? "Replace .p12 certificate" : "Import .p12 certificate") {
                        showPicker = true
                    }
                    if wallet.hasCertificate {
                        Button("Remove certificate", role: .destructive) { wallet.clearCertificate() }
                    }
                    if let message = wallet.statusMessage {
                        Text(message).font(.footnote)
                    }
                }
                Section {
                    AddPassButton {
                        store.persist()
                        wallet.addToWallet(bank: store)
                    }
                    .frame(height: 44)
                }
            }
            .navigationTitle("Apple Wallet pass")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { store.persist(); dismiss() } } }
            .sheet(isPresented: $showPicker) {
                P12Picker { url in
                    do {
                        try wallet.importCertificate(url: url, password: password)
                        store.persist()
                    } catch {
                        wallet.statusMessage = error.localizedDescription
                    }
                    showPicker = false
                }
            }
        }
    }
}
