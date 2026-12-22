import Foundation
import SwiftUI

enum AppTab: String, CaseIterable, Identifiable {
    case home, pay, invest, card, more
    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: return "Home"
        case .pay: return "Pay"
        case .invest: return "Invest"
        case .card: return "Card"
        case .more: return "More"
        }
    }

    var symbol: String {
        switch self {
        case .home: return "house.fill"
        case .pay: return "arrow.left.arrow.right"
        case .invest: return "chart.line.uptrend.xyaxis"
        case .card: return "creditcard.fill"
        case .more: return "square.grid.2x2.fill"
        }
    }
}

enum AccountKind: String, Codable, CaseIterable, Identifiable {
    case everyday, savings, credit
    var id: String { rawValue }

    var title: String {
        switch self {
        case .everyday: return "Everyday"
        case .savings: return "Savings"
        case .credit: return "Credit Card"
        }
    }
}

struct Account: Identifiable, Codable, Hashable {
    var id: String
    var kind: AccountKind
    var name: String
    var bsb: String
    var number: String
    var balance: Double
    var available: Double
    var creditLimit: Double?
    var bonusRate: Double?
    var baseRate: Double?
}

struct SavingsGoal: Identifiable, Codable, Hashable {
    var id: String
    var name: String
    var target: Double
    var saved: Double
    var symbol: String
    var emoji: String
    var targetDate: Date?
    var roundUpEnabled: Bool
    var roundUpIncrement: Double
    var celebrated: Bool

    var progress: Double {
        guard target > 0 else { return 0 }
        return min(1, max(0, saved / target))
    }

    var isReached: Bool { saved + 0.0001 >= target && target > 0 }

    init(
        id: String,
        name: String,
        target: Double,
        saved: Double,
        symbol: String,
        emoji: String = "",
        targetDate: Date? = nil,
        roundUpEnabled: Bool = false,
        roundUpIncrement: Double = 1,
        celebrated: Bool = false
    ) {
        self.id = id
        self.name = name
        self.target = target
        self.saved = saved
        self.symbol = symbol
        self.emoji = emoji
        self.targetDate = targetDate
        self.roundUpEnabled = roundUpEnabled
        self.roundUpIncrement = roundUpIncrement
        self.celebrated = celebrated
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        target = try c.decode(Double.self, forKey: .target)
        saved = try c.decode(Double.self, forKey: .saved)
        symbol = try c.decode(String.self, forKey: .symbol)
        emoji = try c.decodeIfPresent(String.self, forKey: .emoji) ?? ""
        targetDate = try c.decodeIfPresent(Date.self, forKey: .targetDate)
        roundUpEnabled = try c.decodeIfPresent(Bool.self, forKey: .roundUpEnabled) ?? false
        roundUpIncrement = try c.decodeIfPresent(Double.self, forKey: .roundUpIncrement) ?? 1
        celebrated = try c.decodeIfPresent(Bool.self, forKey: .celebrated) ?? false
    }
}

enum RoundUpIncrement: Double, CaseIterable, Identifiable, Codable {
    case one = 1
    case two = 2
    case five = 5
    case ten = 10
    var id: Double { rawValue }
    var title: String { "$\(Int(rawValue))" }
}

struct RoundUpRecord: Identifiable, Codable, Hashable {
    var id: String
    var goalId: String
    var goalName: String
    var merchant: String
    var purchaseAmount: Double
    var roundUpAmount: Double
    var increment: Double
    var date: Date
}

enum TxCategory: String, Codable, CaseIterable {
    case groceries, fuel, dining, transport, shopping, income, transfer, investing, bills, entertainment, health

    var title: String { rawValue.capitalized }

    var symbol: String {
        switch self {
        case .groceries: return "cart.fill"
        case .fuel: return "fuelpump.fill"
        case .dining: return "fork.knife"
        case .transport: return "tram.fill"
        case .shopping: return "bag.fill"
        case .income: return "arrow.down.circle.fill"
        case .transfer: return "arrow.left.arrow.right"
        case .investing: return "chart.line.uptrend.xyaxis"
        case .bills: return "doc.text.fill"
        case .entertainment: return "sparkles"
        case .health: return "heart.fill"
        }
    }

