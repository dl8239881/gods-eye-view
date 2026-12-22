import Foundation

enum MarketError: LocalizedError {
    case offline
    case rateLimited
    case decoding
    case empty

    var errorDescription: String? {
        switch self {
        case .offline: return "Markets are unreachable. Showing the last saved prices."
        case .rateLimited: return "Quote refresh paused. Showing the last saved prices."
        case .decoding: return "Quote data could not be read."
        case .empty: return "No quote returned for that symbol."
        }
    }
}

actor YahooFinanceClient {
    static let shared = YahooFinanceClient()

    private let session: URLSession
    private let hosts = ["query1.finance.yahoo.com", "query2.finance.yahoo.com"]

    init() {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 12
        config.httpAdditionalHeaders = [
            "User-Agent": "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1",
            "Accept": "application/json"
        ]
        session = URLSession(configuration: config)
    }

    func quote(symbol: String) async throws -> (Quote, [ChartPoint]) {
        try await chart(symbol: symbol, interval: "5m", range: "1d")
    }

    func chart(symbol: String, range: ChartRange) async throws -> (Quote, [ChartPoint]) {
        let pair = range.yahoo
        return try await chart(symbol: symbol, interval: pair.interval, range: pair.range)
    }

    func search(_ query: String) async throws -> [SearchHit] {
        let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query
        let data = try await get(path: "/v1/finance/search?q=\(encoded)&quotesCount=12&newsCount=0")
        let decoded = try JSONDecoder().decode(SearchResponse.self, from: data)
        return (decoded.quotes ?? []).compactMap { item in
            guard let symbol = item.symbol, !symbol.isEmpty else { return nil }
            return SearchHit(
                symbol: symbol,
                name: item.shortname ?? item.longname ?? symbol,
                exchange: item.exchDisp ?? item.exchange ?? "",
                type: item.quoteType ?? item.typeDisp ?? ""
            )
        }
    }

    func audPerUSD() async throws -> Double {
        let (quote, _) = try await chart(symbol: "AUDUSD=X", interval: "1d", range: "1d")
        // AUDUSD=X is USD per 1 AUD. AUD per 1 USD is the inverse.
        guard quote.price > 0 else { return 1.54 }
        return 1.0 / quote.price
    }

    private func chart(symbol: String, interval: String, range: String) async throws -> (Quote, [ChartPoint]) {
        let encoded = symbol.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? symbol
        let data = try await get(path: "/v8/finance/chart/\(encoded)?interval=\(interval)&range=\(range)&includePrePost=false")
        let decoded = try JSONDecoder().decode(ChartResponse.self, from: data)
        guard let result = decoded.chart.result?.first else { throw MarketError.empty }
        let meta = result.meta
        let price = meta.regularMarketPrice ?? meta.chartPreviousClose ?? 0
        let previous = meta.chartPreviousClose ?? meta.previousClose ?? price
        let quote = Quote(
            symbol: meta.symbol ?? symbol,
            name: meta.shortName ?? meta.longName ?? symbol,
            currency: meta.currency ?? "USD",
            price: price,
            previousClose: previous,
            open: result.indicators.quote?.first?.open?.compactMap { $0 }.first ?? price,
            high: meta.regularMarketDayHigh ?? price,
            low: meta.regularMarketDayLow ?? price,
            volume: meta.regularMarketVolume ?? 0,
            fiftyTwoWeekHigh: meta.fiftyTwoWeekHigh ?? price,
            fiftyTwoWeekLow: meta.fiftyTwoWeekLow ?? price,
            exchange: meta.exchangeName ?? "",
            instrumentType: meta.instrumentType ?? "",
            marketState: marketState(for: meta),
            updatedAt: Date()
        )
        var points: [ChartPoint] = []
        if let stamps = result.timestamp, let closes = result.indicators.quote?.first?.close {
            for (idx, stamp) in stamps.enumerated() where idx < closes.count {
                if let close = closes[idx] {
                    points.append(ChartPoint(date: Date(timeIntervalSince1970: stamp), close: close))
                }
            }
        }
        return (quote, points)
    }

    private func marketState(for meta: ChartMeta) -> String {
        let tz = TimeZone(identifier: meta.exchangeTimezoneName ?? "") ?? .current
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = tz
        let now = Date()
        let weekday = calendar.component(.weekday, from: now)
        if weekday == 1 || weekday == 7 { return "Closed" }
        let hour = calendar.component(.hour, from: now)
        let minute = calendar.component(.minute, from: now)
        let mins = hour * 60 + minute
        let exchange = (meta.exchangeName ?? "").uppercased()
        if exchange.contains("ASX") || (meta.currency ?? "") == "AUD" && !(meta.symbol ?? "").contains("-") {
            return (mins >= 10 * 60 && mins < 16 * 60) ? "Open" : "Closed"
        }
        if (meta.instrumentType ?? "").uppercased().contains("CRYPTO") || (meta.symbol ?? "").contains("-USD") {
            return "Open"
        }
        return (mins >= (9 * 60 + 30) && mins < 16 * 60) ? "Open" : "Closed"
    }

    private func get(path: String) async throws -> Data {
        var lastError: Error = MarketError.offline
        for host in hosts {
            guard let url = URL(string: "https://\(host)\(path)") else { continue }
            do {
                let (data, response) = try await session.data(from: url)
                if let http = response as? HTTPURLResponse {
                    if http.statusCode == 429 { throw MarketError.rateLimited }
                    if http.statusCode >= 400 { throw MarketError.offline }
                }
                return data
            } catch let error as MarketError {
                lastError = error
                if case .rateLimited = error { throw error }
            } catch {
                lastError = MarketError.offline
            }
        }
        throw lastError
    }
}

private struct ChartResponse: Decodable {
    var chart: ChartBody
}

private struct ChartBody: Decodable {
    var result: [ChartResult]?
}

private struct ChartResult: Decodable {
    var meta: ChartMeta
    var timestamp: [TimeInterval]?
    var indicators: ChartIndicators
}

private struct ChartIndicators: Decodable {
    var quote: [ChartQuote]?
}

private struct ChartQuote: Decodable {
    var open: [Double?]?
    var close: [Double?]?
}

private struct ChartMeta: Decodable {
    var symbol: String?
    var currency: String?
    var exchangeName: String?
    var instrumentType: String?
    var regularMarketPrice: Double?
    var chartPreviousClose: Double?
    var previousClose: Double?
    var regularMarketDayHigh: Double?
    var regularMarketDayLow: Double?
    var regularMarketVolume: Double?
    var fiftyTwoWeekHigh: Double?
    var fiftyTwoWeekLow: Double?
    var shortName: String?
    var longName: String?
    var exchangeTimezoneName: String?
}

private struct SearchResponse: Decodable {
    var quotes: [SearchQuote]?
}

private struct SearchQuote: Decodable {
    var symbol: String?
    var shortname: String?
    var longname: String?
    var exchange: String?
    var exchDisp: String?
    var quoteType: String?
    var typeDisp: String?
}
