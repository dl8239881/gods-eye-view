import SwiftUI
import UIKit

enum FleecaTheme {
    static let fleeca = Color(red: 0.122, green: 0.545, blue: 0.267)
    static let fleecaBright = Color(red: 0.196, green: 0.690, blue: 0.345)
    static let headerTop = Color(red: 0.157, green: 0.612, blue: 0.298)
    static let vault = Color(red: 0.047, green: 0.345, blue: 0.165)
    static let forest = Color(red: 0.035, green: 0.145, blue: 0.082)
    static let night = Color(red: 0.020, green: 0.055, blue: 0.035)
    static let mint = Color(red: 0.710, green: 0.875, blue: 0.745)
    static let bronze = Color(red: 0.620, green: 0.439, blue: 0.286)
    static let gold = Color(red: 0.812, green: 0.690, blue: 0.455)
    static let sprunk = Color(red: 0.902, green: 0.965, blue: 0.812)
    static let sprunkInk = Color(red: 0.184, green: 0.490, blue: 0.102)
    static let badge = Color(red: 1.0, green: 0.353, blue: 0.310)

    static let ink = adaptive(
        light: UIColor(red: 0.055, green: 0.078, blue: 0.067, alpha: 1),
        dark: UIColor(red: 0.925, green: 0.953, blue: 0.933, alpha: 1)
    )
    static let paper = adaptive(
        light: UIColor(red: 0.953, green: 0.965, blue: 0.949, alpha: 1),
        dark: UIColor(red: 0.035, green: 0.067, blue: 0.047, alpha: 1)
    )
    static let bone = adaptive(
        light: UIColor(red: 0.984, green: 0.988, blue: 0.976, alpha: 1),
        dark: UIColor(red: 0.055, green: 0.098, blue: 0.071, alpha: 1)
    )
    static let surface = adaptive(
        light: UIColor.white,
        dark: UIColor(red: 0.078, green: 0.129, blue: 0.094, alpha: 1)
    )
    static let mintSoft = adaptive(
        light: UIColor(red: 0.886, green: 0.945, blue: 0.902, alpha: 1),
        dark: UIColor(red: 0.102, green: 0.220, blue: 0.145, alpha: 1)
    )
    static let hairline = adaptive(
        light: UIColor(red: 0.055, green: 0.078, blue: 0.067, alpha: 0.08),
        dark: UIColor(white: 1, alpha: 0.08)
    )
    static let muted = adaptive(
        light: UIColor(red: 0.055, green: 0.078, blue: 0.067, alpha: 0.48),
        dark: UIColor(red: 0.925, green: 0.953, blue: 0.933, alpha: 0.52)
    )

    static let cardGradient = LinearGradient(
        colors: [
            Color(red: 0.196, green: 0.655, blue: 0.322),
            Color(red: 0.102, green: 0.455, blue: 0.216),
            Color(red: 0.035, green: 0.196, blue: 0.102)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let headerGradient = LinearGradient(
        colors: [
            Color(red: 0.176, green: 0.635, blue: 0.314),
            Color(red: 0.078, green: 0.400, blue: 0.196),
            Color(red: 0.035, green: 0.196, blue: 0.102)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let heroGradient = LinearGradient(
        colors: [
            Color(red: 0.145, green: 0.580, blue: 0.286),
            Color(red: 0.067, green: 0.345, blue: 0.169),
            Color(red: 0.027, green: 0.157, blue: 0.086)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    private static func adaptive(light: UIColor, dark: UIColor) -> Color {
        Color(uiColor: UIColor { trait in
            trait.userInterfaceStyle == .dark ? dark : light
        })
    }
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

struct FleecaGlyph: View {
    var color: Color = .white

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let radius = min(w, h) * 0.12
            Path { path in
                path.addRoundedRect(
                    in: CGRect(x: 0, y: 0, width: w * 0.30, height: h),
                    cornerSize: CGSize(width: radius, height: radius)
                )
                path.addRoundedRect(
                    in: CGRect(x: 0, y: 0, width: w, height: h * 0.26),
                    cornerSize: CGSize(width: radius, height: radius)
                )
                path.addRoundedRect(
                    in: CGRect(x: 0, y: h * 0.40, width: w * 0.74, height: h * 0.24),
                    cornerSize: CGSize(width: radius, height: radius)
                )
            }
            .fill(color)
        }
    }
}

struct FleecaWordmark: View {
    var color: Color = .white
    var size: CGFloat = 22
    var showsMark: Bool = false

    var body: some View {
        HStack(spacing: size * 0.38) {
            if showsMark {
                FleecaMark(size: size * 1.28, fill: color.opacity(0.16), ink: color, ring: color.opacity(0.7))
            }
            Text("FLEECA")
                .font(.system(size: size, weight: .heavy, design: .rounded))
                .tracking(size * 0.14)
                .foregroundColor(color)
        }
        .accessibilityLabel("Fleeca")
    }
}

struct FleecaMark: View {
    var size: CGFloat = 36
    var fill: Color = FleecaTheme.fleeca
    var ink: Color = .white
    var ring: Color = FleecaTheme.mint

    var body: some View {
        ZStack {
            Circle()
                .fill(fill)
            Circle()
                .stroke(ring.opacity(0.9), lineWidth: max(1.2, size * 0.055))
                .padding(size * 0.08)
            FleecaGlyph(color: ink)
                .frame(width: size * 0.34, height: size * 0.40)
        }
        .frame(width: size, height: size)
    }
}