    var tint: Color {
        switch self {
        case .groceries: return Color(red: 0.22, green: 0.55, blue: 0.38)
        case .fuel: return Color(red: 0.75, green: 0.45, blue: 0.18)
        case .dining: return Color(red: 0.72, green: 0.32, blue: 0.28)
        case .transport: return Color(red: 0.25, green: 0.42, blue: 0.70)
        case .shopping: return Color(red: 0.48, green: 0.32, blue: 0.68)
        case .income: return SCBTheme.gain
        case .transfer: return SCBTheme.navyMid
        case .investing: return SCBTheme.gold
        case .bills: return Color(red: 0.35, green: 0.40, blue: 0.48)
        case .entertainment: return Color(red: 0.55, green: 0.28, blue: 0.52)
        case .health: return Color(red: 0.70, green: 0.28, blue: 0.38)
        }
    }
}

struct LedgerEntry: Identifiable, Codable, Hashable {
    var id: String
    var accountId: String
    var merchant: String
    var detail: String
    var amount: Double
    var category: TxCategory
    var date: Date
    var pending: Bool
}

struct Payee: Identifiable, Codable, Hashable {
    var id: String
    var name: String
    var phone: String
    var email: String
    var payId: String
    var bsb: String
    var account: String
    var thumbnail: Data?
    var source: String
}

enum InboxKind: String, Codable {
    case incomingRequest, outgoingRequest, incomingPayment
}

struct InboxItem: Identifiable, Codable, Hashable {
    var id: String
    var kind: InboxKind
    var name: String
    var amount: Double
    var note: String
    var date: Date
    var unread: Bool
    var acceptAt: Date?
    var settled: Bool

    init(
        id: String,
        kind: InboxKind,
        name: String,
        amount: Double,
        note: String,
        date: Date,
        unread: Bool,
        acceptAt: Date? = nil,
        settled: Bool = false
    ) {
        self.id = id
        self.kind = kind
        self.name = name
        self.amount = amount
        self.note = note
        self.date = date
        self.unread = unread
        self.acceptAt = acceptAt
        self.settled = settled
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        kind = try c.decode(InboxKind.self, forKey: .kind)
        name = try c.decode(String.self, forKey: .name)
        amount = try c.decode(Double.self, forKey: .amount)
        note = try c.decode(String.self, forKey: .note)
        date = try c.decode(Date.self, forKey: .date)
        unread = try c.decode(Bool.self, forKey: .unread)
        acceptAt = try c.decodeIfPresent(Date.self, forKey: .acceptAt)
        settled = try c.decodeIfPresent(Bool.self, forKey: .settled) ?? false
    }

    var isPendingOutgoing: Bool {
        kind == .outgoingRequest && !settled
    }
}

struct ScheduledPayment: Identifiable, Codable, Hashable {
    var id: String
    var payeeName: String
    var amount: Double
    var nextDate: Date
    var cadence: String
    var fromAccountId: String
}

enum IncomingPace: String, Codable, CaseIterable, Identifiable {
    case rare, normal, frequent
    var id: String { rawValue }
    var title: String { rawValue.capitalized }

    var interval: ClosedRange<Double> {
        switch self {
        case .rare: return 90...160
        case .normal: return 35...70
        case .frequent: return 12...24
        }
    }
}

struct Branch: Identifiable, Hashable {
    var id: String
    var name: String
    var kind: String
    var address: String
    var suburb: String
    var latitude: Double
    var longitude: Double
    var hours: String
}

struct Quote: Identifiable, Hashable, Codable {
    var id: String { symbol }
    var symbol: String
    var name: String
    var currency: String
    var price: Double
    var previousClose: Double
    var open: Double
    var high: Double
    var low: Double
    var volume: Double
    var fiftyTwoWeekHigh: Double
    var fiftyTwoWeekLow: Double
    var exchange: String
    var instrumentType: String
    var marketState: String
    var updatedAt: Date

