import Charts
import SwiftUI

struct InvestView: View {
    @EnvironmentObject private var store: BankStore
    @EnvironmentObject private var market: MarketStore
    @State private var query = ""
    @State private var pathSymbol: String?

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    portfolioCard
                    searchField
                    if !market.searchHits.isEmpty { searchResults }
                    watchlist
                    holdings
                    orders
                }
                .padding(20)
            }
            .background(SCBTheme.paper.ignoresSafeArea())
            .navigationBarHidden(true)
            .background(
                NavigationLink(
                    destination: StockDetailView(symbol: pathSymbol ?? "BHP.AX"),
                    isActive: Binding(
                        get: { pathSymbol != nil },
                        set: { if !$0 { pathSymbol = nil } }
                    )
                ) { EmptyView() }
            )
        }
        .navigationViewStyle(.stack)
        .onAppear {
            market.attach(bank: store)
            market.startPolling()
            let args = ProcessInfo.processInfo.arguments
            if let idx = args.firstIndex(of: "-SCBScreen"), args.indices.contains(idx + 1), args[idx + 1] == "stock" {
                pathSymbol = "BHP.AX"
            }
        }
        .onDisappear { market.stopPolling() }
    }

    private var header: some View {
        HStack {
            Text("Invest")
                .font(.system(size: 28, weight: .semibold, design: .serif))
                .foregroundColor(SCBTheme.ink)
            Spacer()
            Button {
                store.presentedSheet = .alerts
            } label: {
                Image(systemName: "bell.badge")
                    .foregroundColor(SCBTheme.ink)
            }
            .accessibilityLabel("Price alerts")
        }
    }

    private var portfolioCard: some View {
        let value = market.portfolioValueAUD()
        let cost = market.portfolioCostAUD()
        let pl = value - cost
        return VStack(alignment: .leading, spacing: 8) {
            Text("Portfolio")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.white.opacity(0.7))
            RollingBalanceText(value: value)
            Text("\(SCBFormat.signedMoney(pl)) live P/L")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(pl >= 0 ? SCBTheme.goldBright : Color.white.opacity(0.8))
            if let status = market.statusMessage {
                Text(status).font(.system(size: 11)).foregroundColor(.white.opacity(0.7))
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(SCBTheme.heroGradient)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var searchField: some View {
        HStack {
            Image(systemName: "magnifyingglass").foregroundColor(SCBTheme.muted)
            TextField("Search ASX, US, ETF, crypto", text: $query)
                .onChange(of: query) { newValue in
                    Task { await market.search(newValue) }
                }
        }
        .padding(12)
        .background(SCBTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var searchResults: some View {
        GlassCard(padding: 8) {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(market.searchHits) { hit in
                    HStack {
                        Button {
                            pathSymbol = hit.symbol
                        } label: {
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(hit.symbol).font(.system(size: 14, weight: .semibold)).foregroundColor(SCBTheme.ink)
                                    Text(hit.name).font(.caption).foregroundColor(SCBTheme.muted)
                                }
                                Spacer()
                                Text(hit.exchange).font(.caption2).foregroundColor(SCBTheme.muted)
                            }
                            .padding(.vertical, 8)
                        }
                        watchStar(hit.symbol)
                    }
                }
            }
        }
    }

    private var watchlist: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Watchlist").font(.system(size: 16, weight: .semibold)).foregroundColor(SCBTheme.ink)
            GlassCard(padding: 8) {
                VStack(spacing: 0) {
                    ForEach(store.watchlist, id: \.self) { symbol in
                        HStack(spacing: 8) {
                            Button { pathSymbol = symbol } label: { quoteRow(symbol) }
                            watchStar(symbol)
                        }
                    }
                }
            }
        }
    }

    private var holdings: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Holdings").font(.system(size: 16, weight: .semibold)).foregroundColor(SCBTheme.ink)
            if store.holdings.isEmpty {
                Text("Buy from a stock page using your Everyday balance.")
                    .font(.footnote).foregroundColor(SCBTheme.muted)
            } else {
                GlassCard(padding: 8) {
                    VStack(spacing: 0) {
                        ForEach(store.holdings) { holding in
                            Button { pathSymbol = holding.symbol } label: {
                                holdingRow(holding)
                            }
                        }
                    }
                }
            }
        }
    }

    private var orders: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Orders").font(.system(size: 16, weight: .semibold)).foregroundColor(SCBTheme.ink)
            ForEach(store.orders.prefix(6)) { order in
                HStack {
                    Text("\(order.side.rawValue.uppercased()) \(order.symbol)")
                        .font(.system(size: 13, weight: .semibold))
                    Spacer()
                    Text(SCBFormat.money(order.audAmount))
                        .font(.system(size: 13).monospacedDigit())
                }
                .foregroundColor(SCBTheme.ink)
            }
        }
    }

    private func quoteRow(_ symbol: String) -> some View {
        let quote = market.quotes[symbol]
        return HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(symbol).font(.system(size: 14, weight: .semibold)).foregroundColor(SCBTheme.ink)
                Text(quote?.marketState ?? "—").font(.caption2).foregroundColor(SCBTheme.muted)
            }
            SparklineView(values: (market.charts[symbol] ?? []).map(\.close), up: (quote?.changePct ?? 0) >= 0)
                .frame(width: 64, height: 22)
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(quote.map { SCBFormat.money($0.price, currency: $0.currency) } ?? "…")
                    .font(.system(size: 14, weight: .semibold).monospacedDigit())
                    .foregroundColor(SCBTheme.ink)
                Text(quote.map { SCBFormat.pct($0.changePct) } ?? "")
                    .font(.caption)
                    .foregroundColor((quote?.changePct ?? 0) >= 0 ? SCBTheme.gain : SCBTheme.loss)
            }
        }
        .padding(.vertical, 8)
    }

    private func watchStar(_ symbol: String) -> some View {
        Button {
            SCBHaptics.select()
            store.toggleWatch(symbol)
        } label: {
            Image(systemName: store.isWatched(symbol) ? "star.fill" : "star")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(store.isWatched(symbol) ? SCBTheme.gold : SCBTheme.muted)
                .frame(width: 32, height: 32)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(store.isWatched(symbol) ? "Remove from watchlist" : "Add to watchlist")
    }

    private func holdingRow(_ holding: Holding) -> some View {
        let quote = market.quotes[holding.symbol]
        let px = quote.map { market.audPrice(for: $0) } ?? holding.averageCostAUD
        let value = px * holding.quantity
        let pl = value - holding.averageCostAUD * holding.quantity
        return HStack {
            VStack(alignment: .leading) {
                Text(holding.symbol).font(.system(size: 14, weight: .semibold)).foregroundColor(SCBTheme.ink)
                Text(String(format: "%.4g units · avg %@", holding.quantity, SCBFormat.money(holding.averageCostAUD)))
                    .font(.caption).foregroundColor(SCBTheme.muted)
            }
            Spacer()
            VStack(alignment: .trailing) {
                Text(SCBFormat.money(value)).font(.system(size: 14, weight: .semibold).monospacedDigit()).foregroundColor(SCBTheme.ink)
                Text(SCBFormat.signedMoney(pl)).font(.caption).foregroundColor(pl >= 0 ? SCBTheme.gain : SCBTheme.loss)
            }
        }
        .padding(.vertical, 8)
    }
}

