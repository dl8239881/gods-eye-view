import SwiftUI

struct RollingBalanceText: View {
    let value: Double
    var font: Font = .system(size: 40, weight: .bold, design: .rounded).monospacedDigit()
    var color: Color = .white
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        RollingNumber(value: value)
            .font(font)
            .foregroundColor(color)
            .minimumScaleFactor(0.45)
            .lineLimit(1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.55), value: value)
    }
}

private struct RollingNumber: View, Animatable {
    var value: Double
    var animatableData: Double {
        get { value }
        set { value = newValue }
    }

    var body: some View {
        Text(SCBFormat.money(value))
    }
}

struct SuccessCheck: View {
    @State private var drawn = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Circle()
                .fill(SCBTheme.goldSoft)
                .frame(width: 88, height: 88)
            Image(systemName: "checkmark")
                .font(.system(size: 36, weight: .bold))
                .foregroundColor(SCBTheme.gold)
                .scaleEffect(drawn ? 1 : 0.4)
                .opacity(drawn ? 1 : 0)
        }
        .onAppear {
            if reduceMotion {
                drawn = true
            } else {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.7)) {
                    drawn = true
                }
            }
        }
    }
}

struct MerchantAvatar: View {
    let merchant: String
    let category: TxCategory

    var body: some View {
        ZStack {
            Circle().fill(category.tint.opacity(0.16))
            Image(systemName: category.symbol)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(category.tint)
        }
        .frame(width: 40, height: 40)
    }
}

struct TransactionRow: View {
    let entry: LedgerEntry

    var body: some View {
        HStack(spacing: 12) {
            MerchantAvatar(merchant: entry.merchant, category: entry.category)
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.merchant)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(SCBTheme.ink)
                Text(entry.pending ? "Pending · \(entry.detail)" : entry.detail)
                    .font(.system(size: 12))
                    .foregroundColor(SCBTheme.muted)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(SCBFormat.signedMoney(entry.amount))
                    .font(.system(size: 15, weight: .semibold).monospacedDigit())
                    .foregroundColor(entry.amount >= 0 ? SCBTheme.gain : SCBTheme.ink)
                Text(SCBFormat.day.string(from: entry.date))
                    .font(.system(size: 11))
                    .foregroundColor(SCBTheme.muted)
            }
        }
        .padding(.vertical, 6)
    }
}

struct PINPad: View {
    @Binding var pin: String
    var length: Int
    var onComplete: (String) -> Void

    private let keys = [["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"], ["", "0", "⌫"]]

    var body: some View {
        VStack(spacing: 18) {
            HStack(spacing: 12) {
                ForEach(0..<length, id: \.self) { idx in
                    Circle()
                        .fill(idx < pin.count ? SCBTheme.goldBright : Color.white.opacity(0.38))
                        .frame(width: 12, height: 12)
                }
            }
            ForEach(keys, id: \.self) { row in
                HStack(spacing: 22) {
                    ForEach(row, id: \.self) { key in
                        Button {
                            tap(key)
                        } label: {
                            Text(key)
                                .font(.system(size: 26, weight: .semibold, design: .rounded))
                                .foregroundColor(.white)
                                .frame(width: 72, height: 72)
                                .background(key.isEmpty ? Color.clear : Color.white.opacity(0.08))
                                .clipShape(Circle())
                        }
                        .disabled(key.isEmpty)
                        .buttonStyle(PressScaleStyle())
                    }
                }
            }
        }
    }

    private func tap(_ key: String) {
        SCBHaptics.tap()
        if key == "⌫" {
            if !pin.isEmpty { pin.removeLast() }
            return
        }
        guard pin.count < length else { return }
        pin.append(key)
        if pin.count == length {
            onComplete(pin)
        }
    }
}

struct AmountPad: View {
    @Binding var digits: String

    private let keys = [["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"], [".", "0", "⌫"]]

    var amount: Double {
        Double(digits) ?? 0
    }

    var body: some View {
        VStack(spacing: 12) {
            ForEach(keys, id: \.self) { row in
                HStack(spacing: 18) {
                    ForEach(row, id: \.self) { key in
                        Button {
                            tap(key)
                        } label: {
                            Text(key)
                                .font(.system(size: 24, weight: .semibold, design: .rounded))
                                .foregroundColor(SCBTheme.ink)
                                .frame(maxWidth: .infinity)
                                .frame(height: 52)
                                .background(SCBTheme.elevated)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .buttonStyle(PressScaleStyle())
                    }
                }
            }
        }
    }

    private func tap(_ key: String) {
        SCBHaptics.select()
        if key == "⌫" {
            if !digits.isEmpty { digits.removeLast() }
            return
        }
        if key == "." && digits.contains(".") { return }
        if digits == "0" && key != "." { digits = key; return }
        if digits.contains("."), let frac = digits.split(separator: ".").last, frac.count >= 2, key != "." { return }
        digits.append(key)
    }
}

struct InAppBannerView: View {
    let banner: BankStore.InAppBanner

    var body: some View {
        HStack(spacing: 10) {
            SCBMark(size: 28, ink: SCBTheme.goldBright, ring: SCBTheme.gold)
            VStack(alignment: .leading, spacing: 2) {
                Text(banner.title).font(.system(size: 13, weight: .semibold)).foregroundColor(.white)
                Text(banner.body).font(.system(size: 12)).foregroundColor(.white.opacity(0.82))
            }
            Spacer()
        }
        .padding(12)
        .background(SCBTheme.navy, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(SCBTheme.gold.opacity(0.45), lineWidth: 1))
        .padding(.horizontal, 16)
    }
}
