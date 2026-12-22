import SwiftUI
import WidgetKit

struct SnapshotEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot
}

struct SnapshotProvider: TimelineProvider {
    func placeholder(in context: Context) -> SnapshotEntry {
        SnapshotEntry(date: Date(), snapshot: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (SnapshotEntry) -> Void) {
        completion(SnapshotEntry(date: Date(), snapshot: WidgetSnapshotStore.load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SnapshotEntry>) -> Void) {
        let entry = SnapshotEntry(date: Date(), snapshot: WidgetSnapshotStore.load())
        let next = Calendar.current.date(byAdding: .minute, value: 15, to: Date()) ?? Date().addingTimeInterval(900)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

@main
struct SouthernCrossWidgetBundle: WidgetBundle {
    var body: some Widget {
        BalanceWidget()
        OverviewWidget()
        WatchlistWidget()
        GoalAccessoryWidget()
        BalanceAccessoryWidget()
        InlineBalanceWidget()
    }
}

struct BalanceWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SouthernCrossBalance", provider: SnapshotProvider()) { entry in
            BalanceWidgetView(snapshot: entry.snapshot)
        }
        .configurationDisplayName("Everyday balance")
        .description("See your Southern Cross Everyday balance.")
        .supportedFamilies([.systemSmall])
    }
}

struct OverviewWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SouthernCrossOverview", provider: SnapshotProvider()) { entry in
            OverviewWidgetView(snapshot: entry.snapshot)
        }
        .configurationDisplayName("Accounts overview")
        .description("Balance, recent transactions, and top goal progress.")
        .supportedFamilies([.systemMedium])
    }
}

struct WatchlistWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SouthernCrossWatchlist", provider: SnapshotProvider()) { entry in
            WatchlistWidgetView(snapshot: entry.snapshot)
        }
        .configurationDisplayName("Watchlist")
        .description("Live watchlist quotes and sparklines.")
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}

struct GoalAccessoryWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SouthernCrossGoalAccessory", provider: SnapshotProvider()) { entry in
            GoalAccessoryView(snapshot: entry.snapshot)
        }
        .configurationDisplayName("Goal progress")
        .description("Top savings goal progress.")
        .supportedFamilies([.accessoryCircular])
    }
}

struct BalanceAccessoryWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SouthernCrossBalanceAccessory", provider: SnapshotProvider()) { entry in
            BalanceAccessoryView(snapshot: entry.snapshot)
        }
        .configurationDisplayName("Balance")
        .description("Everyday balance on the Lock Screen.")
        .supportedFamilies([.accessoryRectangular])
    }
}

struct InlineBalanceWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SouthernCrossInlineBalance", provider: SnapshotProvider()) { entry in
            Text("SCB \(WidgetFormat.money(entry.snapshot.balance))")
        }
        .configurationDisplayName("Inline balance")
        .description("Everyday balance beside the clock.")
        .supportedFamilies([.accessoryInline])
    }
}

enum WidgetFormat {
    static func money(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "AUD"
        formatter.currencySymbol = "$"
        formatter.maximumFractionDigits = 2
        formatter.minimumFractionDigits = 2
        return formatter.string(from: NSNumber(value: value)) ?? String(format: "$%.2f", value)
    }

    static func pct(_ value: Double) -> String {
        String(format: "%@%.2f%%", value > 0 ? "+" : "", value)
    }
}

enum WidgetTheme {
    static let navy = Color(red: 0.039, green: 0.110, blue: 0.227)
    static let navyDeep = Color(red: 0.016, green: 0.047, blue: 0.102)
    static let gold = Color(red: 0.831, green: 0.686, blue: 0.337)
    static let goldBright = Color(red: 0.949, green: 0.839, blue: 0.541)
    static let gain = Color(red: 0.180, green: 0.620, blue: 0.420)
    static let loss = Color(red: 0.820, green: 0.275, blue: 0.275)
}

