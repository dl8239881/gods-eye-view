import SwiftUI

struct BuckCardSurface<Content: View>: View {
    var highlighted: Bool = false
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.white)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(highlighted ? BuckTheme.purple.opacity(0.55) : BuckTheme.cardBorder, lineWidth: highlighted ? 1.6 : 1)
                    )
            )
            .shadow(color: BuckTheme.purple.opacity(0.06), radius: 8, y: 3)
    }
}

struct LimitBar: View {
    var progress: Double
    var pending: Bool

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(BuckTheme.lavenderDeep)
                Capsule()
                    .fill(BuckTheme.purple)
                    .frame(width: max(8, geo.size.width * progress))
                    .animation(BuckMotion.spring, value: progress)
            }
        }
        .frame(height: 8)
    }
}

struct BuckPrimaryButton: View {
    var title: String
    var enabled: Bool = true
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(BuckTheme.display(18, weight: .bold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(enabled ? BuckTheme.purple : BuckTheme.lavenderDeep)
                )
        }
        .disabled(!enabled)
        .buttonStyle(PressScaleStyle())
        .simultaneousGesture(TapGesture().onEnded { BuckHaptics.press() })
        .accessibilityLabel(title)
    }
}

struct BuckGhostButton: View {
    var title: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(BuckTheme.display(18, weight: .semibold))
                .foregroundStyle(BuckTheme.cream)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color(red: 0.90, green: 0.90, blue: 0.92))
                )
        }
        .buttonStyle(PressScaleStyle())
        .simultaneousGesture(TapGesture().onEnded { BuckHaptics.tap() })
    }
}

struct AmountPad: View {
    @Binding var amountText: String

    var body: some View {
        VStack(spacing: 10) {
            Text(displayAmount)
                .font(BuckTheme.display(52))
                .foregroundStyle(BuckTheme.cream)
                .minimumScaleFactor(0.5)
                .lineLimit(1)
                .accessibilityIdentifier("amount-display")

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                ForEach(["1", "2", "3", "4", "5", "6", "7", "8", "9", ".", "0", "⌫"], id: \.self) { key in
                    Button {
                        BuckHaptics.tap()
                        tap(key)
                    } label: {
                        Text(key)
                            .font(BuckTheme.display(26))
                            .foregroundStyle(BuckTheme.purple)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(BuckTheme.lavender))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(key == "⌫" ? "Delete" : key)
                }
            }
        }
    }

    private var displayAmount: String {
        if amountText.isEmpty { return "$0" }
        if amountText.hasSuffix(".") { return "$\(amountText)" }
        if let value = Double(amountText) {
            return MoneyFormat.string(value)
        }
        return "$\(amountText)"
    }

    private func tap(_ key: String) {
        if key == "⌫" {
            if !amountText.isEmpty { amountText.removeLast() }
            return
        }
        if key == "." {
            if amountText.contains(".") { return }
            amountText = amountText.isEmpty ? "0." : amountText + "."
            return
        }
        if amountText == "0" { amountText = key; return }
        if let dot = amountText.firstIndex(of: ".") {
            let decimals = amountText[amountText.index(after: dot)...]
            if decimals.count >= 2 { return }
        }
        if amountText.replacingOccurrences(of: ".", with: "").count >= 15 { return }
        amountText.append(key)
    }
}

struct ContactAvatar: View {
    var name: String
    var size: CGFloat = 44
    var symbol: String? = nil
    var palette: Int = 0

    var body: some View {
        ZStack {
            Circle().fill(gradient)
            if let symbol {
                Image(systemName: symbol)
                    .font(.system(size: size * 0.38, weight: .bold))
                    .foregroundStyle(.white)
            } else {
                Text(initials)
                    .font(BuckTheme.display(size * 0.36))
                    .foregroundStyle(.white)
            }
        }
        .frame(width: size, height: size)
        .overlay(Circle().stroke(Color.white.opacity(0.18), lineWidth: 1))
    }

    private var initials: String {
        let cleaned = name.replacingOccurrences(of: "'", with: "")
        let parts = cleaned.split(separator: " ")
        let letters = parts.prefix(2).compactMap { $0.first }
        return String(letters).uppercased()
    }

    private var gradient: LinearGradient {
        let palettes: [[Color]] = [
            [BuckTheme.magenta, BuckTheme.purple],
            [BuckTheme.teal, Color(red: 0.12, green: 0.42, blue: 0.72)],
            [BuckTheme.gold, BuckTheme.magenta],
            [Color(red: 0.98, green: 0.42, blue: 0.28), BuckTheme.purple],
            [Color(red: 0.42, green: 0.28, blue: 0.98), BuckTheme.teal],
            [BuckTheme.pink, Color(red: 0.22, green: 0.08, blue: 0.42)],
            [Color(red: 0.18, green: 0.78, blue: 0.52), BuckTheme.teal],
            [BuckTheme.purple, BuckTheme.gold]
        ]
        let colors = palettes[abs(palette) % palettes.count]
        return LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

extension ContactAvatar {
    init(contact: Contact, size: CGFloat = 44) {
        self.init(name: contact.name, size: size, symbol: contact.symbol, palette: contact.palette)
    }
}

struct ScreenHeader: View {
    var title: String
    var subtitle: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(BuckTheme.display(28, weight: .bold))
                .foregroundStyle(BuckTheme.purple)
            if let subtitle {
                Text(subtitle)
                    .font(BuckTheme.body(14))
                    .foregroundStyle(BuckTheme.mute)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct SuccessBurst: View {
    var title: String
    var detail: String
    @State private var appear = false

    var body: some View {
        VStack(spacing: 16) {
            ZStack {
                ConfettiBurst()
                Circle()
                    .fill(BuckTheme.sunset)
                    .frame(width: 92, height: 92)
                    .scaleEffect(appear ? 1 : 0.4)
                    .shadow(color: BuckTheme.purple.opacity(0.45), radius: 20)
                Image(systemName: "checkmark")
                    .font(.system(size: 36, weight: .black))
                    .foregroundStyle(.white)
                    .scaleEffect(appear ? 1 : 0.2)
            }
            Text(title.uppercased())
                .font(BuckTheme.display(28))
                .foregroundStyle(BuckTheme.cream)
            Text(detail)
                .font(BuckTheme.body(15))
                .foregroundStyle(BuckTheme.mute)
                .multilineTextAlignment(.center)
        }
        .padding(28)
        .onAppear {
            BuckHaptics.success()
            withAnimation(BuckMotion.spring) {
                appear = true
            }
        }
    }
}

struct HiddenBalanceEditor: ViewModifier {
    @EnvironmentObject private var store: BuckStore
    @State private var show = false
    @State private var draft = ""

    func body(content: Content) -> some View {
        content
            .onLongPressGesture(minimumDuration: 0.7) {
                BuckHaptics.press()
                draft = String(format: "%.2f", store.checkingBalance)
                show = true
            }
            .alert("Set checking balance", isPresented: $show) {
                TextField("Amount", text: $draft)
                    .keyboardType(.decimalPad)
                Button("Save") {
                    if let value = Double(draft.replacingOccurrences(of: ",", with: "")) {
                        store.setCheckingBalance(value)
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Enter a new Checking balance.")
            }
    }
}

extension View {
    func hiddenBalanceEditor() -> some View {
        modifier(HiddenBalanceEditor())
    }
}
