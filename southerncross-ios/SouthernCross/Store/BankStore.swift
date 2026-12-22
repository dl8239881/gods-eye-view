import Combine
import Foundation
import SwiftUI
import UIKit
import UserNotifications

@MainActor
final class BankStore: ObservableObject {
    static let shared = BankStore()

    @Published var holderName: String
    @Published var accounts: [Account]
    @Published var goals: [SavingsGoal]
    @Published var transactions: [LedgerEntry]
    @Published var payees: [Payee]
    @Published var inbox: [InboxItem]
    @Published var scheduled: [ScheduledPayment]
    @Published var notices: [BankNotice]
    @Published var cardFrozen: Bool
    @Published var contactless: Bool
    @Published var onlinePayments: Bool
    @Published var atmWithdrawals: Bool
    @Published var international: Bool
    @Published var cardLast4: String
    @Published var cardExpiry: String
    @Published var hasCompletedOnboarding: Bool
    @Published var incomingPace: IncomingPace
    @Published var incomingEnabled: Bool
    @Published var holdings: [Holding]
    @Published var orders: [TradeOrder]
    @Published var watchlist: [String]
    @Published var alerts: [PriceAlert]
    @Published var passTypeID: String
    @Published var teamID: String
    @Published var roundUps: [RoundUpRecord]
    @Published var roundUpGoalId: String?
    @Published var selectedTab: AppTab = .home
    @Published var showSplash = true
    @Published var presentedSheet: AppSheet?
    @Published var inAppBanner: InAppBanner?
    @Published var searchText = ""
    @Published var notificationStatus: UNAuthorizationStatus = .notDetermined
    @Published var celebrationGoal: SavingsGoal?

    private let storageKey = "southerncross.bank.state.v1"
    private var incomingWork: DispatchWorkItem?
    private var bannerClear: DispatchWorkItem?
    private var incomingIndex = 0
    private var requestTimer: Timer?
    weak var market: MarketStore?

    enum AppSheet: Identifiable {
        case pay, request, transfer, inbox, notifications, settings, editAccount(String), contacts, insights, branches, scheduled, wallet, alerts, searchTx, goals, roundUps, widgets
        var id: String {
            switch self {
            case .pay: return "pay"
            case .request: return "request"
            case .transfer: return "transfer"
            case .inbox: return "inbox"
            case .notifications: return "notifications"
            case .settings: return "settings"
            case .editAccount(let id): return "edit-\(id)"
            case .contacts: return "contacts"
            case .insights: return "insights"
            case .branches: return "branches"
            case .scheduled: return "scheduled"
            case .wallet: return "wallet"
            case .alerts: return "alerts"
            case .searchTx: return "searchTx"
            case .goals: return "goals"
            case .roundUps: return "roundUps"
            case .widgets: return "widgets"
            }
        }
    }

    struct InAppBanner: Identifiable, Equatable {
        var id = UUID()
        var title: String
        var body: String
    }

    var everyday: Account { accounts.first(where: { $0.kind == .everyday }) ?? accounts[0] }
    var savings: Account { accounts.first(where: { $0.kind == .savings }) ?? accounts[0] }
    var credit: Account { accounts.first(where: { $0.kind == .credit }) ?? accounts[0] }

    var unreadCount: Int {
        notices.filter(\.unread).count + inbox.filter(\.unread).count
    }

