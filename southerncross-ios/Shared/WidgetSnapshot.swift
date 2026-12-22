import Foundation

enum SCBAppGroup {
    static let id = "group.com.dylanlang.southerncross"
    static let snapshotKey = "southerncross.widget.snapshot.v1"
}

struct WidgetSnapshot: Codable, Hashable {
    var balance: Double
    var accountName: String
    var accountLast4: String
    var transactions: [WidgetTransaction]
    var topGoal: WidgetGoal?
    var watchlist: [WidgetQuote]
    var updatedAt: Date

    static let placeholder = WidgetSnapshot(
        balance: 12840.55,
        accountName: "Everyday",
        accountLast4: "1827",
        transactions: [
            WidgetTransaction(id: "t1", merchant: "Coastline Grocer", amount: -86.40),
            WidgetTransaction(id: "t2", merchant: "Geraldton Fuel Co", amount: -72.15),
            WidgetTransaction(id: "t3", merchant: "Batavia Coast Cafe", amount: -6.50)
        ],
        topGoal: WidgetGoal(id: "g1", name: "Coral Coast trip", emoji: "🏝️", saved: 2650, target: 4000),
        watchlist: [
            WidgetQuote(symbol: "BHP.AX", price: 57.55, changePct: -0.31, spark: [58.1, 57.9, 57.6, 57.4, 57.7, 57.55]),
            WidgetQuote(symbol: "CBA.AX", price: 158.74, changePct: -0.41, spark: [159.4, 159.1, 158.8, 158.9, 158.74]),
            WidgetQuote(symbol: "AAPL", price: 342.01, changePct: 1.26, spark: [336.2, 338.0, 339.4, 341.1, 342.01])
        ],
        updatedAt: Date()
    )
}

struct WidgetTransaction: Codable, Hashable, Identifiable {
    var id: String
    var merchant: String
    var amount: Double
}

struct WidgetGoal: Codable, Hashable, Identifiable {
    var id: String
    var name: String
    var emoji: String
    var saved: Double
    var target: Double

    var progress: Double {
        guard target > 0 else { return 0 }
        return min(1, max(0, saved / target))
    }
}

struct WidgetQuote: Codable, Hashable, Identifiable {
    var id: String { symbol }
    var symbol: String
    var price: Double
    var changePct: Double
    var spark: [Double]
}

enum WidgetSnapshotStore {
    static func save(_ snapshot: WidgetSnapshot) {
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        UserDefaults.standard.set(data, forKey: SCBAppGroup.snapshotKey)
        UserDefaults(suiteName: SCBAppGroup.id)?.set(data, forKey: SCBAppGroup.snapshotKey)
    }

    static func load() -> WidgetSnapshot {
        let group = UserDefaults(suiteName: SCBAppGroup.id)?.data(forKey: SCBAppGroup.snapshotKey)
        let local = UserDefaults.standard.data(forKey: SCBAppGroup.snapshotKey)
        let data = group ?? local
        guard let data, let snapshot = try? JSONDecoder().decode(WidgetSnapshot.self, from: data) else {
            return .placeholder
        }
        return snapshot
    }
}