    var change: Double { price - previousClose }
    var changePct: Double { previousClose == 0 ? 0 : (change / previousClose) * 100 }
}

struct ChartPoint: Identifiable, Hashable, Codable {
    var id: Date { date }
    var date: Date
    var close: Double
}

enum ChartRange: String, CaseIterable, Identifiable {
    case d1 = "1D"
    case d5 = "5D"
    case m1 = "1M"
    case m6 = "6M"
    case y1 = "1Y"
    case y5 = "5Y"
    var id: String { rawValue }

    var yahoo: (interval: String, range: String) {
        switch self {
        case .d1: return ("5m", "1d")
        case .d5: return ("15m", "5d")
        case .m1: return ("1d", "1mo")
        case .m6: return ("1d", "6mo")
        case .y1: return ("1d", "1y")
        case .y5: return ("1wk", "5y")
        }
    }
}

struct SearchHit: Identifiable, Hashable {
    var id: String { symbol }
    var symbol: String
    var name: String
    var exchange: String
    var type: String
}

struct Holding: Identifiable, Codable, Hashable {
    var id: String { symbol }
    var symbol: String
    var name: String
    var quantity: Double
    var averageCostAUD: Double
    var currency: String
}

enum OrderSide: String, Codable {
    case buy, sell
}

struct TradeOrder: Identifiable, Codable, Hashable {
    var id: String
    var symbol: String
    var name: String
    var side: OrderSide
    var quantity: Double
    var price: Double
    var currency: String
    var audAmount: Double
    var date: Date
}

struct PriceAlert: Identifiable, Codable, Hashable {
    var id: String
    var symbol: String
    var target: Double
    var above: Bool
    var triggered: Bool
}

struct BankNotice: Identifiable, Codable, Hashable {
    var id: String
    var title: String
    var body: String
    var date: Date
    var unread: Bool
}

enum AutoLockTimeout: Int, Codable, CaseIterable, Identifiable {
    case immediately = 0
    case thirtySeconds = 30
    case oneMinute = 60
    case fiveMinutes = 300
    var id: Int { rawValue }

    var title: String {
        switch self {
        case .immediately: return "Immediately"
        case .thirtySeconds: return "After 30 seconds"
        case .oneMinute: return "After 1 minute"
        case .fiveMinutes: return "After 5 minutes"
        }
    }
}

struct PersistedState: Codable {
    var holderName: String
    var accounts: [Account]
    var goals: [SavingsGoal]
    var transactions: [LedgerEntry]
    var payees: [Payee]
    var inbox: [InboxItem]
    var scheduled: [ScheduledPayment]
    var notices: [BankNotice]
    var cardFrozen: Bool
    var contactless: Bool
    var onlinePayments: Bool
    var atmWithdrawals: Bool
    var international: Bool
    var cardLast4: String
    var cardExpiry: String
    var hasCompletedOnboarding: Bool
    var incomingPace: IncomingPace
    var incomingEnabled: Bool
    var holdings: [Holding]
    var orders: [TradeOrder]
    var watchlist: [String]
    var alerts: [PriceAlert]
    var pinLength: Int
    var faceIDEnabled: Bool
    var autoLock: AutoLockTimeout
    var passTypeID: String
    var teamID: String
    var roundUps: [RoundUpRecord]
    var roundUpGoalId: String?

