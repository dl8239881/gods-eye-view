import Combine
import Foundation
import SwiftUI

@MainActor
final class MarketStore: ObservableObject {
    static let shared = MarketStore()

    @Published var quotes: [String: Quote] = [:]
    @Published var charts: [String: [ChartPoint]] = [:]
    @Published var searchHits: [SearchHit] = []
    @Published var audPerUSD: Double = 1.54
    @Published var statusMessage: String?
    @Published var isRefreshing = false
    @Published var lastRefresh: Date?
    @Published var selectedSymbol: String?
    @Published var chartRange: ChartRange = .d1

    private var pollTask: Task<Void, Never>?
    private var alertTask: Task<Void, Never>?
    private let cacheKey = "southerncross.market.cache.v1"
    private weak var bank: BankStore?

    init() {
        loadCache()
    }

    func attach(bank: BankStore) {
        self.bank = bank
        bank.market = self
    }

    func refreshAlerts() async {
        guard let bank else { return }
        var symbols = Set(bank.watchlist)
        bank.alerts.filter { !$0.triggered }.forEach { symbols.insert($0.symbol) }
        bank.holdings.forEach { symbols.insert($0.symbol) }
        await refresh(symbols: Array(symbols))
        checkAlerts()
        WidgetBridge.publish(bank: bank, market: self)
    }

    func startAlertTimer() {
        alertTask?.cancel()
        alertTask = Task { [weak self] in
            while !Task.isCancelled {
                await self?.refreshAlerts()
                try? await Task.sleep(nanoseconds: 30_000_000_000)
            }
        }
    }

    func stopAlertTimer() {
        alertTask?.cancel()
        alertTask = nil
    }

    func startPolling() {
        pollTask?.cancel()
        pollTask = Task { [weak self] in
            while !Task.isCancelled {
                await self?.refreshVisible()
                try? await Task.sleep(nanoseconds: 15_000_000_000)
            }
        }
    }

    func stopPolling() {
        pollTask?.cancel()
        pollTask = nil
    }

    func refreshVisible() async {
        guard let bank else { return }
        var symbols = Set(bank.watchlist)
        bank.holdings.forEach { symbols.insert($0.symbol) }
        if let selectedSymbol { symbols.insert(selectedSymbol) }
        await refresh(symbols: Array(symbols))
        await refreshFX()
        checkAlerts()
    }

    func refresh(symbols: [String]) async {
        isRefreshing = true
        defer { isRefreshing = false }
        var anySuccess = false
        var lastError: String?
        await withTaskGroup(of: (String, Result<(Quote, [ChartPoint]), Error>).self) { group in
            for symbol in symbols {
                group.addTask {
                    do {
                        let pair = try await YahooFinanceClient.shared.quote(symbol: symbol)
                        return (symbol, .success(pair))
                    } catch {
                        return (symbol, .failure(error))
                    }
                }
            }
            for await (symbol, result) in group {
                switch result {
                case .success(let pair):
                    quotes[symbol] = pair.0
                    if chartRange == .d1 {
                        charts[symbol] = pair.1
                    }
                    anySuccess = true
                case .failure(let error):
                    lastError = error.localizedDescription
                }
            }
        }
        if anySuccess {
            lastRefresh = Date()
            statusMessage = lastError
            saveCache()
            checkAlerts()
            if let bank {
                WidgetBridge.publish(bank: bank, market: self)
            }
        } else if let lastError {
            statusMessage = lastError
        }
    }

