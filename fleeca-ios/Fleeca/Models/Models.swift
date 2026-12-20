import Foundation
import CoreLocation

enum AppTab: String, Codable, CaseIterable, Identifiable {
    case home, cards, fees, branches
    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: return "Home"
        case .cards: return "Cards"
        case .fees: return "Fees"
        case .branches: return "Branches"
        }
    }

    var symbol: String {
        switch self {
        case .home: return "house.fill"
        case .cards: return "creditcard.fill"
        case .fees: return "list.bullet.rectangle"
        case .branches: return "building.columns.fill"
        }
    }
}

enum TransactionKind: String, Codable {
    case deposit
    case purchase
    case fee
    case transfer
    case request
}

enum IncomingPace: String, Codable, CaseIterable, Identifiable {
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
        case .rare: return 180
        case .normal: return 70
        case .frequent: return 28
        }
    }
}

struct InAppBanner: Equatable, Identifiable {
    var id = UUID()
    var title: String
    var body: String
}

struct LedgerEntry: Identifiable, Codable, Equatable {
    var id: UUID
    var title: String
    var subtitle: String
    var amount: Double
    var date: Date
    var kind: TransactionKind
    var glyph: String

    init(
        id: UUID = UUID(),
        title: String,
        subtitle: String,
        amount: Double,
        date: Date,
        kind: TransactionKind,
        glyph: String
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.amount = amount
        self.date = date
        self.kind = kind
        self.glyph = glyph
    }
}

struct Contact: Identifiable, Codable, Equatable {
    var id: UUID
    var name: String
    var handle: String

    init(id: UUID = UUID(), name: String, handle: String) {
        self.id = id
        self.name = name
        self.handle = handle
    }

    var initials: String {
        let parts = name.split(separator: " ")
        let letters = parts.prefix(2).compactMap { $0.first }
        return String(letters).uppercased()
    }
}

struct InboxItem: Identifiable, Codable, Equatable {
    var id: UUID
    var title: String
    var body: String
    var date: Date
    var amount: Double?
    var read: Bool

    init(
        id: UUID = UUID(),
        title: String,
        body: String,
        date: Date = Date(),
        amount: Double? = nil,
        read: Bool = false
    ) {
        self.id = id
        self.title = title
        self.body = body
        self.date = date
        self.amount = amount
        self.read = read
    }
}

struct AdvisorBooking: Codable, Equatable {
    var branch: String
    var slot: String
    var bookedAt: Date
}

struct CreditRequest: Codable, Equatable {
    var requestedAt: Date
}

enum BranchRegion: String, Codable {
    case viceCity = "Vice City"
    case losSantos = "Los Santos and Blaine County"
}

struct BranchHours: Codable, Equatable {
    var weekdayOpen: Int
    var weekdayClose: Int
    var saturdayOpen: Int?
    var saturdayClose: Int?

    func isOpen(at date: Date = Date(), calendar: Calendar = .current) -> Bool {
        let weekday = calendar.component(.weekday, from: date)
        let minutes = calendar.component(.hour, from: date) * 60 + calendar.component(.minute, from: date)
        if weekday == 1 { return false }
        if weekday == 7 {
            guard let open = saturdayOpen, let close = saturdayClose else { return false }
            return minutes >= open && minutes < close
        }
        return minutes >= weekdayOpen && minutes < weekdayClose
    }

    var summary: String {
        func clock(_ minutes: Int) -> String {
            String(format: "%d:%02d", minutes / 60, minutes % 60)
        }
        var text = "Mon to Fri \(clock(weekdayOpen)) to \(clock(weekdayClose))"
        if let open = saturdayOpen, let close = saturdayClose {
            text += " · Sat \(clock(open)) to \(clock(close))"
        }
        return text
    }
}