struct StockDetailView: View {
    @EnvironmentObject private var store: BankStore
    @EnvironmentObject private var market: MarketStore
    let symbol: String
    @State private var qty = "1"
    @State private var message: String?
    @State private var alertPrice = ""

    var quote: Quote? { market.quotes[symbol] }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    VStack(alignment: .leading) {
                        Text(symbol).font(.system(size: 24, weight: .bold))
                        Text(quote?.name ?? "").foregroundColor(SCBTheme.muted)
                    }
                    Spacer()
                    Button {
                        SCBHaptics.select()
                        store.toggleWatch(symbol)
                    } label: {
                        Image(systemName: store.isWatched(symbol) ? "star.fill" : "star")
                            .foregroundColor(SCBTheme.gold)
                    }
                    Text(quote?.marketState ?? "")
                        .font(.system(size: 12, weight: .bold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background((quote?.marketState == "Open" ? SCBTheme.gain : SCBTheme.muted).opacity(0.15))
                        .clipShape(Capsule())
                }
                Text(quote.map { SCBFormat.money($0.price, currency: $0.currency) } ?? "…")
                    .font(.system(size: 36, weight: .bold, design: .rounded).monospacedDigit())
                Text(quote.map { "\(SCBFormat.signedMoney($0.change))  \(SCBFormat.pct($0.changePct))" } ?? "")
                    .foregroundColor((quote?.changePct ?? 0) >= 0 ? SCBTheme.gain : SCBTheme.loss)
                rangePicker
                chart
                stats
                tradeBox
                alertBox
            }
            .padding(20)
        }
        .background(SCBTheme.paper.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            market.selectedSymbol = symbol
            Task {
                await market.refresh(symbols: [symbol])
                await market.loadChart(symbol: symbol, range: market.chartRange)
            }
        }
        .onDisappear { market.selectedSymbol = nil }
    }

    private var rangePicker: some View {
        HStack {
            ForEach(ChartRange.allCases) { range in
                Button(range.rawValue) {
                    SCBHaptics.select()
                    Task { await market.loadChart(symbol: symbol, range: range) }
                }
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(market.chartRange == range ? SCBTheme.navyDeep : SCBTheme.ink)
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .background(market.chartRange == range ? SCBTheme.gold : SCBTheme.surface)
                .clipShape(Capsule())
            }
        }
    }

    private var chart: some View {
        let points = market.charts[symbol] ?? []
        let closes = points.map(\.close)
        let low = (closes.min() ?? 0)
        let high = (closes.max() ?? 1)
        let pad = max((high - low) * 0.12, max(high * 0.01, 0.5))
        return Chart(points) { point in
            LineMark(x: .value("Time", point.date), y: .value("Price", point.close))
                .foregroundStyle(SCBTheme.gold)
            AreaMark(x: .value("Time", point.date), y: .value("Price", point.close))
                .foregroundStyle(SCBTheme.gold.opacity(0.12))
        }
        .chartYScale(domain: (low - pad)...(high + pad))
        .chartXAxis(.hidden)
        .frame(height: 220)
        .padding(8)
        .background(SCBTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var stats: some View {
        let q = quote
        return LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            stat("Open", q.map { SCBFormat.money($0.open, currency: $0.currency) } ?? "—")
            stat("High", q.map { SCBFormat.money($0.high, currency: $0.currency) } ?? "—")
            stat("Low", q.map { SCBFormat.money($0.low, currency: $0.currency) } ?? "—")
            stat("Volume", q.map { String(format: "%.0f", $0.volume) } ?? "—")
            stat("52w high", q.map { SCBFormat.money($0.fiftyTwoWeekHigh, currency: $0.currency) } ?? "—")
            stat("52w low", q.map { SCBFormat.money($0.fiftyTwoWeekLow, currency: $0.currency) } ?? "—")
        }
    }

    private func stat(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption).foregroundColor(SCBTheme.muted)
            Text(value).font(.system(size: 14, weight: .semibold)).foregroundColor(SCBTheme.ink)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(SCBTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private var tradeBox: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Market order · Everyday \(SCBFormat.money(store.everyday.balance))")
                .font(.footnote).foregroundColor(SCBTheme.muted)
            TextField("Quantity", text: $qty).keyboardType(.decimalPad)
                .textFieldStyle(.roundedBorder)
            HStack {
                Button("Buy") {
                    message = market.buy(symbol: symbol, quantity: Double(qty) ?? 0) ?? "Bought \(qty) \(symbol)"
                }
                .buttonStyle(TradeButtonStyle(fill: SCBTheme.gain))
                Button("Sell") {
                    message = market.sell(symbol: symbol, quantity: Double(qty) ?? 0) ?? "Sold \(qty) \(symbol)"
                }
                .buttonStyle(TradeButtonStyle(fill: SCBTheme.loss))
            }
            if let message { Text(message).font(.footnote).foregroundColor(SCBTheme.ink) }
        }
    }

    private var alertBox: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Price alert").font(.headline)
            TextField("Target price", text: $alertPrice).keyboardType(.decimalPad).textFieldStyle(.roundedBorder)
            HStack {
                Button("Alert when above") {
                    saveAlert(above: true)
                }
                .buttonStyle(TradeButtonStyle(fill: SCBTheme.navy))
                Button("Alert when below") {
                    saveAlert(above: false)
                }
                .buttonStyle(TradeButtonStyle(fill: SCBTheme.navyMid))
            }
        }
    }

    private func saveAlert(above: Bool) {
        guard let target = Double(alertPrice), target > 0 else { return }
        store.addAlert(PriceAlert(id: UUID().uuidString, symbol: symbol, target: target, above: above, triggered: false))
        alertPrice = ""
        SCBHaptics.success()
    }
}

