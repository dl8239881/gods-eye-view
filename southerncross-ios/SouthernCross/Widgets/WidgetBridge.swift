import Foundation
import WidgetKit

@MainActor
enum WidgetBridge {
    static func publish(bank: BankStore, market: MarketStore) {
        let goal = bank.goals.max(by: { $0.progress < $1.progress }) ?? bank.goals.first
        let quotes = bank.watchlist.prefix(6).map { symbol -> WidgetQuote in
            let quote = market.quotes[symbol]
            let spark = (market.charts[symbol] ?? []).suffix(16).map(\.close)
            return WidgetQuote(
                symbol: symbol,
                price: quote?.price ?? 0,
                changePct: quote?.changePct ?? 0,
                spark: spark.isEmpty ? [quote?.price ?? 0] : Array(spark)
            )
        }
        let snapshot = WidgetSnapshot(
            balance: bank.everyday.balance,
            accountName: bank.everyday.name,
            accountLast4: SCBFormat.last4(bank.everyday.number),
            transactions: bank.transactions.prefix(4).map {
                WidgetTransaction(id: $0.id, merchant: $0.merchant, amount: $0.amount)
            },
            topGoal: goal.map {
                WidgetGoal(id: $0.id, name: $0.name, emoji: $0.emoji.isEmpty ? "★" : $0.emoji, saved: $0.saved, target: $0.target)
            },
            watchlist: Array(quotes),
            updatedAt: Date()
        )
        WidgetSnapshotStore.save(snapshot)
        WidgetCenter.shared.reloadAllTimelines()
    }
}