struct BalanceWidgetView: View {
    let snapshot: WidgetSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Southern Cross")
                .font(.system(size: 12, weight: .semibold, design: .serif))
                .foregroundColor(WidgetTheme.goldBright)
            Spacer()
            Text(snapshot.accountName)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(.white.opacity(0.7))
            Text(WidgetFormat.money(snapshot.balance))
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundColor(.white)
                .minimumScaleFactor(0.6)
                .lineLimit(1)
            Text("··\(snapshot.accountLast4)")
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(WidgetTheme.gold)
        }
        .padding(14)
        .widgetBackground()
    }
}

struct OverviewWidgetView: View {
    let snapshot: WidgetSnapshot

    var body: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Everyday")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.white.opacity(0.7))
                Text(WidgetFormat.money(snapshot.balance))
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                ForEach(snapshot.transactions.prefix(3)) { entry in
                    HStack {
                        Text(entry.merchant)
                            .lineLimit(1)
                        Spacer()
                        Text(WidgetFormat.money(entry.amount))
                    }
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(.white.opacity(0.86))
                }
            }
            if let goal = snapshot.topGoal {
                VStack(spacing: 6) {
                    ZStack {
                        Circle().stroke(Color.white.opacity(0.15), lineWidth: 7)
                        Circle()
                            .trim(from: 0, to: goal.progress)
                            .stroke(WidgetTheme.gold, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        Text(goal.emoji)
                            .font(.system(size: 16))
                    }
                    .frame(width: 62, height: 62)
                    Text(goal.name)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(.white)
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                    Text("\(Int((goal.progress * 100).rounded()))%")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(WidgetTheme.goldBright)
                }
                .frame(width: 88)
            }
        }
        .padding(14)
        .widgetBackground()
    }
}

struct WatchlistWidgetView: View {
    let snapshot: WidgetSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Watchlist")
                .font(.system(size: 13, weight: .semibold, design: .serif))
                .foregroundColor(WidgetTheme.goldBright)
            ForEach(snapshot.watchlist.prefix(4)) { quote in
                HStack(spacing: 8) {
                    Text(quote.symbol)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 64, alignment: .leading)
                    Sparkline(values: quote.spark, up: quote.changePct >= 0)
                        .frame(height: 18)
                    Spacer()
                    VStack(alignment: .trailing, spacing: 1) {
                        Text(WidgetFormat.money(quote.price))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.white)
                        Text(WidgetFormat.pct(quote.changePct))
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(quote.changePct >= 0 ? WidgetTheme.gain : WidgetTheme.loss)
                    }
                }
            }
        }
        .padding(14)
        .widgetBackground()
    }
}

struct GoalAccessoryView: View {
    let snapshot: WidgetSnapshot

    var body: some View {
        let progress = snapshot.topGoal?.progress ?? 0
        ZStack {
            Circle().stroke(Color.white.opacity(0.25), lineWidth: 5)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(WidgetTheme.goldBright, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text("\(Int((progress * 100).rounded()))%")
                .font(.system(size: 12, weight: .bold))
        }
        .widgetBackground(accessory: true)
    }
}

struct BalanceAccessoryView: View {
    let snapshot: WidgetSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Southern Cross")
                .font(.system(size: 12, weight: .semibold))
            Text(WidgetFormat.money(snapshot.balance))
                .font(.system(size: 16, weight: .bold, design: .rounded))
            Text(snapshot.accountName)
                .font(.system(size: 11))
        }
        .widgetBackground(accessory: true)
    }
}

struct Sparkline: View {
    let values: [Double]
    let up: Bool

    var body: some View {
        GeometryReader { geo in
            let points = values.isEmpty ? [0, 0] : values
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
            .stroke(up ? WidgetTheme.gain : WidgetTheme.loss, style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
        }
    }
}

private extension View {
    @ViewBuilder
    func widgetBackground(accessory: Bool = false) -> some View {
        if #available(iOSApplicationExtension 17.0, *) {
            containerBackground(for: .widget) {
                widgetFill(accessory: accessory)
            }
        } else {
            background(widgetFill(accessory: accessory))
        }
    }

    @ViewBuilder
    func widgetFill(accessory: Bool) -> some View {
        if accessory {
            Color.clear
        } else {
            LinearGradient(
                colors: [Color(red: 0.086, green: 0.196, blue: 0.365), WidgetTheme.navyDeep],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
}
