import Foundation

enum ContactKind: String, Codable {
    case person
    case business
}

struct Contact: Identifiable, Codable, Hashable {
    var id: UUID
    var name: String
    var handle: String
    var kind: ContactKind
    var symbol: String?
    var palette: Int

    init(
        id: UUID = UUID(),
        name: String,
        handle: String? = nil,
        kind: ContactKind = .person,
        symbol: String? = nil,
        palette: Int = 0
    ) {
        self.id = id
        self.name = name
        self.handle = handle ?? name.lowercased().replacingOccurrences(of: " ", with: "").replacingOccurrences(of: "'", with: "")
        self.kind = kind
        self.symbol = symbol
        self.palette = palette
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        handle = try c.decode(String.self, forKey: .handle)
        kind = try c.decodeIfPresent(ContactKind.self, forKey: .kind) ?? .person
        symbol = try c.decodeIfPresent(String.self, forKey: .symbol)
        palette = try c.decodeIfPresent(Int.self, forKey: .palette) ?? abs(name.hashValue % 8)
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

enum AlertKind: String, Codable {
    case paymentIn
    case paymentOut
    case requestIn
    case requestOut
    case savingsGoal
    case pendingLimit
    case simulated
}

struct BuckAlert: Identifiable, Codable, Hashable {
    var id: UUID
    var title: String
    var body: String
    var date: Date
    var read: Bool
    var kind: AlertKind

    init(
        id: UUID = UUID(),
        title: String,
        body: String,
        date: Date = Date(),
        read: Bool = false,
        kind: AlertKind
    ) {
        self.id = id
        self.title = title
        self.body = body
        self.date = date
        self.read = read
        self.kind = kind
    }
}

enum AlertFrequency: String, Codable, CaseIterable, Identifiable {
    case rare
    case normal
    case frequent

    var id: String { rawValue }

    var title: String {
        switch self {
        case .rare: return "Rare"
        case .normal: return "Normal"
        case .frequent: return "Frequent"
        }
    }

    var interval: TimeInterval {
        switch self {
        case .rare: return 6 * 3600
        case .normal: return 2 * 3600
        case .frequent: return 45 * 60
        }
    }
}

struct ScheduledAlert: Identifiable, Codable, Hashable {
    var id: UUID
    var fireDate: Date
    var contactName: String
    var amount: Double
    var note: String
    var incomingPayment: Bool
    var applied: Bool
}

struct BuckSnapshot: Codable {
    var holderName: String
    var checkingBalance: Double
    var pendingIncoming: Double
    var familySavings: Double
    var silverUnlocked: Bool
    var premiumUnlocked: Bool
    var contacts: [Contact]
    var transactions: [LedgerEntry]
    var requests: [PaymentRequest]
    var goals: [SavingsGoal]
    var selectedATMID: String?
    var alerts: [BuckAlert]
    var alertsEnabled: Bool
    var simulatedAlertsEnabled: Bool
    var alertFrequency: AlertFrequency
    var scheduledAlerts: [ScheduledAlert]
    var askedNotificationPermission: Bool

    init(
        holderName: String,
        checkingBalance: Double,
        pendingIncoming: Double,
        familySavings: Double,
        silverUnlocked: Bool,
        premiumUnlocked: Bool = false,
        contacts: [Contact],
        transactions: [LedgerEntry],
        requests: [PaymentRequest],
        goals: [SavingsGoal],
        selectedATMID: String?,
        alerts: [BuckAlert] = [],
        alertsEnabled: Bool = true,
        simulatedAlertsEnabled: Bool = true,
        alertFrequency: AlertFrequency = .normal,
        scheduledAlerts: [ScheduledAlert] = [],
        askedNotificationPermission: Bool = false
    ) {
        self.holderName = holderName
        self.checkingBalance = checkingBalance
        self.pendingIncoming = pendingIncoming
        self.familySavings = familySavings
        self.silverUnlocked = silverUnlocked
        self.premiumUnlocked = premiumUnlocked
        self.contacts = contacts
        self.transactions = transactions
        self.requests = requests
        self.goals = goals
        self.selectedATMID = selectedATMID
        self.alerts = alerts
        self.alertsEnabled = alertsEnabled
        self.simulatedAlertsEnabled = simulatedAlertsEnabled
        self.alertFrequency = alertFrequency
        self.scheduledAlerts = scheduledAlerts
        self.askedNotificationPermission = askedNotificationPermission
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        holderName = try c.decode(String.self, forKey: .holderName)
        checkingBalance = try c.decode(Double.self, forKey: .checkingBalance)
        pendingIncoming = try c.decode(Double.self, forKey: .pendingIncoming)
        familySavings = try c.decode(Double.self, forKey: .familySavings)
        silverUnlocked = try c.decode(Bool.self, forKey: .silverUnlocked)
        premiumUnlocked = try c.decodeIfPresent(Bool.self, forKey: .premiumUnlocked) ?? false
        contacts = try c.decode([Contact].self, forKey: .contacts)
        transactions = try c.decode([LedgerEntry].self, forKey: .transactions)
        requests = try c.decode([PaymentRequest].self, forKey: .requests)
        goals = try c.decode([SavingsGoal].self, forKey: .goals)
        selectedATMID = try c.decodeIfPresent(String.self, forKey: .selectedATMID)
        alerts = try c.decodeIfPresent([BuckAlert].self, forKey: .alerts) ?? []
        alertsEnabled = try c.decodeIfPresent(Bool.self, forKey: .alertsEnabled) ?? true
        simulatedAlertsEnabled = try c.decodeIfPresent(Bool.self, forKey: .simulatedAlertsEnabled) ?? true
        alertFrequency = try c.decodeIfPresent(AlertFrequency.self, forKey: .alertFrequency) ?? .normal
        scheduledAlerts = try c.decodeIfPresent([ScheduledAlert].self, forKey: .scheduledAlerts) ?? []
        askedNotificationPermission = try c.decodeIfPresent(Bool.self, forKey: .askedNotificationPermission) ?? false
    }
}

enum BuckSeed {
    static let lucia = Contact(name: "Lucia", handle: "lucia.vc", palette: 0)
    static let jason = Contact(name: "Jason", handle: "jason.leonida", palette: 1)
    static let cal = Contact(name: "Cal", handle: "cal.hooks", palette: 2)
    static let boobie = Contact(name: "Boobie Ike", handle: "boobie.ike", palette: 3)

    static let people: [Contact] = [
        lucia,
        jason,
        cal,
        boobie,
        Contact(name: "Dre'Quan Priest", handle: "drequan.raw", palette: 4),
        Contact(name: "Raul Bautista", handle: "raul.scores", palette: 5),
        Contact(name: "Brian Heder", handle: "brian.heder", palette: 6),
        Contact(name: "Bae-Luxe", handle: "baelux", palette: 7),
        Contact(name: "Roxy Rashad", handle: "roxy.dimez", palette: 0),
        Contact(name: "Lori Heder", handle: "lori.heder", palette: 1),
        Contact(name: "Lorena Caminos", handle: "lorena.caminos", palette: 2),
        Contact(name: "DWNPLY", handle: "dwnply", palette: 3),
        Contact(name: "Mia Caminos", handle: "mia.realty", palette: 4),
        Contact(name: "Kat Rosselli", handle: "kat.rosselli", palette: 5),
        Contact(name: "Valentina", handle: "valentina.vc", palette: 6),
        Contact(name: "Andrés de León", handle: "andres.deleon", palette: 7),
        Contact(name: "Randy", handle: "randy.vc", palette: 3)
    ]

    static let businesses: [Contact] = [
        Contact(name: "RydeMe", handle: "rydeme", kind: .business, symbol: "car.fill", palette: 0),
        Contact(name: "Scooter Bros", handle: "scooterbros", kind: .business, symbol: "bicycle", palette: 1),
        Contact(name: "Ammu-Nation", handle: "ammunation", kind: .business, symbol: "shield.fill", palette: 2),
        Contact(name: "Pay 'n' Spray", handle: "paynspray", kind: .business, symbol: "paintbrush.fill", palette: 3),
        Contact(name: "Cluckin' Bell", handle: "cluckinbell", kind: .business, symbol: "fork.knife", palette: 4),
        Contact(name: "LTD Gasoline", handle: "ltdgas", kind: .business, symbol: "fuelpump.fill", palette: 5),
        Contact(name: "Only Raw Records", handle: "onlyraw", kind: .business, symbol: "music.note", palette: 6),
        Contact(name: "Jack of Hearts", handle: "jackofhearts", kind: .business, symbol: "heart.fill", palette: 7)
    ]

    static var allContacts: [Contact] { people + businesses }

    static func snapshot() -> BuckSnapshot {
        let contacts = allContacts
        let now = Date()
        func ago(_ hours: Double) -> Date { now.addingTimeInterval(-hours * 3600) }

        let transactions: [LedgerEntry] = [
            LedgerEntry(title: "Randy", subtitle: "Pending transfer", amount: 14_425, date: ago(1), kind: .paymentIn, pending: true),
            LedgerEntry(title: "Randy", subtitle: "Pending transfer", amount: 9_620, date: ago(2), kind: .paymentIn, pending: true),
            LedgerEntry(title: "Randy", subtitle: "Pending transfer", amount: 29_315, date: ago(3), kind: .paymentIn, pending: true),
            LedgerEntry(title: "ATM", subtitle: "Cash deposit", amount: 1_794, date: ago(4), kind: .seed),
            LedgerEntry(title: "Unknown", subtitle: "Card purchase", amount: -1_560, date: ago(6), kind: .seed),
            LedgerEntry(title: "Chuck's Tackle & Shot", subtitle: "Bait and gear", amount: -975, date: ago(8), kind: .seed),
            LedgerEntry(title: "BuckMe Maintenance Fee", subtitle: "Account fee", amount: -33, date: ago(10), kind: .seed),
            LedgerEntry(title: "Xero Gas - Tequesta", subtitle: "Fuel", amount: -31, date: ago(12), kind: .seed),
            LedgerEntry(title: "Electric Fang Tattoo", subtitle: "Ink", amount: -220, date: ago(14), kind: .seed),
            LedgerEntry(title: "RydeMe", subtitle: "Night ride to Ocean Drive", amount: -18.40, date: ago(16), kind: .seed),
            LedgerEntry(title: "Scooter Bros", subtitle: "Boardwalk rental", amount: -12.00, date: ago(18), kind: .seed),
            LedgerEntry(title: "Ammu-Nation", subtitle: "Range fee + ear pro", amount: -64.99, date: ago(20), kind: .seed),
            LedgerEntry(title: "Lucia", subtitle: "Split the motel", amount: 300.00, date: ago(26), kind: .seed),
            LedgerEntry(title: "Jason", subtitle: "Fence cut", amount: 1250.00, date: ago(44), kind: .seed),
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
            pendingIncoming: 53_360,
            familySavings: 2_400,
            silverUnlocked: false,
            contacts: contacts,
            transactions: transactions,
            requests: requests,
            goals: goals,
            selectedATMID: nil,
            alerts: [
                BuckAlert(title: "BuckMe", body: "Lucia sent you $300", date: ago(26), read: true, kind: .paymentIn),
                BuckAlert(title: "BuckMe", body: "Cal requested $40", date: ago(5), read: false, kind: .requestIn)
            ]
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
