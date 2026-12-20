import Combine
import Foundation
import SwiftUI
import UIKit
import UserNotifications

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
    @Published var spendingLimitEnabled: Bool
    @Published var chargeNotifications: Bool
    @Published var notificationFees: Bool
    @Published var incomingActivity: Bool
    @Published var incomingPace: IncomingPace
    @Published var hasCompletedOnboarding: Bool
    @Published var advisorBooking: AdvisorBooking?
    @Published var creditRequest: CreditRequest?
    @Published var rentedBox: String?
    @Published var unreadCount: Int
    @Published var selectedTab: AppTab = .home
    @Published var presentedSheet: AppSheet?
    @Published var freezeBannerVisible = false
    @Published var inAppBanner: InAppBanner?
    @Published var notificationStatus: UNAuthorizationStatus = .notDetermined
    @Published var showSplash = true
    @Published var unfreezeConfirmVisible = false
    @Published var lastUnfreezeMessage: String?

    private let storageKey = "fleeca.bank.state.v1"
    private var pendingNotificationFees = 0
    private var lastNotificationFeeAt: Date?
    private var notificationFeeWork: DispatchWorkItem?
    private let notificationFeeGap: TimeInterval = 8
    private var appliedIncomingIDs: [String] = []
    private var incomingIndex = 0
    private var bannerClearWork: DispatchWorkItem?

    enum AppSheet: Identifiable {
        case pay, send, request, notifications, settings, advisor, boxes, credit, welcome, editBalance, fees, services, spendingLimit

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
            case .spendingLimit: return "spendingLimit"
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
        spendingLimitEnabled = seed.spendingLimitEnabled
        chargeNotifications = seed.chargeNotifications
        notificationFees = seed.notificationFees
        incomingActivity = seed.incomingActivity
        incomingPace = seed.incomingPace
        hasCompletedOnboarding = seed.hasCompletedOnboarding
        advisorBooking = seed.advisorBooking
        creditRequest = seed.creditRequest
        rentedBox = seed.rentedBox
        unreadCount = seed.unreadCount
        appliedIncomingIDs = seed.appliedIncomingIDs
        load()
        applyLaunchArguments()
        bindNotifications()
        refreshNotificationStatus()
    }

    var todayTransactions: [LedgerEntry] {
        Array(transactions.prefix(6))
    }

    var spendingLimitLabel: String {
        spendingLimitEnabled ? "\(FleecaFormat.usd(spendingLimit)) a day" : "Unlimited"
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
            unreadCount: unreadCount,
            spendingLimitEnabled: spendingLimitEnabled,
            incomingActivity: incomingActivity,
            incomingPace: incomingPace,
            appliedIncomingIDs: appliedIncomingIDs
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
        spendingLimitEnabled = state.spendingLimitEnabled
        chargeNotifications = state.chargeNotifications
        notificationFees = state.notificationFees
        incomingActivity = state.incomingActivity
        incomingPace = state.incomingPace
        hasCompletedOnboarding = state.hasCompletedOnboarding
        advisorBooking = state.advisorBooking
        creditRequest = state.creditRequest
        rentedBox = state.rentedBox
        unreadCount = state.unreadCount
        appliedIncomingIDs = state.appliedIncomingIDs
        freezeBannerVisible = state.cardFrozen
    }

    func resetAll() {
        UserDefaults.standard.removeObject(forKey: storageKey)
        FeeNotifier.shared.cancelIncoming()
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
        spendingLimitEnabled = false
        chargeNotifications = true
        notificationFees = true
        incomingActivity = true
        incomingPace = .normal
        hasCompletedOnboarding = false
        advisorBooking = nil
        creditRequest = nil
        rentedBox = nil
        unreadCount = 0
        freezeBannerVisible = false
        appliedIncomingIDs = []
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
            LedgerEntry(title: "Welcome gift", subtitle: "Fleeca · Account opened", amount: 0, date: Date(), kind: .deposit, glyph: "gift"),
            at: 0
        )
        transactions.insert(
            LedgerEntry(title: "Notification fee", subtitle: "First one is on us", amount: 0, date: Date(), kind: .fee, glyph: "bell"),
            at: 0
        )
        persist()
        requestNotificationPermission()
    }

    func finishOnboarding() {
        hasCompletedOnboarding = true
        persist()
        scheduleIncomingActivity()
    }

    func setBalance(_ value: Double) {
        balance = value
        persist()
    }

    func freezeCard() {
        guard !cardFrozen else { return }
        cardFrozen = true
        freezeBannerVisible = true
        FleecaHaptics.freeze()
        applyCharge(
            title: "Card freeze fee",
            subtitle: "Fleeca · Debit ··\(accountLast4)",
            amount: -1.50,
            kind: .fee,
            glyph: "snowflake",
            notify: true
        )
    }

    func requestUnfreeze() {
        guard cardFrozen else { return }
        unfreezeConfirmVisible = true
        FleecaHaptics.tap()
    }

    func confirmUnfreeze() {
        unfreezeConfirmVisible = false
        guard cardFrozen else { return }
        cardFrozen = false
        freezeBannerVisible = false
        lastUnfreezeMessage = "Card unfrozen. A thaw always costs a little more than the freeze."
        FleecaHaptics.success()
        applyCharge(
            title: "Card unfreeze fee",
            subtitle: "Fleeca · Debit ··\(accountLast4)",
            amount: -2.50,
            kind: .fee,
            glyph: "sun.max",
            notify: true
        )
        showBanner(title: "Card unfrozen", body: "Unfreeze fee $2.50. Your card is ready.")
    }

    func cancelUnfreeze() {
        unfreezeConfirmVisible = false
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
        FleecaHaptics.success()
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
        FleecaHaptics.success()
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
        postNotice(title: "Request sent", body: "You asked \(contact.name) for \(FleecaFormat.usd(amount)).")
        FleecaHaptics.success()
    }

    func bookAdvisor(branch: String, slot: String) {
        advisorBooking = AdvisorBooking(branch: branch, slot: slot, bookedAt: Date())
        persist()
        postNotice(title: "Advisor booked", body: "\(branch) · \(slot). First fifteen minutes free.")
        FleecaHaptics.success()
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

    func requestNotificationPermission() {
        FeeNotifier.shared.requestPermission { [weak self] _ in
            self?.refreshNotificationStatus()
            self?.scheduleIncomingActivity()
        }
    }

    func refreshNotificationStatus() {
        FeeNotifier.shared.authorizationStatus { [weak self] status in
            self?.notificationStatus = status
        }
    }

    func scheduleIncomingActivity() {
        guard incomingActivity, chargeNotifications, hasCompletedOnboarding else {
            FeeNotifier.shared.cancelIncoming()
            return
        }
        let samples = incomingSamples()
        var events: [(id: String, title: String, body: String, delay: TimeInterval, badge: Int)] = []
        for offset in 0..<8 {
            let sample = samples[(incomingIndex + offset) % samples.count]
            let delay = incomingPace.interval * Double(offset + 1)
            events.append((
                id: "fleeca.incoming.\(offset)",
                title: "Fleeca",
                body: sample.body,
                delay: delay,
                badge: unreadCount + offset + 1
            ))
        }
        FeeNotifier.shared.scheduleIncoming(events: events)
    }

    func handleAppBecameActive() {
        refreshNotificationStatus()
        UNUserNotificationCenter.current().getDeliveredNotifications { [weak self] notes in
            Task { @MainActor in
                for note in notes where note.request.identifier.hasPrefix("fleeca.incoming.") {
                    self?.applyIncoming(from: note)
                }
            }
        }
        scheduleIncomingActivity()
    }

    func showBanner(title: String, body: String) {
        inAppBanner = InAppBanner(title: title, body: body)
        bannerClearWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            self?.inAppBanner = nil
        }
        bannerClearWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.2, execute: work)
    }

    private func bindNotifications() {
        FeeNotifier.shared.onForegroundNotification = { [weak self] notification in
            Task { @MainActor in
                self?.applyIncoming(from: notification)
                self?.showBanner(
                    title: notification.request.content.title,
                    body: notification.request.content.body
                )
            }
        }
        FeeNotifier.shared.onOpenedNotification = { [weak self] response in
            Task { @MainActor in
                self?.applyIncoming(from: response.notification)
                self?.presentedSheet = .notifications
            }
        }
    }

    private func applyCharge(
        title: String,
        subtitle: String,
        amount: Double,
        kind: TransactionKind,
        glyph: String,
        notify: Bool,
        skipNotificationFee: Bool = false,
        systemNotify: Bool = true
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
        if kind == .fee {
            FleecaHaptics.thud()
        }

        guard notify else { return }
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
        if chargeNotifications {
            if systemNotify {
                FeeNotifier.shared.post(
                    title: "Fleeca",
                    body: "\(title) \(FleecaFormat.usd(amount, signed: true))",
                    badge: unreadCount
                )
            }
            showBanner(title: title, body: FleecaFormat.usd(amount, signed: true))
        }
        if notificationFees && !skipNotificationFee && amount != 0 {
            enqueueNotificationFee()
        }
    }

    private func postNotice(title: String, body: String) {
        unreadCount += 1
        inbox.insert(InboxItem(title: title, body: body), at: 0)
        persist()
        if chargeNotifications {
            FeeNotifier.shared.post(title: "Fleeca", body: "\(title). \(body)", badge: unreadCount)
            showBanner(title: title, body: body)
        }
        if notificationFees {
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
        FleecaHaptics.thud()
        if chargeNotifications {
            FeeNotifier.shared.post(
                title: "Fleeca",
                body: "\(title) \(FleecaFormat.usd(-total, signed: true))",
                badge: unreadCount
            )
        }
    }

    private func applyIncoming(from notification: UNNotification) {
        let id = notification.request.identifier
        guard id.hasPrefix("fleeca.incoming.") else { return }
        let stamp = "\(id)-\(Int(notification.date.timeIntervalSince1970))"
        guard !appliedIncomingIDs.contains(stamp) else { return }
        appliedIncomingIDs.append(stamp)
        if appliedIncomingIDs.count > 40 {
            appliedIncomingIDs.removeFirst(appliedIncomingIDs.count - 40)
        }
        incomingIndex += 1
        let sample = incomingSamples()[incomingIndex % incomingSamples().count]
        applyCharge(
            title: sample.title,
            subtitle: sample.subtitle,
            amount: sample.amount,
            kind: sample.kind,
            glyph: sample.glyph,
            notify: true,
            skipNotificationFee: false,
            systemNotify: false
        )
        persist()
    }

    private func incomingSamples() -> [(title: String, subtitle: String, amount: Double, kind: TransactionKind, glyph: String, body: String)] {
        let sender = contacts.first?.name ?? "Franklin Clinton"
        return [
            ("Deposit", "\(sender) · Fleeca", 85.00, .deposit, "arrow.down", "\(sender) sent you $85.00"),
            ("Sprunk", "Vice Beach", -1.25, .purchase, "S", "Sprunk -$1.25 · Vice Beach"),
            ("ATM fee", "Ocean Drive", -2.50, .fee, "banknote", "ATM fee -$2.50 · Ocean Drive"),
            ("Payment received", "Lamar Davis · Fleeca", 40.00, .deposit, "arrow.down", "Lamar Davis paid you $40.00"),
            ("Bean Machine", "Downtown", -4.75, .purchase, "B", "Bean Machine -$4.75")
        ]
    }

    private func applyLaunchArguments() {
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-FleecaSkipSplash") {
            showSplash = false
        }
        if args.contains("-FleecaHoldSplash") {
            hasCompletedOnboarding = true
            showSplash = true
        }
        if args.contains("-FleecaNotifyDemo") {
            hasCompletedOnboarding = true
            showSplash = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in
                guard let self else { return }
                self.postNotice(title: "ATM fee", body: "-$2.50 · Ocean Drive")
            }
        }
        guard let index = args.firstIndex(of: "-FleecaScreen"), args.indices.contains(index + 1) else { return }
        hasCompletedOnboarding = true
        showSplash = false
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