    func loadChart(symbol: String, range: ChartRange) async {
        chartRange = range
        do {
            let pair = try await YahooFinanceClient.shared.chart(symbol: symbol, range: range)
            quotes[symbol] = pair.0
            charts[symbol] = pair.1
            statusMessage = nil
            saveCache()
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    func search(_ query: String) async {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 1 else {
            searchHits = []
            return
        }
        do {
            searchHits = try await YahooFinanceClient.shared.search(trimmed)
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    func refreshFX() async {
        do {
            audPerUSD = try await YahooFinanceClient.shared.audPerUSD()
        } catch {
            // Keep last FX rate.
        }
    }

    func audPrice(for quote: Quote) -> Double {
        if quote.currency.uppercased() == "AUD" { return quote.price }
        return quote.price * audPerUSD
    }

    func portfolioValueAUD() -> Double {
        guard let bank else { return 0 }
        return bank.holdings.reduce(0) { sum, holding in
            let quote = quotes[holding.symbol]
            let px = quote.map { audPrice(for: $0) } ?? holding.averageCostAUD
            return sum + px * holding.quantity
        }
    }

    func portfolioCostAUD() -> Double {
        guard let bank else { return 0 }
        return bank.holdings.reduce(0) { $0 + $1.averageCostAUD * $1.quantity }
    }

    func buy(symbol: String, quantity: Double) -> String? {
        guard quantity > 0, let quote = quotes[symbol], let bank else { return "Quote unavailable." }
        let aud = audPrice(for: quote) * quantity
        if bank.everyday.available < aud { return "Everyday balance is too low for this order." }
        var holding = bank.holdings.first(where: { $0.symbol == symbol }) ?? Holding(symbol: symbol, name: quote.name, quantity: 0, averageCostAUD: 0, currency: quote.currency)
        let newQty = holding.quantity + quantity
        holding.averageCostAUD = ((holding.averageCostAUD * holding.quantity) + aud) / newQty
        holding.quantity = newQty
        holding.name = quote.name
        let order = TradeOrder(id: UUID().uuidString, symbol: symbol, name: quote.name, side: .buy, quantity: quantity, price: quote.price, currency: quote.currency, audAmount: aud, date: Date())
        bank.applyTrade(order: order, holding: holding)
        SCBHaptics.success()
        return nil
    }

    func sell(symbol: String, quantity: Double) -> String? {
        guard quantity > 0, let quote = quotes[symbol], let bank else { return "Quote unavailable." }
        guard var holding = bank.holdings.first(where: { $0.symbol == symbol }), holding.quantity + 0.0000001 >= quantity else {
            return "You do not hold enough units."
        }
        let aud = audPrice(for: quote) * quantity
        holding.quantity -= quantity
        let order = TradeOrder(id: UUID().uuidString, symbol: symbol, name: quote.name, side: .sell, quantity: quantity, price: quote.price, currency: quote.currency, audAmount: aud, date: Date())
        bank.applyTrade(order: order, holding: holding)
        SCBHaptics.success()
        return nil
    }

    private func checkAlerts() {
        guard let bank else { return }
        for alert in bank.alerts where !alert.triggered {
            guard let quote = quotes[alert.symbol] else { continue }
            let hit = alert.above ? quote.price >= alert.target : quote.price <= alert.target
            if hit {
                bank.markAlertTriggered(alert.id)
                let direction = alert.above ? "above" : "below"
                let body = "\(alert.symbol) is \(direction) \(SCBFormat.money(alert.target, currency: quote.currency)) · now \(SCBFormat.money(quote.price, currency: quote.currency))"
                bank.post(banner: "Price alert", body: body)
                SCBNotifier.shared.send(title: "Price alert", body: body, id: "southerncross.alert.\(alert.id)")
            }
        }
    }

    private func saveCache() {
        let payload = CachePayload(quotes: Array(quotes.values), fx: audPerUSD, savedAt: Date())
        if let data = try? JSONEncoder().encode(payload) {
            UserDefaults.standard.set(data, forKey: cacheKey)
        }
    }

    private func loadCache() {
        guard let data = UserDefaults.standard.data(forKey: cacheKey),
              let payload = try? JSONDecoder().decode(CachePayload.self, from: data) else { return }
        for quote in payload.quotes {
            quotes[quote.symbol] = quote
        }
        audPerUSD = payload.fx
        lastRefresh = payload.savedAt
    }
}

private struct CachePayload: Codable {
    var quotes: [Quote]
    var fx: Double
    var savedAt: Date
}