struct TradeButtonStyle: ButtonStyle {
    var fill: Color
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(fill.opacity(configuration.isPressed ? 0.8 : 1))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

struct SparklineView: View {
    let values: [Double]
    let up: Bool

    var body: some View {
        GeometryReader { geo in
            let points = values.isEmpty ? [0.0, 0.0] : values
            let minV = points.min() ?? 0
            let maxV = points.max() ?? 1
            let span = max(maxV - minV, 0.0001)
            Path { path in
                for (index, value) in points.enumerated() {
                    let x = geo.size.width * CGFloat(index) / CGFloat(max(points.count - 1, 1))
                    let y = geo.size.height * (1 - CGFloat((value - minV) / span))
                    if index == 0 { path.move(to: CGPoint(x: x, y: y)) }
                    else { path.addLine(to: CGPoint(x: x, y: y)) }
                }
            }
            .stroke(up ? SCBTheme.gain : SCBTheme.loss, style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
        }
    }
}

struct AlertsView: View {
    @EnvironmentObject private var store: BankStore
    @Environment(\.dismiss) private var dismiss
    @State private var symbol = "BHP.AX"
    @State private var target = ""
    @State private var above = true

    var body: some View {
        NavigationView {
            List {
                Section("New alert") {
                    TextField("Symbol", text: $symbol)
                        .textInputAutocapitalization(.characters)
                    TextField("Price", text: $target).keyboardType(.decimalPad)
                    Picker("Trigger", selection: $above) {
                        Text("Above").tag(true)
                        Text("Below").tag(false)
                    }
                    .pickerStyle(.segmented)
                    Button("Save alert") {
                        guard let price = Double(target), price > 0 else { return }
                        store.addAlert(PriceAlert(id: UUID().uuidString, symbol: symbol.uppercased(), target: price, above: above, triggered: false))
                        target = ""
                        SCBHaptics.success()
                    }
                }
                Section("Alerts") {
                    if store.alerts.isEmpty {
                        Text("No price alerts yet.").foregroundColor(SCBTheme.muted)
                    }
                    ForEach(store.alerts) { alert in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(alert.symbol).font(.headline)
                            Text("\(alert.above ? "Above" : "Below") \(SCBFormat.money(alert.target))\(alert.triggered ? " · triggered" : "")")
                                .font(.caption)
                                .foregroundColor(alert.triggered ? SCBTheme.gold : SCBTheme.muted)
                        }
                    }
                    .onDelete { indexSet in
                        for index in indexSet {
                            store.deleteAlert(store.alerts[index].id)
                        }
                    }
                }
            }
            .navigationTitle("Price alerts")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
        }
    }
}