    init(
        holderName: String,
        accounts: [Account],
        goals: [SavingsGoal],
        transactions: [LedgerEntry],
        payees: [Payee],
        inbox: [InboxItem],
        scheduled: [ScheduledPayment],
        notices: [BankNotice],
        cardFrozen: Bool,
        contactless: Bool,
        onlinePayments: Bool,
        atmWithdrawals: Bool,
        international: Bool,
        cardLast4: String,
        cardExpiry: String,
        hasCompletedOnboarding: Bool,
        incomingPace: IncomingPace,
        incomingEnabled: Bool,
        holdings: [Holding],
        orders: [TradeOrder],
        watchlist: [String],
        alerts: [PriceAlert],
        pinLength: Int,
        faceIDEnabled: Bool,
        autoLock: AutoLockTimeout,
        passTypeID: String,
        teamID: String,
        roundUps: [RoundUpRecord] = [],
        roundUpGoalId: String? = nil
    ) {
        self.holderName = holderName
        self.accounts = accounts
        self.goals = goals
        self.transactions = transactions
        self.payees = payees
        self.inbox = inbox
        self.scheduled = scheduled
        self.notices = notices
        self.cardFrozen = cardFrozen
        self.contactless = contactless
        self.onlinePayments = onlinePayments
        self.atmWithdrawals = atmWithdrawals
        self.international = international
        self.cardLast4 = cardLast4
        self.cardExpiry = cardExpiry
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.incomingPace = incomingPace
        self.incomingEnabled = incomingEnabled
        self.holdings = holdings
        self.orders = orders
        self.watchlist = watchlist
        self.alerts = alerts
        self.pinLength = pinLength
        self.faceIDEnabled = faceIDEnabled
        self.autoLock = autoLock
        self.passTypeID = passTypeID
        self.teamID = teamID
        self.roundUps = roundUps
        self.roundUpGoalId = roundUpGoalId
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        holderName = try c.decode(String.self, forKey: .holderName)
        accounts = try c.decode([Account].self, forKey: .accounts)
        goals = try c.decode([SavingsGoal].self, forKey: .goals)
        transactions = try c.decode([LedgerEntry].self, forKey: .transactions)
        payees = try c.decode([Payee].self, forKey: .payees)
        inbox = try c.decode([InboxItem].self, forKey: .inbox)
        scheduled = try c.decode([ScheduledPayment].self, forKey: .scheduled)
        notices = try c.decode([BankNotice].self, forKey: .notices)
        cardFrozen = try c.decode(Bool.self, forKey: .cardFrozen)
        contactless = try c.decode(Bool.self, forKey: .contactless)
        onlinePayments = try c.decode(Bool.self, forKey: .onlinePayments)
        atmWithdrawals = try c.decode(Bool.self, forKey: .atmWithdrawals)
        international = try c.decode(Bool.self, forKey: .international)
        cardLast4 = try c.decode(String.self, forKey: .cardLast4)
        cardExpiry = try c.decode(String.self, forKey: .cardExpiry)
        hasCompletedOnboarding = try c.decode(Bool.self, forKey: .hasCompletedOnboarding)
        incomingPace = try c.decode(IncomingPace.self, forKey: .incomingPace)
        incomingEnabled = try c.decode(Bool.self, forKey: .incomingEnabled)
        holdings = try c.decode([Holding].self, forKey: .holdings)
        orders = try c.decode([TradeOrder].self, forKey: .orders)
        watchlist = try c.decode([String].self, forKey: .watchlist)
        alerts = try c.decode([PriceAlert].self, forKey: .alerts)
        pinLength = try c.decode(Int.self, forKey: .pinLength)
        faceIDEnabled = try c.decode(Bool.self, forKey: .faceIDEnabled)
        autoLock = try c.decode(AutoLockTimeout.self, forKey: .autoLock)
        passTypeID = try c.decode(String.self, forKey: .passTypeID)
        teamID = try c.decode(String.self, forKey: .teamID)
        roundUps = try c.decodeIfPresent([RoundUpRecord].self, forKey: .roundUps) ?? []
        roundUpGoalId = try c.decodeIfPresent(String.self, forKey: .roundUpGoalId)
    }
}

