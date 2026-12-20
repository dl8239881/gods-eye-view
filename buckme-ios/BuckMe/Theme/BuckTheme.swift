import SwiftUI

enum BuckTheme {
    static let night = Color(red: 0.05, green: 0.02, blue: 0.09)
    static let ink = Color(red: 0.09, green: 0.04, blue: 0.16)
    static let panel = Color(red: 0.13, green: 0.06, blue: 0.22)
    static let panelLift = Color(red: 0.18, green: 0.08, blue: 0.30)
    static let purple = Color(red: 0.72, green: 0.22, blue: 0.95)
    static let magenta = Color(red: 0.98, green: 0.22, blue: 0.68)
    static let pink = Color(red: 1.00, green: 0.38, blue: 0.72)
    static let teal = Color(red: 0.18, green: 0.92, blue: 0.84)
    static let gold = Color(red: 0.98, green: 0.78, blue: 0.28)
    static let cream = Color(red: 0.98, green: 0.94, blue: 0.90)
    static let mute = Color.white.opacity(0.62)
    static let danger = Color(red: 1.00, green: 0.38, blue: 0.42)
    static let success = Color(red: 0.32, green: 0.92, blue: 0.62)

    static let sunset = LinearGradient(
        colors: [magenta, purple, Color(red: 0.28, green: 0.12, blue: 0.62), teal.opacity(0.85)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let cardSheen = LinearGradient(
        colors: [
            Color.white.opacity(0.0),
            teal.opacity(0.55),
            Color.white.opacity(0.75),
            magenta.opacity(0.55),
            gold.opacity(0.35),
            Color.white.opacity(0.0)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static func display(_ size: CGFloat, weight: Font.Weight = .heavy) -> Font {
        let name: String
        switch weight {
        case .bold, .heavy, .black:
            name = "AvenirNextCondensed-Heavy"
        case .semibold:
            name = "AvenirNextCondensed-DemiBold"
        case .medium:
            name = "AvenirNextCondensed-Medium"
        default:
            name = "AvenirNextCondensed-Bold"
        }
        return Font.custom(name, size: size)
    }

    static func body(_ size: CGFloat, weight: Font.Weight = .medium) -> Font {
        let name = weight == .bold || weight == .semibold
            ? "AvenirNext-DemiBold"
            : "AvenirNext-Medium"
        return Font.custom(name, size: size)
    }
}

enum MoneyFormat {
    static let currency: NumberFormatter = {
        let f = NumberFormatter()
        f.locale = Locale(identifier: "en_US")
        f.numberStyle = .currency
        f.currencyCode = "USD"
        f.maximumFractionDigits = 2
        f.minimumFractionDigits = 2
        return f
    }()

    static let compact: NumberFormatter = {
        let f = NumberFormatter()
        f.locale = Locale(identifier: "en_US")
        f.numberStyle = .currency
        f.currencyCode = "USD"
        f.maximumFractionDigits = 0
        f.minimumFractionDigits = 0
        return f
    }()

    static func string(_ value: Double, compact: Bool = false) -> String {
        let formatter = compact && value.rounded() == value ? Self.compact : currency
        return formatter.string(from: NSNumber(value: value)) ?? "$0.00"
    }

    static func signed(_ value: Double) -> String {
        let abs = string(Swift.abs(value))
        return value >= 0 ? "+\(abs)" : "-\(abs)"
    }
}

struct NeonBackground: View {
    var body: some View {
        ZStack {
            BuckTheme.night
            RadialGradient(
                colors: [BuckTheme.purple.opacity(0.38), .clear],
                center: .topTrailing,
                startRadius: 20,
                endRadius: 420
            )
            RadialGradient(
                colors: [BuckTheme.magenta.opacity(0.22), .clear],
                center: .bottomLeading,
                startRadius: 10,
                endRadius: 380
            )
            RadialGradient(
                colors: [BuckTheme.teal.opacity(0.12), .clear],
                center: .center,
                startRadius: 40,
                endRadius: 500
            )
        }
        .ignoresSafeArea()
    }
}

struct BuckLogoMark: View {
    var size: CGFloat = 36

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .fill(BuckTheme.sunset)
            Text("b")
                .font(BuckTheme.display(size * 0.72))
                .foregroundStyle(.white)
                .offset(y: -size * 0.04)
        }
        .frame(width: size, height: size)
        .shadow(color: BuckTheme.magenta.opacity(0.55), radius: 8, y: 2)
    }
}