struct Branch: Identifiable, Equatable {
    var id: String
    var name: String
    var address: String
    var city: String
    var region: BranchRegion
    var hours: BranchHours
    var note: String?
    var latitude: Double
    var longitude: Double

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    static let all: [Branch] = [
        Branch(
            id: "ocean-beach",
            name: "Ocean Beach",
            address: "Thompson Avenue",
            city: "Ocean Beach, Vice City",
            region: .viceCity,
            hours: BranchHours(weekdayOpen: 9 * 60, weekdayClose: 17 * 60, saturdayOpen: 9 * 60, saturdayClose: 13 * 60),
            note: nil,
            latitude: 25.7825,
            longitude: -80.1340
        ),
        Branch(
            id: "vickery",
            name: "Vickery Drive",
            address: "SW 4th Street and Vickery Drive",
            city: "Downtown Vice City",
            region: .viceCity,
            hours: BranchHours(weekdayOpen: 8 * 60 + 30, weekdayClose: 17 * 60 + 30, saturdayOpen: nil, saturdayClose: nil),
            note: "Revolving door recently serviced.",
            latitude: 25.7743,
            longitude: -80.1937
        ),
        Branch(
            id: "legion",
            name: "Legion Square",
            address: "Vespucci Boulevard",
            city: "Legion Square",
            region: .losSantos,
            hours: BranchHours(weekdayOpen: 9 * 60, weekdayClose: 17 * 60, saturdayOpen: nil, saturdayClose: nil),
            note: nil,
            latitude: 25.7617,
            longitude: -80.1918
        ),
        Branch(
            id: "vespucci",
            name: "Vespucci Boulevard",
            address: "Vespucci Boulevard",
            city: "Pillbox Hill",
            region: .losSantos,
            hours: BranchHours(weekdayOpen: 9 * 60, weekdayClose: 17 * 60, saturdayOpen: nil, saturdayClose: nil),
            note: nil,
            latitude: 25.7680,
            longitude: -80.2005
        ),
        Branch(
            id: "banham",
            name: "Banham Canyon",
            address: "Great Ocean Highway",
            city: "Banham Canyon",
            region: .losSantos,
            hours: BranchHours(weekdayOpen: 10 * 60, weekdayClose: 16 * 60, saturdayOpen: nil, saturdayClose: nil),
            note: "Light security. Ocean views.",
            latitude: 25.7906,
            longitude: -80.1300
        ),
        Branch(
            id: "great-ocean",
            name: "Great Ocean Highway",
            address: "Great Ocean Highway",
            city: "Banham Canyon",
            region: .losSantos,
            hours: BranchHours(weekdayOpen: 10 * 60, weekdayClose: 16 * 60, saturdayOpen: nil, saturdayClose: nil),
            note: "Box 167 was last seen leaving this way.",
            latitude: 25.8005,
            longitude: -80.1268
        )
    ]
}

struct PersistedState: Codable {
    var holderName: String
    var accountLast4: String
    var newAccountLast4: String
    var balance: Double
    var transactions: [LedgerEntry]
    var contacts: [Contact]
    var inbox: [InboxItem]
    var cardFrozen: Bool
    var contactless: Bool
    var onlinePayments: Bool
    var spendingLimit: Double
    var chargeNotifications: Bool
    var notificationFees: Bool
    var hasCompletedOnboarding: Bool
    var advisorBooking: AdvisorBooking?
    var creditRequest: CreditRequest?
    var rentedBox: String?
    var unreadCount: Int
    var spendingLimitEnabled: Bool
    var incomingActivity: Bool
    var incomingPace: IncomingPace
    var appliedIncomingIDs: [String]

    enum CodingKeys: String, CodingKey {
        case holderName, accountLast4, newAccountLast4, balance, transactions, contacts, inbox
        case cardFrozen, contactless, onlinePayments, spendingLimit, chargeNotifications, notificationFees
        case hasCompletedOnboarding, advisorBooking, creditRequest, rentedBox, unreadCount
        case spendingLimitEnabled, incomingActivity, incomingPace, appliedIncomingIDs
    }

    init(
        holderName: String,
        accountLast4: String,
        newAccountLast4: String,
        balance: Double,
        transactions: [LedgerEntry],
        contacts: [Contact],
        inbox: [InboxItem],
        cardFrozen: Bool,
        contactless: Bool,
        onlinePayments: Bool,
        spendingLimit: Double,
        chargeNotifications: Bool,
        notificationFees: Bool,
        hasCompletedOnboarding: Bool,
        advisorBooking: AdvisorBooking?,
        creditRequest: CreditRequest?,
        rentedBox: String?,
        unreadCount: Int,
        spendingLimitEnabled: Bool = false,
        incomingActivity: Bool = true,
        incomingPace: IncomingPace = .normal,
        appliedIncomingIDs: [String] = []
    ) {
        self.holderName = holderName
        self.accountLast4 = accountLast4
        self.newAccountLast4 = newAccountLast4
        self.balance = balance
        self.transactions = transactions
        self.contacts = contacts
        self.inbox = inbox
        self.cardFrozen = cardFrozen
        self.contactless = contactless
        self.onlinePayments = onlinePayments
        self.spendingLimit = spendingLimit
        self.chargeNotifications = chargeNotifications
        self.notificationFees = notificationFees
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.advisorBooking = advisorBooking
        self.creditRequest = creditRequest
        self.rentedBox = rentedBox
        self.unreadCount = unreadCount
        self.spendingLimitEnabled = spendingLimitEnabled
        self.incomingActivity = incomingActivity
        self.incomingPace = incomingPace
        self.appliedIncomingIDs = appliedIncomingIDs
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        holderName = try container.decode(String.self, forKey: .holderName)
        accountLast4 = try container.decode(String.self, forKey: .accountLast4)
        newAccountLast4 = try container.decode(String.self, forKey: .newAccountLast4)
        balance = try container.decode(Double.self, forKey: .balance)
        transactions = try container.decode([LedgerEntry].self, forKey: .transactions)
        contacts = try container.decode([Contact].self, forKey: .contacts)
        inbox = try container.decode([InboxItem].self, forKey: .inbox)
        cardFrozen = try container.decode(Bool.self, forKey: .cardFrozen)
        contactless = try container.decode(Bool.self, forKey: .contactless)
        onlinePayments = try container.decode(Bool.self, forKey: .onlinePayments)
        spendingLimit = try container.decode(Double.self, forKey: .spendingLimit)
        chargeNotifications = try container.decode(Bool.self, forKey: .chargeNotifications)
        notificationFees = try container.decode(Bool.self, forKey: .notificationFees)
        hasCompletedOnboarding = try container.decode(Bool.self, forKey: .hasCompletedOnboarding)
        advisorBooking = try container.decodeIfPresent(AdvisorBooking.self, forKey: .advisorBooking)
        creditRequest = try container.decodeIfPresent(CreditRequest.self, forKey: .creditRequest)
        rentedBox = try container.decodeIfPresent(String.self, forKey: .rentedBox)
        unreadCount = try container.decode(Int.self, forKey: .unreadCount)
        spendingLimitEnabled = try container.decodeIfPresent(Bool.self, forKey: .spendingLimitEnabled) ?? false
        incomingActivity = try container.decodeIfPresent(Bool.self, forKey: .incomingActivity) ?? true
        incomingPace = try container.decodeIfPresent(IncomingPace.self, forKey: .incomingPace) ?? .normal
        appliedIncomingIDs = try container.decodeIfPresent([String].self, forKey: .appliedIncomingIDs) ?? []
    }
}

