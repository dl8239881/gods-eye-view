import Combine
import Foundation
import SwiftUI

@MainActor
final class FleecaStore: ObservableObject {
    @Published var holderName: String
    @Published var accountLast4: String
    @Published var newAccountLast4: String
    @Published var balance: Double
    @Published var transactions: [LedgerEntry]
    @Published var contacts: [Contact]
    @Published var inbox: [InboxItem]
    @Published var cardFrozen: Bool
    @Published var contactless: Bool
    @Published var onlinePayments: Bool
    @Published var spendingLimit: Double
    @Published var chargeNotifications: Bool
    @Published var notificationFees: Bool
    @Published var hasCompletedOnboarding: Bool
    @Published var advisorBooking: AdvisorBooking?
    @Published var creditRequest: CreditRequest?
    @Published var rentedBox: String?
    @Published var unreadCount: Int
    @Published var selectedTab: AppTab = .home
    @Published var presentedSheet: AppSheet?
    @Published var freezeBannerVisible = false

    private let storageKey = "fleeca.bank.state.v1"
    private var pendingNotificationFees = 0
    private var lastNotificationFeeAt: Date?
    private var notificationFeeWork: DispatchWorkItem?
    private let notificationFeeGap: TimeInterval = 8

    enum AppSheet: Identifiable {
        case pay
        case send
        case request
        case notifications
        case settings
        case advisor
        case boxes
        case credit
        case welcome
        case editBalance
        case fees
        case services

        var id: String {
            switch self {
            case .pay: return "pay"
            case .send: return "send"
            case .request: return "request"
            case .notifications: return "notifications"
            case .settings: return "settings"
            case .advisor: return "advisor"
            case .boxes: return "boxes"
            case .credit: return "credit"
            case .welcome: return "welcome"
            case .editBalance: return "editBalance"
            case .fees: return "fees"
            case .services: return "services"
            }
        }
    }

    init() {
        let seed = SeedData.fresh()
        holderName = seed.holderName
        accountLast4 = seed.accountLast4
        newAccountLast4 = seed.newAccountLast4
        balance = seed.balance
        transactions = seed.transactions
        contacts = seed.contacts
        inbox = seed.inbox
        cardFrozen = seed.cardFrozen
        contactless = seed.contactless
        onlinePayments = seed.onlinePayments
        spendingLimit = seed.spendingLimit
        chargeNotifications = seed.chargeNotifications
        notificationFees = seed.notificationFees
        hasCompletedOnboarding = seed.hasCompletedOnboarding
        advisorBooking = seed.advisorBooking
        creditRequest = seed.creditRequest
        rentedBox = seed.rentedBox
        unreadCount = seed.unreadCount
        load()
        applyLaunchArguments()
    }

    var todayTransactions: [LedgerEntry] {
        Array(transactions.prefix(6))
    }

    var feeTransactions: [LedgerEntry] {
        transactions.filter { $0.kind == .fee || $0.amount < 0 }
    }

    func persist() {
        let state = PersistedState(
            holderName: holderName,
            accountLast4: accountLast4,
            newAccountLast4: newAccountLast4,
            balance: balance,
            transactions: transactions,
            contacts: contacts,
            inbox: inbox,
            cardFrozen: cardFrozen,
            contactless: contactless,
            onlinePayments: onlinePayments,
            spendingLimit: spendingLimit,
            chargeNotifications: chargeNotifications,
            notificationFees: notificationFees,
            hasCompletedOnboarding: hasCompletedOnboarding,
            advisorBooking: advisorBooking,
            creditRequest: creditRequest,
            rentedBox: rentedBox,
            unreadCount: unreadCount
        )
        if let data = try? JSONEncoder().encode(state) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
        FeeNotifier.shared.setBadge(unreadCount)
    }

