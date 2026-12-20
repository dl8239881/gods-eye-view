import Foundation
import SwiftUI

@MainActor
final class BuckStore: ObservableObject {
    @Published private(set) var snapshot: BuckSnapshot
    @Published var activeBanner: BuckAlert?

    private let defaultsKey = "buckme.snapshot.v1"
    private let defaults: UserDefaults
    private var bannerTask: Task<Void, Never>?

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if
            let data = defaults.data(forKey: defaultsKey),
            let decoded = try? JSONDecoder().decode(BuckSnapshot.self, from: data)
        {
            snapshot = decoded
        } else {
            snapshot = BuckSeed.snapshot()
            persist()
        }
        migrateSeedContactsIfNeeded()
        refreshLimitFromSavings()
    }

    var holderName: String { snapshot.holderName }
    var checkingBalance: Double { snapshot.checkingBalance }
    var pendingIncoming: Double { snapshot.pendingIncoming }
    var familySavings: Double { snapshot.familySavings }
    var contacts: [Contact] { snapshot.contacts }
    var transactions: [LedgerEntry] { snapshot.transactions.sorted { $0.date > $1.date } }
    var requests: [PaymentRequest] { snapshot.requests.sorted { $0.date > $1.date } }
    var goals: [SavingsGoal] { snapshot.goals.sorted { $0.target < $1.target } }
    var selectedATMID: String? { snapshot.selectedATMID }

    var isPremium: Bool { snapshot.premiumUnlocked || familySavings >= 500_000 }

    var checkingLimit: Double {
        if isPremium { return 2_000_000 }
        if snapshot.silverUnlocked || familySavings >= 10_000 { return 100_000 }
        return 15_000
    }

    var accountTierName: String {
        if isPremium { return "Premium" }
        if checkingLimit >= 100_000 { return "Silver" }
        return "Checking"
    }

    var atMaxBalance: Bool { checkingBalance >= checkingLimit - 0.009 }

    var pendingEntries: [LedgerEntry] {
        transactions.filter(\.pending)
    }

    var limitProgress: Double {
        guard checkingLimit > 0 else { return 0 }
        return min(max(checkingBalance / checkingLimit, 0), 1)
    }

    var nextGoal: SavingsGoal? {
        goals.first { familySavings < $0.target }
    }

    var amountToNextGoal: Double {
        guard let nextGoal else { return 0 }
        return max(nextGoal.target - familySavings, 0)
    }

    var pendingRequests: [PaymentRequest] {
        requests.filter { $0.status == .pending }
    }

    var alerts: [BuckAlert] { snapshot.alerts.sorted { $0.date > $1.date } }
    var unreadAlertCount: Int { snapshot.alerts.filter { !$0.read }.count }
    var alertsEnabled: Bool { snapshot.alertsEnabled }
    var simulatedAlertsEnabled: Bool { snapshot.simulatedAlertsEnabled }
    var alertFrequency: AlertFrequency { snapshot.alertFrequency }
    var askedNotificationPermission: Bool { snapshot.askedNotificationPermission }

    var peopleContacts: [Contact] { contacts.filter { $0.kind == .person } }
    var businessContacts: [Contact] { contacts.filter { $0.kind == .business } }

    func persist() {
        if let data = try? JSONEncoder().encode(snapshot) {
            defaults.set(data, forKey: defaultsKey)
        }
    }

    func reset() {
        snapshot = BuckSeed.snapshot()
        persist()
    }

    func setHolderName(_ name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        snapshot.holderName = trimmed
        persist()
    }

    func setCheckingBalance(_ amount: Double) {
        snapshot.checkingBalance = max(amount, 0)
        settlePendingIfPossible()
        persist()
    }

    func addContact(name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        snapshot.contacts.append(Contact(name: trimmed))
        persist()
    }

    func renameContact(_ contact: Contact, to name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        guard let index = snapshot.contacts.firstIndex(where: { $0.id == contact.id }) else { return }
        snapshot.contacts[index].name = trimmed
        for i in snapshot.requests.indices where snapshot.requests[i].contactID == contact.id {
            snapshot.requests[i].contactName = trimmed
        }
        persist()
    }

    func deleteContact(_ contact: Contact) {
        snapshot.contacts.removeAll { $0.id == contact.id }
        persist()
    }

    func contact(id: UUID) -> Contact? {
        snapshot.contacts.first { $0.id == id }
    }

    @discardableResult
    func pay(contact: Contact, amount: Double, note: String) -> Bool {
        guard amount > 0, amount <= snapshot.checkingBalance else { return false }
        snapshot.checkingBalance -= amount
        snapshot.transactions.insert(
            LedgerEntry(
                title: contact.name,
                subtitle: note.isEmpty ? "Pay Someone" : note,
                amount: -amount,
                kind: .paymentOut
            ),
            at: 0
        )
        settlePendingIfPossible()
        persist()
        postAlert(
            body: "Payment sent to \(contact.name)",
            kind: .paymentOut
        )
        return true
    }

    @discardableResult
    func buckYourself(amount: Double) -> Bool {
        guard amount > 0, amount <= snapshot.checkingBalance else { return false }
        snapshot.checkingBalance -= amount
        snapshot.familySavings += amount
        snapshot.transactions.insert(
            LedgerEntry(
                title: "Family Savings",
                subtitle: "Buck Yourself",
                amount: -amount,
                kind: .buckYourself
            ),
            at: 0
        )
        let reached = newlyReachedGoals(previousSavings: snapshot.familySavings - amount)
        refreshLimitFromSavings()
        settlePendingIfPossible()
        persist()
        postAlert(body: "Buck Yourself · \(MoneyFormat.string(amount)) moved to Family Savings", kind: .paymentOut)
        for goal in reached {
            postAlert(body: "Savings goal reached: \(goal.title)", kind: .savingsGoal)
        }
        return true
    }

    func createOutgoingRequest(contact: Contact, amount: Double, note: String) {
        guard amount > 0 else { return }
        snapshot.requests.insert(
            PaymentRequest(
                contactID: contact.id,
                contactName: contact.name,
                amount: amount,
                note: note,
                direction: .outgoing
            ),
            at: 0
        )
        persist()
        postAlert(body: "Request sent to \(contact.name) · \(MoneyFormat.string(amount))", kind: .requestOut)
    }

    func markOutgoingPaid(_ request: PaymentRequest) {
        guard request.direction == .outgoing, request.status == .pending else { return }
        updateRequest(request.id, status: .paid)
        creditChecking(
            amount: request.amount,
            title: request.contactName,
            subtitle: request.note.isEmpty ? "Request paid" : request.note,
            kind: .requestPaid
        )
        postAlert(body: "\(request.contactName) sent you \(MoneyFormat.string(request.amount))", kind: .paymentIn)
    }

    func decline(_ request: PaymentRequest) {
        guard request.status == .pending else { return }
        updateRequest(request.id, status: .declined)
        persist()
    }

    @discardableResult
    func payIncoming(_ request: PaymentRequest) -> Bool {
        guard request.direction == .incoming, request.status == .pending else { return false }
        guard request.amount <= snapshot.checkingBalance else { return false }
        snapshot.checkingBalance -= request.amount
        updateRequest(request.id, status: .paid)
        snapshot.transactions.insert(
            LedgerEntry(
                title: request.contactName,
                subtitle: request.note.isEmpty ? "Paid request" : request.note,
                amount: -request.amount,
                kind: .paymentOut
            ),
            at: 0
        )
        settlePendingIfPossible()
        persist()
        postAlert(body: "Payment sent to \(request.contactName)", kind: .paymentOut)
        return true
    }

    func setSelectedATM(_ id: String?) {
        snapshot.selectedATMID = id
        persist()
    }

    func unlockSilverForShow() {
        snapshot.silverUnlocked = true
        persist()
    }

    func setAlertsEnabled(_ enabled: Bool) {
        snapshot.alertsEnabled = enabled
        persist()
        BuckNotifier.shared.sync(with: self)
    }

    func setSimulatedAlertsEnabled(_ enabled: Bool) {
        snapshot.simulatedAlertsEnabled = enabled
        persist()
        BuckNotifier.shared.sync(with: self)
    }

    func setAlertFrequency(_ frequency: AlertFrequency) {
        snapshot.alertFrequency = frequency
        persist()
        BuckNotifier.shared.sync(with: self)
    }

    func markPermissionAsked() {
        snapshot.askedNotificationPermission = true
        persist()
    }

    func markAlertsRead() {
        for i in snapshot.alerts.indices {
            snapshot.alerts[i].read = true
        }
        persist()
    }

    func dismissBanner() {
        activeBanner = nil
    }

    func showPreviewBanner() {
        let alert = BuckAlert(title: "BuckMe", body: "Lucia sent you $250", kind: .paymentIn)
        snapshot.alerts.insert(alert, at: 0)
        persist()
        presentBanner(alert)
    }

    func applyDueSimulatedAlerts() {
        let now = Date()
        var changed = false
        for index in snapshot.scheduledAlerts.indices {
            guard !snapshot.scheduledAlerts[index].applied, snapshot.scheduledAlerts[index].fireDate <= now else { continue }
            let item = snapshot.scheduledAlerts[index]
            snapshot.scheduledAlerts[index].applied = true
            changed = true
            if item.incomingPayment {
                creditChecking(
                    amount: item.amount,
                    title: item.contactName,
                    subtitle: item.note,
                    kind: .paymentIn
                )
                postAlert(body: "\(item.contactName) sent you \(MoneyFormat.string(item.amount))", kind: .paymentIn, fireLocal: false)
            } else if let contact = snapshot.contacts.first(where: { $0.name == item.contactName }) {
                snapshot.requests.insert(
                    PaymentRequest(
                        contactID: contact.id,
                        contactName: contact.name,
                        amount: item.amount,
                        note: item.note,
                        direction: .incoming
                    ),
                    at: 0
                )
                postAlert(body: "\(item.contactName) requested \(MoneyFormat.string(item.amount))", kind: .requestIn, fireLocal: false)
            }
        }
        snapshot.scheduledAlerts.removeAll { $0.applied && $0.fireDate < now.addingTimeInterval(-86_400) }
        if changed { persist() }
    }

    func replaceScheduledAlerts(_ items: [ScheduledAlert]) {
        snapshot.scheduledAlerts = items
        persist()
    }

    func postAlert(body: String, kind: AlertKind, fireLocal: Bool = true) {
        guard snapshot.alertsEnabled else { return }
        let alert = BuckAlert(title: "BuckMe", body: body, kind: kind)
        snapshot.alerts.insert(alert, at: 0)
        if snapshot.alerts.count > 80 {
            snapshot.alerts = Array(snapshot.alerts.prefix(80))
        }
        persist()
        presentBanner(alert)
        if fireLocal {
            BuckNotifier.shared.deliver(alert)
        }
        BuckNotifier.shared.updateBadge(unreadAlertCount)
    }

    func perks() -> [PerkItem] {
        [
            PerkItem(
                id: "rydeme",
                title: "20% off RydeMe",
                detail: "Unlocked with BuckeDry — $10,000 in Family Savings.",
                unlocked: familySavings >= 10_000,
                symbol: "car.fill"
            ),
            PerkItem(
                id: "silver",
                title: "Silver Checking",
                detail: "Raises the checking limit from $15,000 to $100,000.",
                unlocked: checkingLimit >= 100_000,
                symbol: "creditcard.fill"
            ),
            PerkItem(
                id: "garage",
                title: "20% off garages",
                detail: "Gold tier perk once Family Savings hits $100,000.",
                unlocked: familySavings >= 100_000,
                symbol: "building.2.fill"
            ),
            PerkItem(
                id: "livery",
                title: "10% off liveries",
                detail: "Premium perk at $500,000 saved.",
                unlocked: familySavings >= 500_000,
                symbol: "paintbrush.fill"
            )
        ]
    }

    private func creditChecking(amount: Double, title: String, subtitle: String, kind: TransactionKind) {
        let room = max(checkingLimit - snapshot.checkingBalance, 0)
        let applied = min(amount, room)
        let overflow = max(amount - applied, 0)
        snapshot.checkingBalance += applied
        if overflow > 0 {
            snapshot.pendingIncoming += overflow
        }
        snapshot.transactions.insert(
            LedgerEntry(
                title: title,
                subtitle: overflow > 0 ? "\(subtitle) · pending over limit" : subtitle,
                amount: amount,
                kind: kind,
                pending: overflow > 0 && applied == 0
            ),
            at: 0
        )
        persist()
        if overflow > 0 {
            postAlert(body: "Payment pending — checking limit reached", kind: .pendingLimit)
        }
    }

    private func settlePendingIfPossible() {
        guard snapshot.pendingIncoming > 0 else { return }
        let room = max(checkingLimit - snapshot.checkingBalance, 0)
        let moved = min(room, snapshot.pendingIncoming)
        guard moved > 0 else { return }
        snapshot.checkingBalance += moved
        snapshot.pendingIncoming -= moved
        snapshot.transactions.insert(
            LedgerEntry(
                title: "Pending cleared",
                subtitle: "Moved into Checking",
                amount: moved,
                kind: .paymentIn
            ),
            at: 0
        )
    }

    private func refreshLimitFromSavings() {
        if snapshot.familySavings >= 10_000 {
            snapshot.silverUnlocked = true
        }
        if snapshot.familySavings >= 500_000 {
            snapshot.premiumUnlocked = true
        }
    }

    func applyScreenshotDemo(_ name: String) {
        switch name {
        case "premium":
            snapshot.checkingBalance = 2_000_000
            snapshot.familySavings = 2_000_000
            snapshot.pendingIncoming = 0
            snapshot.premiumUnlocked = true
            snapshot.silverUnlocked = true
        case "buck":
            snapshot.checkingBalance = 4_800
            snapshot.familySavings = 200
            snapshot.pendingIncoming = 0
        case "pending":
            snapshot.pendingIncoming = 53_360
        default:
            break
        }
        persist()
    }

    private func updateRequest(_ id: UUID, status: RequestStatus) {
        guard let index = snapshot.requests.firstIndex(where: { $0.id == id }) else { return }
        snapshot.requests[index].status = status
    }

    private func migrateSeedContactsIfNeeded() {
        let existing = Set(snapshot.contacts.map { $0.name.lowercased() })
        let missing = BuckSeed.allContacts.filter { !existing.contains($0.name.lowercased()) }
        guard !missing.isEmpty else { return }
        snapshot.contacts.append(contentsOf: missing)
        persist()
    }

    private func newlyReachedGoals(previousSavings: Double) -> [SavingsGoal] {
        goals.filter { previousSavings < $0.target && snapshot.familySavings >= $0.target }
    }

    private func presentBanner(_ alert: BuckAlert) {
        activeBanner = alert
        bannerTask?.cancel()
        bannerTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 3_400_000_000)
            guard !Task.isCancelled else { return }
            await MainActor.run {
                if self?.activeBanner?.id == alert.id {
                    self?.activeBanner = nil
                }
            }
        }
    }
}
