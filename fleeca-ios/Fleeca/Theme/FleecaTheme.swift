import SwiftUI

enum FleecaTheme {
    static let fleeca = Color(red: 0.149, green: 0.561, blue: 0.227)
    static let fleecaBright = Color(red: 0.204, green: 0.690, blue: 0.298)
    static let headerTop = Color(red: 0.169, green: 0.612, blue: 0.267)
    static let vault = Color(red: 0.059, green: 0.388, blue: 0.169)
    static let forest = Color(red: 0.043, green: 0.165, blue: 0.094)
    static let night = Color(red: 0.024, green: 0.059, blue: 0.039)
    static let ink = Color(red: 0.055, green: 0.071, blue: 0.063)
    static let paper = Color(red: 0.957, green: 0.965, blue: 0.945)
    static let bone = Color(red: 0.984, green: 0.988, blue: 0.976)
    static let mint = Color(red: 0.659, green: 0.847, blue: 0.725)
    static let mintSoft = Color(red: 0.894, green: 0.949, blue: 0.910)
    static let bronze = Color(red: 0.620, green: 0.439, blue: 0.286)
    static let gold = Color(red: 0.788, green: 0.663, blue: 0.420)
    static let sprunk = Color(red: 0.902, green: 0.965, blue: 0.812)
    static let sprunkInk = Color(red: 0.184, green: 0.490, blue: 0.102)
    static let badge = Color(red: 1.0, green: 0.353, blue: 0.310)

    static let cardGradient = LinearGradient(
        colors: [
            Color(red: 0.184, green: 0.639, blue: 0.278),
            Color(red: 0.114, green: 0.478, blue: 0.208),
            Color(red: 0.043, green: 0.239, blue: 0.122)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let headerGradient = LinearGradient(
        colors: [headerTop, vault],
        startPoint: .top,
        endPoint: .bottom
    )
}

enum FleecaFormat {
    static let money: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        formatter.maximumFractionDigits = 2
        formatter.minimumFractionDigits = 2
        return formatter
    }()

    static func usd(_ value: Double, signed: Bool = false) -> String {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 2
        formatter.maximumFractionDigits = 2
        formatter.groupingSeparator = ","
        formatter.usesGroupingSeparator = true
        let magnitude = abs(value)
        if magnitude >= 1_000_000_000_000 {
            let compact = magnitude / 1_000_000_000_000
            let number = String(format: "%.2fT", compact)
            return signedPrefix(value, signed: signed) + "$\(number)"
        }
        let number = formatter.string(from: NSNumber(value: magnitude)) ?? String(format: "%.2f", magnitude)
        let formatted = "$\(number)"
        if signed {
            if value > 0 { return "+\(formatted)" }
            if value < 0 { return "-\(formatted)" }
        } else if value < 0 {
            return "-\(formatted)"
        }
        return formatted
    }

    private static func signedPrefix(_ value: Double, signed: Bool) -> String {
        if signed {
            if value > 0 { return "+" }
            if value < 0 { return "-" }
        } else if value < 0 {
            return "-"
        }
        return ""
    }

    static func dayLabel(_ date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) {
            let formatter = DateFormatter()
            formatter.dateFormat = "H:mm"
            return formatter.string(from: date)
        }
        if calendar.isDateInYesterday(date) {
            return "Yesterday"
        }
        let formatter = DateFormatter()
        formatter.dateFormat = "d MMM"
        return formatter.string(from: date)
    }
}

struct FleecaWordmark: View {
    var color: Color = .white
    var size: CGFloat = 22

    var body: some View {
        HStack(spacing: size * 0.04) {
            Text("FL")
            Text("EE")
                .foregroundColor(color.opacity(0.92))
            Text("CA")
        }
        .font(.system(size: size, weight: .heavy, design: .default))
        .tracking(size * 0.08)
        .foregroundColor(color)
        .accessibilityLabel("Fleeca")
    }
}

struct FleecaMark: View {
    var size: CGFloat = 36
    var fill: Color = FleecaTheme.fleeca
    var ink: Color = .white

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.22, style: .continuous)
                .fill(fill)
            Text("EE")
                .font(.system(size: size * 0.42, weight: .black))
                .tracking(-0.5)
                .foregroundColor(ink)
        }
        .frame(width: size, height: size)
    }
}