enum SeedData {
    static let geraldtonBranches: [Branch] = [
        Branch(id: "geraldton-marine", name: "Geraldton Marine Terrace", kind: "Branch", address: "88 Marine Terrace", suburb: "Geraldton WA 6530", latitude: -28.7744, longitude: 114.6089, hours: "9:00 am – 4:00 pm"),
        Branch(id: "geraldton-atm", name: "Batavia Coast ATM", kind: "ATM", address: "Chapman Road foreshore", suburb: "Geraldton WA 6530", latitude: -28.7689, longitude: 114.6138, hours: "Open 24 hours"),
        Branch(id: "perth-stgeorges", name: "Perth St Georges Terrace", kind: "Branch", address: "240 St Georges Terrace", suburb: "Perth WA 6000", latitude: -31.9535, longitude: 115.8570, hours: "9:00 am – 4:00 pm"),
        Branch(id: "perth-atm", name: "Elizabeth Quay ATM", kind: "ATM", address: "Elizabeth Quay", suburb: "Perth WA 6000", latitude: -31.9570, longitude: 115.8560, hours: "Open 24 hours"),
        Branch(id: "sydney-martin", name: "Sydney Martin Place", kind: "Branch", address: "1 Martin Place", suburb: "Sydney NSW 2000", latitude: -33.8678, longitude: 151.2090, hours: "9:00 am – 5:00 pm"),
        Branch(id: "melbourne-collins", name: "Melbourne Collins Street", kind: "Branch", address: "333 Collins Street", suburb: "Melbourne VIC 3000", latitude: -37.8170, longitude: 144.9630, hours: "9:00 am – 4:00 pm")
    ]

