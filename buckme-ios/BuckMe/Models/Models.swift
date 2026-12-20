import Foundation

struct Contact: Identifiable, Codable, Hashable {
    var id: UUID
    var name: String
    var handle: String

    init(id: UUID = UUID(), name: String, handle: String? = nil) {
        self.id = id
        self.name = name
        self.handle = handle ?? name.lowercased().replacingOccurrences(of: " ", with: "")
    }
}

enum TransactionKind: String, Codable {
    case paymentOut
    case paymentIn
    case buckYourself
    case requestPaid
    case perk
    case seed
}

struct LedgerEntry: Identifiable, Codable, Hashable {
    var id: UUID
    var title: String
    var subtitle: String
    var amount: Double
    var date: Date
    var kind: TransactionKind
    var pending: Bool

    init(
        id: UUID = UUID(),
        title: String,
        subtitle: String,
        amount: Double,
        date: Date = Date(),
        kind: TransactionKind,
        pending: Bool = false
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.amount = amount
        self.date = date
        self.kind = kind
        self.pending = pending
    }
}

enum RequestDirection: String, Codable {
    case outgoing
    case incoming
}

enum RequestStatus: String, Codable {
    case pending
    case paid
    case declined
}

struct PaymentRequest: Identifiable, Codable, Hashable {
    var id: UUID
    var contactID: UUID
    var contactName: String
    var amount: Double
    var note: String
    var direction: RequestDirection
    var status: RequestStatus
    var date: Date

    init(
        id: UUID = UUID(),
        contactID: UUID,
        contactName: String,
        amount: Double,
        note: String,
        direction: RequestDirection,
        status: RequestStatus = .pending,
        date: Date = Date()
    ) {
        self.id = id
        self.contactID = contactID
        self.contactName = contactName
        self.amount = amount
        self.note = note
        self.direction = direction
        self.status = status
        self.date = date
    }
}

struct SavingsGoal: Identifiable, Codable, Hashable {
    var id: UUID
    var title: String
    var target: Double
    var perk: String

    init(id: UUID = UUID(), title: String, target: Double, perk: String) {
        self.id = id
        self.title = title
        self.target = target
        self.perk = perk
    }
}

struct PerkItem: Identifiable, Hashable {
    var id: String
    var title: String
    var detail: String
    var unlocked: Bool
    var symbol: String
}

struct ATMPin: Identifiable, Hashable {
    var id: String
    var name: String
    var neighborhood: String
    var latitude: Double
    var longitude: Double
}

struct BuckSnapshot: Codable {
    var holderName: String
    var checkingBalance: Double
    var pendingIncoming: Double
    var familySavings: Double
    var silverUnlocked: Bool
    var contacts: [Contact]
    var transactions: [LedgerEntry]
    var requests: [PaymentRequest]
    var goals: [SavingsGoal]
    var selectedATMID: String?
}

enum BuckSeed {
    static let lucia = Contact(name: "Lucia", handle: "lucia.vc")
    static let jason = Contact(name: "Jason", handle: "jason.leonida")
    static let cal = Contact(name: "Cal", handle: "cal.hooks")
    static let boobie = Contact(name: "Boobie Ike", handle: "boobie.ike")

    static func snapshot() -> BuckSnapshot {
        let contacts = [lucia, jason, cal, boobie]
        let now = Date()
        func ago(_ hours: Double) -> Date { now.addingTimeInterval(-hours * 3600) }

        let transactions: [LedgerEntry] = [
            LedgerEntry(title: "RydeMe", subtitle: "Night ride to Ocean Drive", amount: -18.40, date: ago(3), kind: .seed),
            LedgerEntry(title: "Scooter Bros", subtitle: "Boardwalk rental", amount: -12.00, date: ago(8), kind: .seed),
            LedgerEntry(title: "Ammu-Nation", subtitle: "Range fee + ear pro", amount: -64.99, date: ago(20), kind: .seed),
            LedgerEntry(title: "Lucia", subtitle: "Split the motel", amount: 300.00, date: ago(26), kind: .seed),
            LedgerEntry(title: "Cluckin' Bell", subtitle: "Two boxes, extra sauce", amount: -14.25, date: ago(30), kind: .seed),
            LedgerEntry(title: "Jason", subtitle: "Fence cut", amount: 1250.00, date: ago(44), kind: .seed),
            LedgerEntry(title: "Pay 'n' Spray", subtitle: "Midnight respray", amount: -85.00, date: ago(52), kind: .seed),
            LedgerEntry(title: "Vice Bean", subtitle: "Iced cortado", amount: -6.50, date: ago(56), kind: .seed),
            LedgerEntry(title: "Cal", subtitle: "Boat fuel", amount: -40.00, date: ago(70), kind: .seed),
            LedgerEntry(title: "Boobie Ike", subtitle: "Studio session", amount: 220.00, date: ago(80), kind: .seed),
            LedgerEntry(title: "LTD Gasoline", subtitle: "Full tank, no questions", amount: -48.10, date: ago(96), kind: .seed),
            LedgerEntry(title: "Family Savings", subtitle: "Buck Yourself", amount: -500.00, date: ago(110), kind: .buckYourself)
        ]

        let requests: [PaymentRequest] = [
            PaymentRequest(
                contactID: lucia.id,
                contactName: lucia.name,
                amount: 75,
                note: "You still owe me for the neon jacket",
                direction: .incoming,
                date: ago(5)
            ),
            PaymentRequest(
                contactID: jason.id,
                contactName: jason.name,
                amount: 40,
                note: "RydeMe split from last night",
                direction: .outgoing,
                date: ago(12)
            )
        ]

        let goals: [SavingsGoal] = [
            SavingsGoal(title: "Buckin' Broke", target: 5_000, perk: "First family cushion"),
            SavingsGoal(title: "BuckeDry", target: 10_000, perk: "20% off RydeMe + Silver Checking"),
            SavingsGoal(title: "BuckMe Gold", target: 100_000, perk: "20% off garages"),
            SavingsGoal(title: "BuckMe Premium", target: 500_000, perk: "10% off liveries"),
            SavingsGoal(title: "Rich as Buck", target: 1_000_000, perk: "The family made it")
        ]

        return BuckSnapshot(
            holderName: "Dylan",
            checkingBalance: 8_420.50,
            pendingIncoming: 0,
            familySavings: 2_400,
            silverUnlocked: false,
            contacts: contacts,
            transactions: transactions,
            requests: requests,
            goals: goals,
            selectedATMID: nil
        )
    }

    static let atms: [ATMPin] = [
        ATMPin(id: "ocean", name: "BuckMe ATM", neighborhood: "Ocean Drive, Miami Beach", latitude: 25.7825, longitude: -80.1301),
        ATMPin(id: "brickell", name: "BuckMe ATM", neighborhood: "Brickell Ave", latitude: 25.7617, longitude: -80.1918),
        ATMPin(id: "wynwood", name: "BuckMe ATM", neighborhood: "Wynwood Walls", latitude: 25.8010, longitude: -80.1990),
        ATMPin(id: "lincoln", name: "BuckMe ATM", neighborhood: "Lincoln Road", latitude: 25.7906, longitude: -80.1340),
        ATMPin(id: "little-havana", name: "BuckMe ATM", neighborhood: "Calle Ocho", latitude: 25.7658, longitude: -80.2197),
        ATMPin(id: "downtown", name: "BuckMe ATM", neighborhood: "Downtown Miami", latitude: 25.7743, longitude: -80.1937)
    ]
}
