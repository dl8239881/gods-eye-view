import SwiftUI
import UIKit

enum SCBTheme {
    static let navy = Color(red: 0.039, green: 0.110, blue: 0.227)
    static let navyDeep = Color(red: 0.016, green: 0.047, blue: 0.102)
    static let navyMid = Color(red: 0.071, green: 0.165, blue: 0.310)
    static let gold = Color(red: 0.831, green: 0.686, blue: 0.337)
    static let goldBright = Color(red: 0.949, green: 0.839, blue: 0.541)
    static let cream = Color(red: 0.973, green: 0.965, blue: 0.933)
    static let gain = Color(red: 0.180, green: 0.620, blue: 0.420)
    static let loss = Color(red: 0.820, green: 0.275, blue: 0.275)
    static let badge = Color(red: 0.890, green: 0.275, blue: 0.275)

    static let ink = adaptive(
        light: UIColor(red: 0.055, green: 0.086, blue: 0.145, alpha: 1),
        dark: UIColor(red: 0.945, green: 0.949, blue: 0.965, alpha: 1)
    )
    static let paper = adaptive(
        light: UIColor(red: 0.953, green: 0.949, blue: 0.933, alpha: 1),
        dark: UIColor(red: 0.027, green: 0.047, blue: 0.086, alpha: 1)
    )
    static let surface = adaptive(
        light: UIColor.white,
        dark: UIColor(red: 0.063, green: 0.098, blue: 0.165, alpha: 1)
    )
    static let elevated = adaptive(
        light: UIColor(red: 0.984, green: 0.980, blue: 0.969, alpha: 1),
        dark: UIColor(red: 0.086, green: 0.125, blue: 0.196, alpha: 1)
    )
    static let hairline = adaptive(
        light: UIColor(red: 0.055, green: 0.086, blue: 0.145, alpha: 0.08),
        dark: UIColor(white: 1, alpha: 0.08)
    )
    static let muted = adaptive(
        light: UIColor(red: 0.055, green: 0.086, blue: 0.145, alpha: 0.50),
        dark: UIColor(red: 0.945, green: 0.949, blue: 0.965, alpha: 0.55)
    )
    static let goldSoft = adaptive(
        light: UIColor(red: 0.831, green: 0.686, blue: 0.337, alpha: 0.16),
        dark: UIColor(red: 0.831, green: 0.686, blue: 0.337, alpha: 0.18)
    )

    static let heroGradient = LinearGradient(
        colors: [
            Color(red: 0.086, green: 0.196, blue: 0.365),
            Color(red: 0.039, green: 0.110, blue: 0.227),
            Color(red: 0.016, green: 0.047, blue: 0.102)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let cardGradient = LinearGradient(
        colors: [
            Color(red: 0.102, green: 0.220, blue: 0.400),
            Color(red: 0.039, green: 0.110, blue: 0.227),
            Color(red: 0.020, green: 0.055, blue: 0.118)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let goldGradient = LinearGradient(
        colors: [goldBright, gold, Color(red: 0.620, green: 0.490, blue: 0.200)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    private static func adaptive(light: UIColor, dark: UIColor) -> Color {
        Color(uiColor: UIColor { trait in
            trait.userInterfaceStyle == .dark ? dark : light
        })
    }
}

enum SCBFormat {
    static let aud: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.currencyCode = "AUD"
        f.currencySymbol = "$"
        f.maximumFractionDigits = 2
        f.minimumFractionDigits = 2
        return f
    }()

    static let audCompact: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.currencyCode = "AUD"
        f.currencySymbol = "$"
        f.maximumFractionDigits = 2
        f.minimumFractionDigits = 2
        return f
    }()

    static func money(_ value: Double, currency: String = "AUD") -> String {
        if currency == "AUD" {
            return aud.string(from: NSNumber(value: value)) ?? String(format: "$%.2f", value)
        }
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.currencyCode = currency
        f.maximumFractionDigits = currency == "USD" && abs(value) < 1 ? 4 : 2
        return f.string(from: NSNumber(value: value)) ?? String(format: "%.2f", value)
    }

    static func signedMoney(_ value: Double) -> String {
        let prefix = value > 0 ? "+" : ""
        return prefix + money(value)
    }

    static func pct(_ value: Double) -> String {
        String(format: "%@%.2f%%", value > 0 ? "+" : "", value)
    }

    static func bsb(_ raw: String) -> String {
        let digits = raw.filter(\.isNumber)
        guard digits.count == 6 else { return raw }
        let i = digits.index(digits.startIndex, offsetBy: 3)
        return "\(digits[..<i])-\(digits[i...])"
    }

    static func account(_ raw: String) -> String {
        let digits = raw.filter(\.isNumber)
        guard digits.count >= 6 else { return raw }
        return String(digits.suffix(4)).padding(toLength: digits.count, withPad: "·", startingAt: 0)
            .replacingOccurrences(of: "·", with: "·")
    }

    static func last4(_ raw: String) -> String {
        String(raw.filter(\.isNumber).suffix(4))
    }

    static let day: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "d MMM"
        return f
    }()

    static let dayTime: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "d MMM, h:mm a"
        return f
    }()

    static let time: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "h:mm a"
        return f
    }()
}

struct SCBMark: View {
    var size: CGFloat = 44
    var ink: Color = SCBTheme.goldBright
    var ring: Color = SCBTheme.gold

    var body: some View {
        ZStack {
            Circle()
                .stroke(ring.opacity(0.9), lineWidth: size * 0.035)
            SouthernCrossShape()
                .fill(ink)
                .padding(size * 0.18)
        }
        .frame(width: size, height: size)
    }
}

struct SouthernCrossShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let stars: [(CGFloat, CGFloat, CGFloat)] = [
            (0.50, 0.12, 0.16),
            (0.18, 0.46, 0.18),
            (0.84, 0.50, 0.15),
            (0.50, 0.88, 0.20),
            (0.64, 0.64, 0.08)
        ]
        for star in stars {
            path.addPath(starPath(
                center: CGPoint(x: rect.minX + rect.width * star.0, y: rect.minY + rect.height * star.1),
                radius: min(rect.width, rect.height) * star.2
            ))
        }
        return path
    }

    private func starPath(center: CGPoint, radius: CGFloat) -> Path {
        var path = Path()
        let points = 4
        for i in 0..<(points * 2) {
            let r = i.isMultiple(of: 2) ? radius : radius * 0.38
            let angle = -CGFloat.pi / 2 + CGFloat(i) * .pi / CGFloat(points)
            let point = CGPoint(x: center.x + r * cos(angle), y: center.y + r * sin(angle))
            if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        path.closeSubpath()
        return path
    }
}

struct GlassCard<Content: View>: View {
    var padding: CGFloat = 16
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(SCBTheme.surface)
                    .shadow(color: Color.black.opacity(0.06), radius: 16, y: 8)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(SCBTheme.hairline, lineWidth: 1)
            )
    }
}