    var filteredTransactions: [LedgerEntry] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let sorted = transactions.sorted { $0.date > $1.date }
        guard !q.isEmpty else { return sorted }
        return sorted.filter {
            $0.merchant.lowercased().contains(q) || $0.detail.lowercased().contains(q) || $0.category.title.lowercased().contains(q)
        }
    }

    init() {
        let seed = SeedData.fresh()
        holderName = seed.holderName
        accounts = seed.accounts
        goals = seed.goals
        transactions = seed.transactions
        payees = seed.payees
        inbox = seed.inbox
        scheduled = seed.scheduled
        notices = seed.notices
        cardFrozen = seed.cardFrozen
        contactless = seed.contactless
        onlinePayments = seed.onlinePayments
        atmWithdrawals = seed.atmWithdrawals
        international = seed.international
        cardLast4 = seed.cardLast4
        cardExpiry = seed.cardExpiry
        hasCompletedOnboarding = seed.hasCompletedOnboarding
        incomingPace = seed.incomingPace
        incomingEnabled = seed.incomingEnabled
        holdings = seed.holdings
        orders = seed.orders
        watchlist = seed.watchlist
        alerts = seed.alerts
        passTypeID = seed.passTypeID
        teamID = seed.teamID
        roundUps = seed.roundUps
        roundUpGoalId = seed.roundUpGoalId
        load()
        applyLaunchArguments()
        startRequestTimer()
    }

    func persist() {
        let state = PersistedState(
            holderName: holderName,
            accounts: accounts,
            goals: goals,
            transactions: transactions,
            payees: payees,
            inbox: inbox,
            scheduled: scheduled,
            notices: notices,
            cardFrozen: cardFrozen,
            contactless: contactless,
            onlinePayments: onlinePayments,
            atmWithdrawals: atmWithdrawals,
            international: international,
            cardLast4: cardLast4,
            cardExpiry: cardExpiry,
            hasCompletedOnboarding: hasCompletedOnboarding,
            incomingPace: incomingPace,
            incomingEnabled: incomingEnabled,
            holdings: holdings,
            orders: orders,
            watchlist: watchlist,
            alerts: alerts,
            pinLength: 0,
            faceIDEnabled: false,
            autoLock: .immediately,
            passTypeID: passTypeID,
            teamID: teamID,
            roundUps: roundUps,
            roundUpGoalId: roundUpGoalId
        )
        if let data = try? JSONEncoder().encode(state) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
        if let market {
            WidgetBridge.publish(bank: self, market: market)
        }
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let state = try? JSONDecoder().decode(PersistedState.self, from: data) else { return }
        holderName = state.holderName
        accounts = state.accounts
        goals = state.goals
        transactions = state.transactions
        payees = state.payees
        inbox = state.inbox
        scheduled = state.scheduled
        notices = state.notices
        cardFrozen = state.cardFrozen
        contactless = state.contactless
        onlinePayments = state.onlinePayments
        atmWithdrawals = state.atmWithdrawals
        international = state.international
        cardLast4 = state.cardLast4
        cardExpiry = state.cardExpiry
        hasCompletedOnboarding = state.hasCompletedOnboarding
        incomingPace = state.incomingPace
        incomingEnabled = state.incomingEnabled
        holdings = state.holdings
        orders = state.orders
        watchlist = state.watchlist
        alerts = state.alerts
        passTypeID = state.passTypeID
        teamID = state.teamID
        roundUps = state.roundUps
        roundUpGoalId = state.roundUpGoalId ?? state.goals.first(where: \.roundUpEnabled)?.id
    }

    private func applyLaunchArguments() {
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-SCBHoldSplash") { showSplash = true }
        if args.contains("-SCBSkipOnboarding") { hasCompletedOnboarding = true }
        if let idx = args.firstIndex(of: "-SCBScreen"), args.indices.contains(idx + 1) {
            hasCompletedOnboarding = true
            showSplash = args[idx + 1] == "splash"
            switch args[idx + 1] {
            case "home": selectedTab = .home
            case "pay", "contacts": selectedTab = .pay
            case "invest", "portfolio", "stock": selectedTab = .invest
            case "card", "wallet": selectedTab = .card
            case "insights": presentedSheet = .insights
            case "branches": presentedSheet = .branches
            case "settings": presentedSheet = .settings
            case "goals": presentedSheet = .goals
            case "roundups": presentedSheet = .roundUps
            case "widgets": presentedSheet = .widgets
            case "alerts": presentedSheet = .alerts
            case "inbox", "request": presentedSheet = args[idx + 1] == "request" ? .request : .inbox
            default: break
            }
            if args[idx + 1] == "contacts" { presentedSheet = .contacts }
            if args[idx + 1] == "wallet" { presentedSheet = .wallet }
            if args[idx + 1] == "pay" { presentedSheet = .pay }
            if args[idx + 1] == "request" { selectedTab = .pay }
        }
    }

    func requestNotificationPermission() {
        SCBNotifier.shared.requestPermission()
        refreshNotificationStatus()
    }

    func refreshNotificationStatus() {
        Task {
            notificationStatus = await SCBNotifier.shared.status()
        }
    }

    func handleBecameActive() {
        refreshNotificationStatus()
        scheduleIncomingIfNeeded()
        settleDueRequests()
        startRequestTimer()
        Task { await market?.refreshAlerts() }
    }

    func handleEnteredBackground() {
        settleDueRequests()
        MarketRefreshScheduler.schedule()
    }

    func account(id: String) -> Account? {
        accounts.first(where: { $0.id == id })
    }

    func updateAccount(id: String, name: String? = nil, balance: Double? = nil) {
        guard let idx = accounts.firstIndex(where: { $0.id == id }) else { return }
        if let name { accounts[idx].name = name }
        if let balance {
            accounts[idx].balance = balance
            if accounts[idx].kind == .credit, let limit = accounts[idx].creditLimit {
                accounts[idx].available = max(0, limit + min(0, balance))
            } else {
                accounts[idx].available = balance
            }
        }
        persist()
    }

    func updateHolder(_ name: String) {
        holderName = name
        persist()
    }

    func post(banner title: String, body: String, notify: Bool = true) {
        inAppBanner = InAppBanner(title: title, body: body)
        bannerClear?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.inAppBanner = nil }
        bannerClear = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.2, execute: work)
        notices.insert(BankNotice(id: UUID().uuidString, title: title, body: body, date: Date(), unread: true), at: 0)
        if notify {
            SCBNotifier.shared.send(title: title, body: body)
        }
        persist()
    }

    func markNoticesRead() {
        for i in notices.indices { notices[i].unread = false }
        for i in inbox.indices { inbox[i].unread = false }
        persist()
    }

    @discardableResult
    func pay(from accountId: String, to payee: Payee, amount: Double, note: String) -> Bool {
        guard amount > 0, let idx = accounts.firstIndex(where: { $0.id == accountId }) else { return false }
        if accounts[idx].kind != .credit && accounts[idx].available < amount { return false }
        accounts[idx].balance -= amount
        accounts[idx].available -= amount
        transactions.insert(
            LedgerEntry(id: UUID().uuidString, accountId: accountId, merchant: payee.name, detail: note.isEmpty ? "PayID \(payee.payId)" : note, amount: -amount, category: .transfer, date: Date(), pending: false),
            at: 0
        )
        persist()
        applyRoundUp(purchaseAmount: amount, merchant: payee.name)
        post(banner: "Payment sent", body: "\(SCBFormat.money(amount)) to \(payee.name)")
        SCBHaptics.success()
        return true
    }

    func requestMoney(from payee: Payee, amount: Double, note: String) {
        let delay = requestDelay()
        let acceptAt = Date().addingTimeInterval(delay)
        let item = InboxItem(
            id: UUID().uuidString,
            kind: .outgoingRequest,
            name: payee.name,
            amount: amount,
            note: note,
            date: Date(),
            unread: false,
            acceptAt: acceptAt
        )
        inbox.insert(item, at: 0)
        persist()
        requestNotificationPermission()
        SCBNotifier.shared.schedule(
            id: requestNotificationID(item.id),
            title: "Southern Cross",
            body: "\(payee.name) paid your request of \(SCBFormat.money(amount))",
            at: acceptAt
        )
        startRequestTimer()
        post(banner: "Request sent", body: "\(SCBFormat.money(amount)) from \(payee.name)", notify: false)
        SCBHaptics.success()
    }

    func settleDueRequests(now: Date = Date()) {
        let due = inbox.filter { $0.isPendingOutgoing && ($0.acceptAt ?? .distantFuture) <= now }
        guard !due.isEmpty else { return }
        for item in due {
            settleOutgoingRequest(item, notifyIfMissed: true)
        }
    }

    private func settleOutgoingRequest(_ item: InboxItem, notifyIfMissed: Bool) {
        guard let idx = inbox.firstIndex(where: { $0.id == item.id }), inbox[idx].isPendingOutgoing else { return }
        guard let accountIndex = accounts.firstIndex(where: { $0.kind == .everyday }) else { return }
        accounts[accountIndex].balance += item.amount
        accounts[accountIndex].available += item.amount
        transactions.insert(
            LedgerEntry(
                id: UUID().uuidString,
                accountId: "everyday",
                merchant: item.name,
                detail: item.note.isEmpty ? "Request paid" : item.note,
                amount: item.amount,
                category: .income,
                date: Date(),
                pending: false
            ),
            at: 0
        )
        inbox[idx].settled = true
        inbox[idx].unread = true
        persist()
        SCBHaptics.success()
        let body = "\(item.name) paid your request of \(SCBFormat.money(item.amount))"
        inAppBanner = InAppBanner(title: "Request paid", body: body)
        notices.insert(BankNotice(id: UUID().uuidString, title: "Request paid", body: body, date: Date(), unread: true), at: 0)
        if notifyIfMissed, let acceptAt = item.acceptAt, Date().timeIntervalSince(acceptAt) > 2 {
            SCBNotifier.shared.cancel(id: requestNotificationID(item.id))
            SCBNotifier.shared.send(title: "Southern Cross", body: body, id: requestNotificationID(item.id) + ".settled")
        }
        persist()
    }

    private func requestDelay() -> TimeInterval {
        let args = ProcessInfo.processInfo.arguments
        if let idx = args.firstIndex(of: "-SCBRequestDelay"), args.indices.contains(idx + 1), let value = Double(args[idx + 1]), value > 0 {
            return min(value, 300)
        }
        return Double.random(in: 20...300)
    }

    private func requestNotificationID(_ id: String) -> String {
        "southerncross.request.\(id)"
    }

    private func startRequestTimer() {
        requestTimer?.invalidate()
        guard inbox.contains(where: \.isPendingOutgoing) else { return }
        requestTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.settleDueRequests()
                self?.objectWillChange.send()
            }
        }
    }

    func acceptRequest(_ item: InboxItem) {
        guard let idx = accounts.firstIndex(where: { $0.kind == .everyday }) else { return }
        accounts[idx].balance -= item.amount
        accounts[idx].available -= item.amount
        transactions.insert(LedgerEntry(id: UUID().uuidString, accountId: "everyday", merchant: item.name, detail: item.note, amount: -item.amount, category: .transfer, date: Date(), pending: false), at: 0)
        inbox.removeAll { $0.id == item.id }
        persist()
        applyRoundUp(purchaseAmount: item.amount, merchant: item.name)
        post(banner: "Request paid", body: "\(SCBFormat.money(item.amount)) to \(item.name)")
    }

    func transfer(from: String, to: String, amount: Double) -> Bool {
        guard amount > 0, from != to,
              let fi = accounts.firstIndex(where: { $0.id == from }),
              let ti = accounts.firstIndex(where: { $0.id == to }) else { return false }
        if accounts[fi].kind != .credit && accounts[fi].available < amount { return false }
        accounts[fi].balance -= amount
        accounts[fi].available -= amount
        accounts[ti].balance += amount
        if accounts[ti].kind == .credit, let limit = accounts[ti].creditLimit {
            accounts[ti].available = max(0, limit + min(0, accounts[ti].balance))
        } else {
            accounts[ti].available = accounts[ti].balance
        }
        transactions.insert(LedgerEntry(id: UUID().uuidString, accountId: from, merchant: "Transfer to \(accounts[ti].name)", detail: "Internal", amount: -amount, category: .transfer, date: Date(), pending: false), at: 0)
        transactions.insert(LedgerEntry(id: UUID().uuidString, accountId: to, merchant: "Transfer from \(accounts[fi].name)", detail: "Internal", amount: amount, category: .transfer, date: Date(), pending: false), at: 0)
        persist()
        post(banner: "Transfer complete", body: "\(SCBFormat.money(amount)) moved to \(accounts[ti].name)")
        SCBHaptics.success()
        return true
    }

    func addScheduled(payee: String, amount: Double, cadence: String, date: Date) {
        scheduled.insert(ScheduledPayment(id: UUID().uuidString, payeeName: payee, amount: amount, nextDate: date, cadence: cadence, fromAccountId: "everyday"), at: 0)
        persist()
    }

    func upsertPayee(_ payee: Payee) {
        if let idx = payees.firstIndex(where: { $0.id == payee.id }) {
            payees[idx] = payee
        } else {
            payees.insert(payee, at: 0)
        }
        persist()
    }

    func deletePayee(_ id: String) {
        payees.removeAll { $0.id == id }
        persist()
    }

    func importPayees(_ incoming: [Payee]) {
        for payee in incoming {
            if let idx = payees.firstIndex(where: { $0.id == payee.id || (!$0.phone.isEmpty && $0.phone == payee.phone) || (!$0.email.isEmpty && $0.email == payee.email) }) {
                var merged = payee
                merged.id = payees[idx].id
                payees[idx] = merged
            } else {
                payees.append(payee)
            }
        }
        persist()
        post(banner: "Payees updated", body: "\(incoming.count) contact\(incoming.count == 1 ? "" : "s") ready for PayID.", notify: false)
    }

    func toggleFreeze() {
        cardFrozen.toggle()
        persist()
        SCBHaptics.freeze()
        post(banner: cardFrozen ? "Card frozen" : "Card unfrozen", body: cardFrozen ? "New purchases are paused." : "Your Southern Cross card is active again.")
    }

    func applyTrade(order: TradeOrder, holding: Holding?) {
        if let holding {
            if let idx = holdings.firstIndex(where: { $0.symbol == holding.symbol }) {
                if holding.quantity <= 0.0000001 {
                    holdings.remove(at: idx)
                } else {
                    holdings[idx] = holding
                }
            } else if holding.quantity > 0 {
                holdings.append(holding)
            }
        }
        orders.insert(order, at: 0)
        if let idx = accounts.firstIndex(where: { $0.kind == .everyday }) {
            let delta = order.side == .buy ? -order.audAmount : order.audAmount
            accounts[idx].balance += delta
            accounts[idx].available += delta
        }
        transactions.insert(
            LedgerEntry(
                id: UUID().uuidString,
                accountId: "everyday",
                merchant: "\(order.side == .buy ? "Buy" : "Sell") \(order.symbol)",
                detail: String(format: "%.4g units", order.quantity),
                amount: order.side == .buy ? -order.audAmount : order.audAmount,
                category: .investing,
                date: Date(),
                pending: false
            ),
            at: 0
        )
        persist()
        post(banner: order.side == .buy ? "Order filled" : "Sale filled", body: "\(order.symbol) · \(SCBFormat.money(order.audAmount))")
    }

    func toggleWatch(_ symbol: String) {
        if let idx = watchlist.firstIndex(of: symbol) {
            watchlist.remove(at: idx)
        } else {
            watchlist.append(symbol)
        }
        persist()
    }

    func isWatched(_ symbol: String) -> Bool {
        watchlist.contains(symbol)
    }

    func addAlert(_ alert: PriceAlert) {
        alerts.insert(alert, at: 0)
        persist()
        requestNotificationPermission()
        Task { await market?.refreshAlerts() }
    }

    func deleteAlert(_ id: String) {
        alerts.removeAll { $0.id == id }
        persist()
    }

    func markAlertTriggered(_ id: String) {
        if let idx = alerts.firstIndex(where: { $0.id == id }) {
            alerts[idx].triggered = true
            persist()
        }
    }

    func upsertGoal(_ goal: SavingsGoal) {
        if let idx = goals.firstIndex(where: { $0.id == goal.id }) {
            goals[idx] = goal
        } else {
            goals.insert(goal, at: 0)
        }
        if goal.roundUpEnabled {
            roundUpGoalId = goal.id
            for i in goals.indices where goals[i].id != goal.id {
                goals[i].roundUpEnabled = false
            }
        } else if roundUpGoalId == goal.id {
            roundUpGoalId = goals.first(where: \.roundUpEnabled)?.id
        }
        persist()
    }

    func deleteGoal(_ id: String) {
        goals.removeAll { $0.id == id }
        roundUps.removeAll { $0.goalId == id }
        if roundUpGoalId == id { roundUpGoalId = goals.first?.id }
        persist()
    }

    @discardableResult
    func moveToGoal(_ id: String, amount: Double) -> Bool {
        guard amount > 0, let goalIndex = goals.firstIndex(where: { $0.id == id }),
              let accountIndex = accounts.firstIndex(where: { $0.kind == .everyday }),
              accounts[accountIndex].available >= amount else { return false }
        accounts[accountIndex].balance -= amount
        accounts[accountIndex].available -= amount
        goals[goalIndex].saved += amount
        transactions.insert(
            LedgerEntry(id: UUID().uuidString, accountId: "everyday", merchant: "Goal · \(goals[goalIndex].name)", detail: "Moved to savings goal", amount: -amount, category: .transfer, date: Date(), pending: false),
            at: 0
        )
        celebrateIfNeeded(goalIndex)
        persist()
        SCBHaptics.success()
        return true
    }

    @discardableResult
    func moveFromGoal(_ id: String, amount: Double) -> Bool {
        guard amount > 0, let goalIndex = goals.firstIndex(where: { $0.id == id }),
              goals[goalIndex].saved >= amount,
              let accountIndex = accounts.firstIndex(where: { $0.kind == .everyday }) else { return false }
        goals[goalIndex].saved -= amount
        if goals[goalIndex].saved + 0.0001 < goals[goalIndex].target {
            goals[goalIndex].celebrated = false
        }
        accounts[accountIndex].balance += amount
        accounts[accountIndex].available += amount
        transactions.insert(
            LedgerEntry(id: UUID().uuidString, accountId: "everyday", merchant: "Goal · \(goals[goalIndex].name)", detail: "Moved back to Everyday", amount: amount, category: .transfer, date: Date(), pending: false),
            at: 0
        )
        persist()
        SCBHaptics.success()
        return true
    }

    @discardableResult
    func recordCardPurchase(merchant: String, amount: Double) -> Bool {
        let name = merchant.trimmingCharacters(in: .whitespacesAndNewlines)
        guard amount > 0, !name.isEmpty, !cardFrozen, contactless || onlinePayments,
              let idx = accounts.firstIndex(where: { $0.kind == .everyday }),
              accounts[idx].available >= amount else { return false }
        accounts[idx].balance -= amount
        accounts[idx].available -= amount
        transactions.insert(
            LedgerEntry(id: UUID().uuidString, accountId: "everyday", merchant: name, detail: "Card purchase", amount: -amount, category: .shopping, date: Date(), pending: false),
            at: 0
        )
        persist()
        applyRoundUp(purchaseAmount: amount, merchant: name)
        post(banner: "Card purchase", body: "\(SCBFormat.money(amount)) at \(name)")
        SCBHaptics.success()
        return true
    }

    private func applyRoundUp(purchaseAmount: Double, merchant: String) {
        guard let goalId = roundUpGoalId ?? goals.first(where: \.roundUpEnabled)?.id,
              let goalIndex = goals.firstIndex(where: { $0.id == goalId }),
              goals[goalIndex].roundUpEnabled else { return }
        let increment = max(1, goals[goalIndex].roundUpIncrement)
        let delta = Self.roundUpDelta(amount: purchaseAmount, increment: increment)
        guard delta > 0.0001,
              let accountIndex = accounts.firstIndex(where: { $0.kind == .everyday }),
              accounts[accountIndex].available >= delta else { return }
        accounts[accountIndex].balance -= delta
        accounts[accountIndex].available -= delta
        goals[goalIndex].saved += delta
        roundUps.insert(
            RoundUpRecord(
                id: UUID().uuidString,
                goalId: goals[goalIndex].id,
                goalName: goals[goalIndex].name,
                merchant: merchant,
                purchaseAmount: purchaseAmount,
                roundUpAmount: delta,
                increment: increment,
                date: Date()
            ),
            at: 0
        )
        transactions.insert(
            LedgerEntry(id: UUID().uuidString, accountId: "everyday", merchant: "Round-up · \(goals[goalIndex].name)", detail: merchant, amount: -delta, category: .transfer, date: Date(), pending: false),
            at: 0
        )
        celebrateIfNeeded(goalIndex)
        persist()
    }

    static func roundUpDelta(amount: Double, increment: Double) -> Double {
        let cents = (amount * 100).rounded() / 100
        let step = max(increment, 0.01)
        let remainder = (cents / step).rounded(.towardZero) * step
        let gap = ((cents - remainder) * 100).rounded() / 100
        if gap < 0.001 { return 0 }
        return ((step - gap) * 100).rounded() / 100
    }

    private func celebrateIfNeeded(_ index: Int) {
        guard goals.indices.contains(index), goals[index].isReached, !goals[index].celebrated else { return }
        goals[index].celebrated = true
        celebrationGoal = goals[index]
        SCBHaptics.success()
        SCBHaptics.thud()
    }

    func scheduleIncomingIfNeeded() {
        incomingWork?.cancel()
        guard incomingEnabled, hasCompletedOnboarding else { return }
        let delay = Double.random(in: incomingPace.interval)
        let work = DispatchWorkItem { [weak self] in
            self?.simulateIncoming()
        }
        incomingWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    private func simulateIncoming() {
        let samples: [(String, Double, String)] = [
            ("Amelia Crowe", 28.00, "Lunch split"),
            ("Jonah Hale", 65.00, "Fuel share"),
            ("Priya Raman", 18.50, "Cafe"),
            ("Batavia Health", 120.00, "Roster bonus")
        ]
        let sample = samples[incomingIndex % samples.count]
        incomingIndex += 1
        if let idx = accounts.firstIndex(where: { $0.kind == .everyday }) {
            accounts[idx].balance += sample.1
            accounts[idx].available += sample.1
        }
        transactions.insert(LedgerEntry(id: UUID().uuidString, accountId: "everyday", merchant: sample.0, detail: sample.2, amount: sample.1, category: .income, date: Date(), pending: false), at: 0)
        persist()
        post(banner: "Payment received", body: "\(SCBFormat.money(sample.1)) from \(sample.0)")
        scheduleIncomingIfNeeded()
    }
}