    static func fresh() -> PersistedState {
        let everyday = Account(id: "everyday", kind: .everyday, name: "Everyday", bsb: "980441", number: "20441827", balance: 12840.55, available: 12840.55, creditLimit: nil, bonusRate: nil, baseRate: nil)
        let savings = Account(id: "savings", kind: .savings, name: "Bonus Saver", bsb: "980441", number: "20441835", balance: 24620.10, available: 24620.10, creditLimit: nil, bonusRate: 4.75, baseRate: 1.50)
        let credit = Account(id: "credit", kind: .credit, name: "Southern Cross Credit", bsb: "980441", number: "53991204", balance: -842.30, available: 4157.70, creditLimit: 5000, bonusRate: nil, baseRate: nil)

        let now = Date()
        func daysAgo(_ d: Int, hour: Int = 11) -> Date {
            Calendar.current.date(byAdding: .day, value: -d, to: now).flatMap {
                Calendar.current.date(bySettingHour: hour, minute: 12, second: 0, of: $0)
            } ?? now
        }

        let txs: [LedgerEntry] = [
            LedgerEntry(id: "t1", accountId: "everyday", merchant: "Coastline Grocer", detail: "Geraldton", amount: -86.40, category: .groceries, date: daysAgo(0, hour: 9), pending: false),
            LedgerEntry(id: "t2", accountId: "everyday", merchant: "Geraldton Fuel Co", detail: "Unleaded", amount: -72.15, category: .fuel, date: daysAgo(0, hour: 8), pending: true),
            LedgerEntry(id: "t3", accountId: "everyday", merchant: "Batavia Coast Cafe", detail: "Flat white", amount: -6.50, category: .dining, date: daysAgo(1, hour: 7), pending: false),
            LedgerEntry(id: "t4", accountId: "everyday", merchant: "Harbour Lane Bakery", detail: "Sourdough", amount: -12.80, category: .dining, date: daysAgo(1, hour: 8), pending: false),
            LedgerEntry(id: "t5", accountId: "everyday", merchant: "Midwest Transit", detail: "Smartrider top up", amount: -40.00, category: .transport, date: daysAgo(2), pending: false),
            LedgerEntry(id: "t6", accountId: "everyday", merchant: "Salary · Batavia Health", detail: "Pay", amount: 4120.00, category: .income, date: daysAgo(3, hour: 6), pending: false),
            LedgerEntry(id: "t7", accountId: "everyday", merchant: "Sunset Hill Pharmacy", detail: "Script", amount: -24.90, category: .health, date: daysAgo(3, hour: 16), pending: false),
            LedgerEntry(id: "t8", accountId: "everyday", merchant: "Foreshore Cinema", detail: "Two tickets", amount: -38.00, category: .entertainment, date: daysAgo(4, hour: 19), pending: false),
            LedgerEntry(id: "t9", accountId: "everyday", merchant: "Norwest Energy", detail: "Electricity", amount: -164.22, category: .bills, date: daysAgo(5), pending: false),
            LedgerEntry(id: "t10", accountId: "everyday", merchant: "Chapman Road Outfitters", detail: "Trail jacket", amount: -149.00, category: .shopping, date: daysAgo(6), pending: false),
            LedgerEntry(id: "t11", accountId: "savings", merchant: "Bonus interest", detail: "November", amount: 92.44, category: .income, date: daysAgo(8), pending: false),
            LedgerEntry(id: "t12", accountId: "credit", merchant: "Indian Ocean Hotel", detail: "Dinner", amount: -78.00, category: .dining, date: daysAgo(2, hour: 20), pending: false),
            LedgerEntry(id: "t13", accountId: "everyday", merchant: "Transfer to Bonus Saver", detail: "Internal", amount: -500.00, category: .transfer, date: daysAgo(7), pending: false),
            LedgerEntry(id: "t14", accountId: "savings", merchant: "Transfer from Everyday", detail: "Internal", amount: 500.00, category: .transfer, date: daysAgo(7), pending: false)
        ]

        let payees = [
            Payee(id: "p1", name: "Amelia Crowe", phone: "0412 880 214", email: "amelia.crowe@examplemail.com.au", payId: "0412880214", bsb: "980441", account: "11882014", thumbnail: nil, source: "manual"),
            Payee(id: "p2", name: "Jonah Hale", phone: "0490 331 772", email: "jonah.hale@examplemail.com.au", payId: "jonah.hale@examplemail.com.au", bsb: "", account: "", thumbnail: nil, source: "manual"),
            Payee(id: "p3", name: "Priya Raman", phone: "0433 190 556", email: "priya.raman@examplemail.com.au", payId: "0433190556", bsb: "", account: "", thumbnail: nil, source: "manual")
        ]

        return PersistedState(
            holderName: "Dylan Lang",
            accounts: [everyday, savings, credit],
            goals: [
                SavingsGoal(id: "g1", name: "Coral Coast trip", target: 4000, saved: 2650, symbol: "airplane", emoji: "🏝️", targetDate: Calendar.current.date(byAdding: .month, value: 4, to: now), roundUpEnabled: true, roundUpIncrement: 1),
                SavingsGoal(id: "g2", name: "Emergency fund", target: 10000, saved: 8200, symbol: "shield.fill", emoji: "🛡️"),
                SavingsGoal(id: "g3", name: "New ute", target: 18000, saved: 5400, symbol: "car.fill", emoji: "🚙")
            ],
            transactions: txs,
            payees: payees,
            inbox: [
                InboxItem(id: "i1", kind: .incomingRequest, name: "Amelia Crowe", amount: 42.00, note: "Dinner at Batavia Coast Cafe", date: daysAgo(0, hour: 13), unread: true)
            ],
            scheduled: [
                ScheduledPayment(id: "s1", payeeName: "Norwest Energy", amount: 164.22, nextDate: Calendar.current.date(byAdding: .day, value: 9, to: now) ?? now, cadence: "Monthly", fromAccountId: "everyday")
            ],
            notices: [
                BankNotice(id: "n1", title: "PayID ready", body: "Your mobile PayID is active for Everyday ··1827.", date: daysAgo(1), unread: true)
            ],
            cardFrozen: false,
            contactless: true,
            onlinePayments: true,
            atmWithdrawals: true,
            international: true,
            cardLast4: "4419",
            cardExpiry: "09/29",
            hasCompletedOnboarding: false,
            incomingPace: .normal,
            incomingEnabled: true,
            holdings: [],
            orders: [],
            watchlist: ["BHP.AX", "CBA.AX", "CSL.AX", "WES.AX", "FMG.AX", "AAPL", "TSLA", "NVDA", "MSFT", "BTC-USD", "VAS.AX"],
            alerts: [],
            pinLength: 0,
            faceIDEnabled: false,
            autoLock: .immediately,
            passTypeID: "pass.com.dylanlang.southerncross",
            teamID: "",
            roundUps: [],
            roundUpGoalId: "g1"
        )
    }
}