enum SeedData {
    static func date(hour: Int, minute: Int, daysAgo: Int = 0) -> Date {
        let calendar = Calendar.current
        let base = calendar.date(byAdding: .day, value: -daysAgo, to: Date()) ?? Date()
        return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: base) ?? base
    }

    static func contacts() -> [Contact] {
        [
            Contact(name: "Michael De Santa", handle: "michael"),
            Contact(name: "Franklin Clinton", handle: "franklin"),
            Contact(name: "Trevor Philips", handle: "trevor"),
            Contact(name: "Lamar Davis", handle: "lamar"),
            Contact(name: "Lester Crest", handle: "lester"),
            Contact(name: "Tommy Vercetti", handle: "tommy"),
            Contact(name: "Lance Vance", handle: "lance"),
            Contact(name: "Ken Rosenberg", handle: "ken"),
            Contact(name: "Mercedes Cortez", handle: "mercedes"),
            Contact(name: "Kent Paul", handle: "kent")
        ]
    }

    static func transactions() -> [LedgerEntry] {
        [
            LedgerEntry(title: "Deposit", subtitle: "Vickery Drive · 9:02", amount: 2400.00, date: date(hour: 9, minute: 2), kind: .deposit, glyph: "arrow.down"),
            LedgerEntry(title: "Sprunk", subtitle: "Vice Beach · 8:47", amount: -1.25, date: date(hour: 8, minute: 47), kind: .purchase, glyph: "S"),
            LedgerEntry(title: "ATM fee", subtitle: "Ocean Drive · 8:15", amount: -2.50, date: date(hour: 8, minute: 15), kind: .fee, glyph: "banknote"),
            LedgerEntry(title: "Monthly maintenance", subtitle: "Fleeca · Yesterday", amount: -12.00, date: date(hour: 9, minute: 0, daysAgo: 1), kind: .fee, glyph: "calendar"),
            LedgerEntry(title: "Paper statement", subtitle: "Fleeca · Yesterday", amount: -3.00, date: date(hour: 8, minute: 40, daysAgo: 1), kind: .fee, glyph: "doc"),
            LedgerEntry(title: "Notification fee", subtitle: "Fleeca · Yesterday", amount: -0.08, date: date(hour: 8, minute: 41, daysAgo: 1), kind: .fee, glyph: "bell")
        ]
    }

    static func fresh() -> PersistedState {
        PersistedState(
            holderName: "New Customer",
            accountLast4: "4471",
            newAccountLast4: "4844",
            balance: 2384.17,
            transactions: transactions(),
            contacts: contacts(),
            inbox: [
                InboxItem(
                    title: "Notification fee",
                    body: "A notification fee of $0.08 has been applied.",
                    date: date(hour: 8, minute: 41, daysAgo: 1),
                    amount: -0.08,
                    read: true
                )
            ],
            cardFrozen: false,
            contactless: true,
            onlinePayments: true,
            spendingLimit: 500,
            chargeNotifications: true,
            notificationFees: true,
            hasCompletedOnboarding: false,
            advisorBooking: nil,
            creditRequest: nil,
            rentedBox: nil,
            unreadCount: 0,
            spendingLimitEnabled: false,
            incomingActivity: true,
            incomingPace: .normal,
            appliedIncomingIDs: []
        )
    }
}