    func load() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let state = try? JSONDecoder().decode(PersistedState.self, from: data) else { return }
        holderName = state.holderName
        accountLast4 = state.accountLast4
        newAccountLast4 = state.newAccountLast4
        balance = state.balance
        transactions = state.transactions
        contacts = state.contacts
        inbox = state.inbox
        cardFrozen = state.cardFrozen
        contactless = state.contactless
        onlinePayments = state.onlinePayments
        spendingLimit = state.spendingLimit
        chargeNotifications = state.chargeNotifications
        notificationFees = state.notificationFees
        hasCompletedOnboarding = state.hasCompletedOnboarding
        advisorBooking = state.advisorBooking
        creditRequest = state.creditRequest
        rentedBox = state.rentedBox
        unreadCount = state.unreadCount
        freezeBannerVisible = state.cardFrozen
    }

    func resetAll() {
        UserDefaults.standard.removeObject(forKey: storageKey)
        let seed = SeedData.fresh()
        holderName = seed.holderName
        accountLast4 = seed.accountLast4
        newAccountLast4 = seed.newAccountLast4
        balance = seed.balance
        transactions = seed.transactions
        contacts = seed.contacts
        inbox = seed.inbox
        cardFrozen = false
        contactless = true
        onlinePayments = true
        spendingLimit = 500
        chargeNotifications = true
        notificationFees = true
        hasCompletedOnboarding = false
        advisorBooking = nil
        creditRequest = nil
        rentedBox = nil
        unreadCount = 0
        freezeBannerVisible = false
        persist()
    }

    func completeOnboarding(name: String) {
        holderName = name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "New Customer" : name
        applyCharge(
            title: "Processing fee",
            subtitle: "Account opened · Free Money Checking ··\(newAccountLast4)",
            amount: -4.99,
            kind: .fee,
            glyph: "doc",
            notify: true,
            skipNotificationFee: true
        )
        transactions.insert(
            LedgerEntry(
                title: "Welcome gift",
                subtitle: "Fleeca · Account opened",
                amount: 0,
                date: Date(),
                kind: .deposit,
                glyph: "gift"
            ),
            at: 0
        )
        transactions.insert(
            LedgerEntry(
                title: "Notification fee",
                subtitle: "First one is on us",
                amount: 0,
                date: Date(),
                kind: .fee,
                glyph: "bell"
            ),
            at: 0
        )
        persist()
    }

    func finishOnboarding() {
        hasCompletedOnboarding = true
        persist()
    }

    func setBalance(_ value: Double) {
        balance = value
        persist()
    }

    func freezeCard() {
        guard !cardFrozen else { return }
        cardFrozen = true
        freezeBannerVisible = true
        applyCharge(
            title: "Card freeze fee",
            subtitle: "Fleeca · Debit ··\(accountLast4)",
            amount: -1.50,
            kind: .fee,
            glyph: "snowflake",
            notify: true
        )
    }

    func attemptUnfreeze() {
        // Unfreezing stays a branch-hours phone call, as on the parody site.
    }

    func replaceCard() {
        applyCharge(
            title: "Card replacement",
            subtitle: "Fleeca · Debit ··\(accountLast4)",
            amount: -25.00,
            kind: .fee,
            glyph: "creditcard",
            notify: true
        )
    }

    func payMerchant(name: String, amount: Double) {
        applyCharge(
            title: name,
            subtitle: "Pay · Ocean Drive",
            amount: -abs(amount),
            kind: .purchase,
            glyph: String(name.prefix(1)).uppercased(),
            notify: true
        )
        applyCharge(
            title: "Payment fee",
            subtitle: "Fleeca · Pay",
            amount: -0.35,
            kind: .fee,
            glyph: "percent",
            notify: true
        )
    }

    func sendMoney(to contact: Contact, amount: Double) {
        applyCharge(
            title: contact.name,
            subtitle: "Send · Fleeca",
            amount: -abs(amount),
            kind: .transfer,
            glyph: contact.initials,
            notify: true
        )
        applyCharge(
            title: "Transfer fee",
            subtitle: "Fleeca · Send",
            amount: -0.45,
            kind: .fee,
            glyph: "arrow.up",
            notify: true
        )
    }

    func requestMoney(from contact: Contact, amount: Double) {
        applyCharge(
            title: "Request fee",
            subtitle: "Asked \(contact.name)",
            amount: -0.20,
            kind: .fee,
            glyph: "arrow.down.left",
            notify: true
        )
        inbox.insert(
            InboxItem(
                title: "Request sent",
                body: "You asked \(contact.name) for \(FleecaFormat.usd(amount)). Request fee $0.20.",
                amount: amount
            ),
            at: 0
        )
        unreadCount += 1
        persist()
    }

    func bookAdvisor(branch: String, slot: String) {
        advisorBooking = AdvisorBooking(branch: branch, slot: slot, bookedAt: Date())
        persist()
    }

    func requestCredit() {
        creditRequest = CreditRequest(requestedAt: Date())
        applyCharge(
            title: "Credit request fee",
            subtitle: "APR available on request",
            amount: -1.00,
            kind: .fee,
            glyph: "creditcard",
            notify: true
        )
    }

    func rentBox167() {
        rentedBox = "167"
        applyCharge(
            title: "Safe deposit box 167",
            subtitle: "Annual rent · available again",
            amount: -167.00,
            kind: .fee,
            glyph: "lock",
            notify: true
        )
    }

    func markInboxRead() {
        inbox = inbox.map { item in
            var copy = item
            copy.read = true
            return copy
        }
        unreadCount = 0
        persist()
    }

    func addContact(name: String, handle: String) {
        contacts.append(Contact(name: name, handle: handle))
        persist()
    }

    func updateContact(_ contact: Contact) {
        if let index = contacts.firstIndex(where: { $0.id == contact.id }) {
            contacts[index] = contact
            persist()
        }
    }

    func deleteContact(_ contact: Contact) {
        contacts.removeAll { $0.id == contact.id }
        persist()
    }

    private func applyCharge(
        title: String,
        subtitle: String,
        amount: Double,
        kind: TransactionKind,
        glyph: String,
        notify: Bool,
        skipNotificationFee: Bool = false
    ) {
        let entry = LedgerEntry(
            title: title,
            subtitle: subtitle,
            amount: amount,
            date: Date(),
            kind: kind,
            glyph: glyph
        )
        transactions.insert(entry, at: 0)
        balance += amount
        persist()

        guard notify, chargeNotifications else { return }
        unreadCount += 1
        inbox.insert(
            InboxItem(
                title: title,
                body: "\(FleecaFormat.usd(amount, signed: true)) · \(subtitle)",
                amount: amount
            ),
            at: 0
        )
        persist()
        FeeNotifier.shared.post(
            title: "Fleeca",
            body: "\(title) \(FleecaFormat.usd(amount, signed: true))",
            badge: unreadCount
        )
        if notificationFees && !skipNotificationFee && amount != 0 {
            enqueueNotificationFee()
        }
    }

    private func enqueueNotificationFee() {
        pendingNotificationFees += 1
        notificationFeeWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            Task { @MainActor in
                self?.flushNotificationFees()
            }
        }
        notificationFeeWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.4, execute: work)
    }

    private func flushNotificationFees() {
        let count = pendingNotificationFees
        pendingNotificationFees = 0
        guard count > 0, notificationFees else { return }

        if let last = lastNotificationFeeAt, Date().timeIntervalSince(last) < notificationFeeGap {
            pendingNotificationFees += count
            let work = DispatchWorkItem { [weak self] in
                Task { @MainActor in
                    self?.flushNotificationFees()
                }
            }
            notificationFeeWork = work
            DispatchQueue.main.asyncAfter(deadline: .now() + notificationFeeGap, execute: work)
            return
        }

        lastNotificationFeeAt = Date()
        let total = Double(count) * 0.08
        let title = count == 1 ? "Notification fee" : "Notification fees"
        let subtitle = count == 1 ? "Fleeca · $0.08" : "Fleeca · \(count) notices"
        transactions.insert(
            LedgerEntry(title: title, subtitle: subtitle, amount: -total, date: Date(), kind: .fee, glyph: "bell"),
            at: 0
        )
        balance -= total
        unreadCount += 1
        inbox.insert(
            InboxItem(
                title: title,
                body: "The notification itself is \(FleecaFormat.usd(total)). You will also be notified about this.",
                amount: -total
            ),
            at: 0
        )
        persist()
        if chargeNotifications {
            FeeNotifier.shared.post(
                title: "Fleeca",
                body: "\(title) \(FleecaFormat.usd(-total, signed: true))",
                badge: unreadCount
            )
        }
    }

    private func applyLaunchArguments() {
        let args = ProcessInfo.processInfo.arguments
        guard let index = args.firstIndex(of: "-FleecaScreen"), args.indices.contains(index + 1) else { return }
        hasCompletedOnboarding = true
        let screen = args[index + 1]
        switch screen {
        case "home":
            selectedTab = .home
        case "card", "cards":
            selectedTab = .cards
        case "cardFrozen":
            selectedTab = .cards
            cardFrozen = true
            freezeBannerVisible = true
        case "cardBack":
            selectedTab = .cards
        case "branches":
            selectedTab = .branches
        case "fees":
            selectedTab = .fees
        case "notifications":
            selectedTab = .home
            presentedSheet = .notifications
            unreadCount = 3
            inbox = [
                InboxItem(title: "ATM fee", body: "-$2.50 · Ocean Drive", amount: -2.50),
                InboxItem(title: "Notification fee", body: "The notification itself is $0.08.", amount: -0.08),
                InboxItem(title: "Sprunk", body: "-$1.25 · Vice Beach", amount: -1.25),
                InboxItem(title: "Monthly maintenance", body: "-$12.00 · Fleeca", amount: -12.00, read: true)
            ]
        case "pay":
            selectedTab = .home
            presentedSheet = .pay
        case "welcome":
            hasCompletedOnboarding = false
        default:
            break
        }
    }
}
