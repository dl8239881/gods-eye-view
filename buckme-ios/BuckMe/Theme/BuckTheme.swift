import SwiftUI

enum BuckTheme {
    static let lavender = Color(red: 0.925, green: 0.902, blue: 0.973)
    static let lavenderDeep = Color(red: 0.875, green: 0.835, blue: 0.955)
    static let night = lavender
    static let ink = Color.white
    static let panel = Color.white
    static let panelLift = Color(red: 0.965, green: 0.953, blue: 0.992)
    static let purple = Color(red: 0.416, green: 0.169, blue: 0.851) // #6A2BD9
    static let purpleBright = Color(red: 0.482, green: 0.247, blue: 0.949) // #7B3FF2
    static let magenta = purple
    static let pink = purple
    static let teal = purple
    static let gold = purple
    static let cream = Color(red: 0.13, green: 0.11, blue: 0.18)
    static let mute = Color(red: 0.48, green: 0.45, blue: 0.56)
    static let danger = Color(red: 0.89, green: 0.18, blue: 0.20)
    static let success = purple
    static let cardBorder = Color(red: 0.78, green: 0.70, blue: 0.93)
    static let hairline = Color(red: 0.86, green: 0.82, blue: 0.93)

    static let sunset = LinearGradient(
        colors: [purpleBright, purple],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let cardSheen = LinearGradient(
        colors: [
            Color.white.opacity(0.0),
            Color.white.opacity(0.35),
            Color.white.opacity(0.7),
            purpleBright.opacity(0.35),
            Color.white.opacity(0.0)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static func display(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }

    static func body(_ size: CGFloat, weight: Font.Weight = .medium) -> Font {
        .system(size: size, weight: weight, design: .rounded)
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
        formatter.maximumFractionDigits = compact && value.rounded() == value ? 0 : 2
        return formatter.string(from: NSNumber(value: value)) ?? "$0.00"
    }

    static func display(_ value: Double) -> String {
        string(value, compact: value.rounded() == value)
    }

    static func signed(_ value: Double) -> String {
        let abs = string(Swift.abs(value), compact: value.rounded() == value)
        return value >= 0 ? "+\(abs)" : "-\(abs)"
    }

    static func whole(_ value: Double) -> String {
        string(value, compact: true)
    }
}

struct NeonBackground: View {
    var body: some View {
        BuckTheme.lavender.ignoresSafeArea()
    }
}

struct SpeedyBuckMark: View {
    var size: CGFloat = 36
    var color: Color = .white

    var body: some View {
        HStack(spacing: size * 0.06) {
            VStack(alignment: .trailing, spacing: size * 0.07) {
                Capsule().fill(color).frame(width: size * 0.28, height: size * 0.07)
                Capsule().fill(color).frame(width: size * 0.40, height: size * 0.07)
                Capsule().fill(color).frame(width: size * 0.22, height: size * 0.07)
            }
            Text("b")
                .font(.system(size: size * 0.78, weight: .heavy, design: .rounded))
                .foregroundStyle(color)
                .offset(y: -size * 0.02)
        }
        .frame(width: size * 1.15, height: size)
    }
}

struct BuckLogoMark: View {
    var size: CGFloat = 36

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .fill(BuckTheme.purpleBright)
            SpeedyBuckMark(size: size * 0.72, color: .white)
        }
        .frame(width: size, height: size)
    }
}

struct IFruitHeader: View {
    var title: String
    var bar: Color = .white
    var titleColor: Color = BuckTheme.purple
    var chevronColor: Color = BuckTheme.purple
    var onBack: (() -> Void)? = nil

    var body: some View {
        ZStack {
            bar
            HStack {
                if let onBack {
                    Button(action: onBack) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(chevronColor)
                            .padding(8)
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
            }
            Text(title)
                .font(BuckTheme.display(20, weight: .bold))
                .foregroundStyle(titleColor)
        }
        .frame(height: 48)
    }
}

struct PalmIslandArt: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.55, green: 0.82, blue: 0.95),
                            Color(red: 0.98, green: 0.86, blue: 0.55)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            // water
            Ellipse()
                .fill(Color(red: 0.25, green: 0.62, blue: 0.78).opacity(0.55))
                .frame(width: 150, height: 36)
                .offset(y: 28)
            // island
            Ellipse()
                .fill(Color(red: 0.93, green: 0.82, blue: 0.48))
                .frame(width: 92, height: 28)
                .offset(y: 22)
            // palm trunk
            Capsule()
                .fill(Color(red: 0.55, green: 0.36, blue: 0.18))
                .frame(width: 7, height: 42)
                .rotationEffect(.degrees(-8))
                .offset(x: -6, y: 2)
            // fronds
            ForEach([-40.0, -15.0, 12.0, 38.0], id: \.self) { angle in
                Capsule()
                    .fill(Color(red: 0.18, green: 0.62, blue: 0.28))
                    .frame(width: 34, height: 8)
                    .rotationEffect(.degrees(angle))
                    .offset(x: -6, y: -22)
            }
            // cash stacks
            RoundedRectangle(cornerRadius: 2)
                .fill(Color(red: 0.22, green: 0.62, blue: 0.32))
                .frame(width: 22, height: 12)
                .offset(x: 22, y: 16)
            RoundedRectangle(cornerRadius: 2)
                .fill(Color(red: 0.18, green: 0.52, blue: 0.28))
                .frame(width: 18, height: 10)
                .offset(x: 28, y: 10)
            // treasure chest
            RoundedRectangle(cornerRadius: 3)
                .fill(Color(red: 0.62, green: 0.38, blue: 0.16))
                .frame(width: 20, height: 14)
                .offset(x: -28, y: 18)
            Capsule()
                .fill(BuckTheme.purple)
                .frame(width: 8, height: 4)
                .offset(x: -28, y: 16)
        }
        .frame(height: 110)
        .clipped()
    }
}
