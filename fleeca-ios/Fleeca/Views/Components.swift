import SwiftUI

struct FleecaToggle: View {
    @Binding var isOn: Bool
    var enabled: Bool = true

    var body: some View {
        Button {
            guard enabled else { return }
            FleecaHaptics.select()
            isOn.toggle()
        } label: {
            ZStack(alignment: isOn ? .trailing : .leading) {
                Capsule()
                    .fill(isOn ? FleecaTheme.fleeca : FleecaTheme.ink.opacity(0.15))
                    .frame(width: 48, height: 30)
                Circle()
                    .fill(Color.white)
                    .shadow(color: .black.opacity(0.14), radius: 1.5, y: 1)
                    .frame(width: 26, height: 26)
                    .padding(2)
            }
        }
        .buttonStyle(.plain)
        .opacity(enabled ? 1 : 0.45)
        .animation(.easeInOut(duration: 0.2), value: isOn)
    }
}

struct MerchantAvatar: View {
    let entry: LedgerEntry

    var body: some View {
        ZStack {
            Circle()
                .fill(style.background)
                .frame(width: 44, height: 44)
            if entry.glyph.count == 1 {
                Text(entry.glyph)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(style.foreground)
            } else {
                Image(systemName: entry.glyph)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(style.foreground)
            }
        }
    }

    private var style: (background: Color, foreground: Color) {
        switch entry.kind {
        case .deposit:
            return (FleecaTheme.mintSoft, FleecaTheme.fleeca)
        case .fee:
            return (FleecaTheme.gold.opacity(0.22), FleecaTheme.bronze)
        case .transfer, .request:
            return (Color(red: 0.78, green: 0.86, blue: 0.96).opacity(0.55), Color(red: 0.18, green: 0.38, blue: 0.62))
        case .purchase:
            if entry.title == "Sprunk" {
                return (FleecaTheme.sprunk, FleecaTheme.sprunkInk)
            }
            if entry.title == "Bean Machine" {
                return (Color(red: 0.93, green: 0.86, blue: 0.76), Color(red: 0.42, green: 0.27, blue: 0.16))
            }
            return (FleecaTheme.ink.opacity(0.07), FleecaTheme.ink.opacity(0.72))
        }
    }
}

struct TransactionRow: View {
    let entry: LedgerEntry

    var body: some View {
        HStack(spacing: 12) {
            MerchantAvatar(entry: entry)
            VStack(alignment: .leading, spacing: 3) {
                Text(entry.title)
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundColor(FleecaTheme.ink)
                    .lineLimit(1)
                Text(placeLine)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(FleecaTheme.muted)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 3) {
                Text(FleecaFormat.usd(entry.amount, signed: true))
                    .font(.system(size: 16, weight: .semibold, design: .rounded).monospacedDigit())
                    .foregroundColor(entry.amount > 0 ? FleecaTheme.fleeca : FleecaTheme.ink)
                Text(FleecaFormat.dayLabel(entry.date))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(FleecaTheme.muted)
            }
        }
        .padding(.vertical, 11)
    }

    private var placeLine: String {
        if let range = entry.subtitle.range(of: " · ") {
            return String(entry.subtitle[..<range.lowerBound])
        }
        return entry.subtitle
    }
}

struct CircleAction: View {
    let title: String
    let symbol: String
    let action: () -> Void

    var body: some View {
        Button {
            FleecaHaptics.tap()
            action()
        } label: {
            VStack(spacing: 8) {
                ZStack {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(FleecaTheme.surface)
                        .shadow(color: Color.black.opacity(0.06), radius: 10, y: 4)
                        .frame(width: 58, height: 58)
                    Image(systemName: symbol)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(FleecaTheme.fleeca)
                }
                Text(title)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundColor(FleecaTheme.ink.opacity(0.78))
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(PressScaleStyle())
    }
}

struct SheetChrome<Content: View>: View {
    let title: String
    var onClose: () -> Void
    @ViewBuilder var content: Content

    var body: some View {
        NavigationView {
            content
                .background(FleecaTheme.paper.ignoresSafeArea())
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close", action: onClose)
                            .foregroundColor(FleecaTheme.fleeca)
                    }
                }
        }
        .navigationViewStyle(.stack)
    }
}

struct PrimaryButton: View {
    let title: String
    var enabled: Bool = true
    let action: () -> Void

    var body: some View {
        Button {
            FleecaHaptics.press()
            action()
        } label: {
            Text(title)
                .font(.system(size: 17, weight: .semibold, design: .rounded))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(enabled ? FleecaTheme.fleeca : FleecaTheme.ink.opacity(0.18))
                .foregroundColor(.white)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .disabled(!enabled)
        .buttonStyle(PressScaleStyle())
    }
}

struct AmountKeypad: View {
    @Binding var text: String

    private let keys = [
        ["1", "2", "3"],
        ["4", "5", "6"],
        ["7", "8", "9"],
        [".", "0", "⌫"]
    ]

    var body: some View {
        VStack(spacing: 10) {
            ForEach(keys, id: \.self) { row in
                HStack(spacing: 10) {
                    ForEach(row, id: \.self) { key in
                        Button {
                            tap(key)
                        } label: {
                            Text(key)
                                .font(.system(size: 24, weight: .semibold, design: .rounded))
                                .foregroundColor(FleecaTheme.ink)
                                .frame(maxWidth: .infinity)
                                .frame(height: 54)
                                .background(FleecaTheme.surface)
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .buttonStyle(PressScaleStyle())
                    }
                }
            }
        }
    }

    private func tap(_ key: String) {
        FleecaHaptics.tap()
        if key == "⌫" {
            if !text.isEmpty { text.removeLast() }
            if text.isEmpty { text = "0" }
            return
        }
        if key == "." {
            if text.contains(".") { return }
            text = (text.isEmpty ? "0" : text) + "."
            return
        }
        if text == "0" {
            text = key
            return
        }
        if let dot = text.firstIndex(of: ".") {
            let decimals = text[text.index(after: dot)...]
            if decimals.count >= 2 { return }
        }
        if text.replacingOccurrences(of: ".", with: "").count >= 8 { return }
        text += key
    }
}

struct SurfaceCard<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(16)
            .background(FleecaTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .shadow(color: Color.black.opacity(0.05), radius: 16, y: 8)
    }
}
