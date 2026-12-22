import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var store: BankStore

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                topBar
                hero
                accountStrip
                goalsStrip
                actions
                ledger
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .background(SCBTheme.paper.ignoresSafeArea())
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            SCBMark(size: 34)
            VStack(alignment: .leading, spacing: 0) {
                Text("Southern Cross")
                    .font(.system(size: 16, weight: .semibold, design: .serif))
                    .foregroundColor(SCBTheme.ink)
                Text(store.holderName)
                    .font(.system(size: 12))
                    .foregroundColor(SCBTheme.muted)
            }
            Spacer()
            Button {
                SCBHaptics.tap()
                store.presentedSheet = .searchTx
            } label: {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(SCBTheme.ink)
                    .frame(width: 38, height: 38)
                    .background(SCBTheme.surface)
                    .clipShape(Circle())
            }
            Button {
                SCBHaptics.tap()
                store.presentedSheet = .notifications
            } label: {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: "bell")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(SCBTheme.ink)
                        .frame(width: 38, height: 38)
                        .background(SCBTheme.surface)
                        .clipShape(Circle())
                    if store.unreadCount > 0 {
                        Text(store.unreadCount > 9 ? "9+" : "\(store.unreadCount)")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 1)
                            .background(SCBTheme.badge)
                            .clipShape(Capsule())
                            .offset(x: 4, y: -3)
                    }
                }
            }
            .buttonStyle(.plain)
        }
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Everyday ··\(SCBFormat.last4(store.everyday.number))")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.white.opacity(0.72))
            RollingBalanceText(value: store.everyday.balance)
            Text("BSB \(SCBFormat.bsb(store.everyday.bsb))  ·  PayID ready")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(SCBTheme.goldBright.opacity(0.9))
        }
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(SCBTheme.heroGradient)
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(SCBTheme.gold.opacity(0.28), lineWidth: 1)
        )
        .onLongPressGesture {
            SCBHaptics.press()
            store.presentedSheet = .editAccount(store.everyday.id)
        }
    }

    private var accountStrip: some View {
        HStack(spacing: 12) {
            accountChip(store.savings)
            accountChip(store.credit)
        }
    }

    private func accountChip(_ account: Account) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(account.name)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(SCBTheme.muted)
            Text(SCBFormat.money(account.balance))
                .font(.system(size: 18, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundColor(SCBTheme.ink)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
            if account.kind == .savings, let bonus = account.bonusRate {
                Text(String(format: "%.2f%% bonus", bonus))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(SCBTheme.gold)
            }
            if account.kind == .credit {
                Text("Available \(SCBFormat.money(account.available))")
                    .font(.system(size: 11))
                    .foregroundColor(SCBTheme.muted)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(SCBTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .onLongPressGesture {
            SCBHaptics.press()
            store.presentedSheet = .editAccount(account.id)
        }
    }

    private var goalsStrip: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Savings goals")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(SCBTheme.ink)
                Spacer()
                Button("See all") {
                    SCBHaptics.tap()
                    store.presentedSheet = .goals
                }
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(SCBTheme.gold)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(store.goals.prefix(4)) { goal in
                        Button {
                            store.presentedSheet = .goals
                        } label: {
                            HStack(spacing: 10) {
                                GoalRing(progress: goal.progress, label: goal.emoji, symbol: goal.symbol)
                                    .frame(width: 42, height: 42)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(goal.name)
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundColor(SCBTheme.ink)
                                        .lineLimit(1)
                                    Text("\(Int((goal.progress * 100).rounded()))%")
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundColor(SCBTheme.gold)
                                }
                            }
                            .padding(10)
                            .background(SCBTheme.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var actions: some View {
        HStack(spacing: 10) {
            action("Pay", "arrow.up.right") { store.presentedSheet = .pay }
            action("Request", "arrow.down.left") { store.presentedSheet = .request }
            action("Transfer", "arrow.left.arrow.right") { store.presentedSheet = .transfer }
            action("Inbox", "tray") { store.presentedSheet = .inbox }
        }
    }

    private func action(_ title: String, _ symbol: String, _ tap: @escaping () -> Void) -> some View {
        Button {
            SCBHaptics.tap()
            tap()
        } label: {
            VStack(spacing: 8) {
                Image(systemName: symbol)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(SCBTheme.navy)
                    .frame(width: 42, height: 42)
                    .background(SCBTheme.goldSoft)
                    .clipShape(Circle())
                Text(title)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(SCBTheme.ink)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(PressScaleStyle())
    }

    private var ledger: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Today")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(SCBTheme.ink)
                Spacer()
                Button("Insights") {
                    SCBHaptics.tap()
                    store.presentedSheet = .insights
                }
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(SCBTheme.gold)
            }
            GlassCard(padding: 12) {
                VStack(spacing: 4) {
                    ForEach(store.transactions.prefix(6)) { entry in
                        TransactionRow(entry: entry)
                    }
                }
            }
        }
    }
}

struct EditAccountView: View {
    @EnvironmentObject private var store: BankStore
    @Environment(\.dismiss) private var dismiss
    let accountId: String
    @State private var name = ""
    @State private var balance = ""
    @State private var holder = ""

    var body: some View {
        NavigationView {
            Form {
                Section("Account") {
                    TextField("Name", text: $name)
                    TextField("Balance", text: $balance)
                        .keyboardType(.numbersAndPunctuation)
                }
                Section("Cardholder") {
                    TextField("Holder name", text: $holder)
                }
            }
            .navigationTitle("Edit")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        store.updateAccount(id: accountId, name: name, balance: Double(balance))
                        store.updateHolder(holder)
                        SCBHaptics.success()
                        dismiss()
                    }
                }
            }
            .onAppear {
                if let account = store.account(id: accountId) {
                    name = account.name
                    balance = String(format: "%.2f", account.balance)
                }
                holder = store.holderName
            }
        }
    }
}

struct TransactionSearchView: View {
    @EnvironmentObject private var store: BankStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            List(store.filteredTransactions) { entry in
                TransactionRow(entry: entry)
            }
            .searchable(text: $store.searchText, prompt: "Merchant, category, note")
            .navigationTitle("Transactions")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
        }
    }
}
