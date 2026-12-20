import SwiftUI

struct BuckCardSurface<Content: View>: View {
    var highlighted: Bool = false
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(18)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(BuckTheme.panel.opacity(0.92))
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .stroke(
                                highlighted ? BuckTheme.sunset : LinearGradient(colors: [Color.white.opacity(0.12), Color.white.opacity(0.04)], startPoint: .top, endPoint: .bottom),
                                lineWidth: highlighted ? 1.6 : 1
                            )
                    )
            )
            .shadow(color: BuckTheme.purple.opacity(highlighted ? 0.28 : 0.12), radius: 16, y: 8)
    }
}

struct LimitBar: View {
    var progress: Double
    var pending: Bool

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.08))
                Capsule()
                    .fill(pending ? BuckTheme.gold : BuckTheme.teal)
                    .frame(width: max(8, geo.size.width * progress))
                    .shadow(color: (pending ? BuckTheme.gold : BuckTheme.teal).opacity(0.6), radius: 6)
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
            Text(title.uppercased())
                .font(BuckTheme.display(20))
                .tracking(1.2)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(
                    Capsule().fill(enabled ? BuckTheme.sunset : LinearGradient(colors: [Color.white.opacity(0.12)], startPoint: .leading, endPoint: .trailing))
                )
        }
        .disabled(!enabled)
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }
}

struct BuckGhostButton: View {
    var title: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title.uppercased())
                .font(BuckTheme.display(18))
                .tracking(1.1)
                .foregroundStyle(BuckTheme.cream)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(
                    Capsule().stroke(Color.white.opacity(0.18), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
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
                        tap(key)
                    } label: {
                        Text(key)
                            .font(BuckTheme.display(26))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white.opacity(0.06)))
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
        if amountText.replacingOccurrences(of: ".", with: "").count >= 8 { return }
        amountText.append(key)
    }
}

struct ContactAvatar: View {
    var name: String
    var size: CGFloat = 44

    var body: some View {
        ZStack {
            Circle().fill(BuckTheme.sunset)
            Text(initials)
                .font(BuckTheme.display(size * 0.38))
                .foregroundStyle(.white)
        }
        .frame(width: size, height: size)
    }

    private var initials: String {
        let parts = name.split(separator: " ")
        let letters = parts.prefix(2).compactMap { $0.first }
        return String(letters).uppercased()
    }
}

struct ScreenHeader: View {
    var title: String
    var subtitle: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(BuckTheme.display(28))
                .foregroundStyle(BuckTheme.cream)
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
                Circle()
                    .fill(BuckTheme.sunset)
                    .frame(width: 92, height: 92)
                    .scaleEffect(appear ? 1 : 0.4)
                    .shadow(color: BuckTheme.magenta.opacity(0.7), radius: 20)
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
            withAnimation(.spring(response: 0.45, dampingFraction: 0.62)) {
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
                Text("For show only. This is fake money.")
            }
    }
}

extension View {
    func hiddenBalanceEditor() -> some View {
        modifier(HiddenBalanceEditor())
    }
}
