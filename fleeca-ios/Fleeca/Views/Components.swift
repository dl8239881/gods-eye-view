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
                    .frame(width: 46, height: 28)
                Circle()
                    .fill(Color.white)
                    .shadow(color: .black.opacity(0.12), radius: 1, y: 1)
                    .frame(width: 24, height: 24)
                    .padding(2)
            }
        }
        .buttonStyle(.plain)
        .opacity(enabled ? 1 : 0.45)
        .animation(.easeInOut(duration: 0.2), value: isOn)
    }
}

struct TransactionRow: View {
    let entry: LedgerEntry

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(iconBackground)
                    .frame(width: 38, height: 38)
                if entry.glyph.count == 1 {
                    Text(entry.glyph)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(iconForeground)
                } else {
                    Image(systemName: entry.glyph)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(iconForeground)
                }
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.title)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(FleecaTheme.ink)
                    .lineLimit(1)
                Text(entry.subtitle)
                    .font(.system(size: 12))
                    .foregroundColor(FleecaTheme.ink.opacity(0.45))
                    .lineLimit(1)
            }
            Spacer()
            Text(FleecaFormat.usd(entry.amount, signed: true))
                .font(.system(size: 15, weight: .semibold).monospacedDigit())
                .foregroundColor(entry.amount > 0 ? FleecaTheme.fleeca : FleecaTheme.ink)
        }
        .padding(.vertical, 10)
    }

    private var iconBackground: Color {
        if entry.kind == .deposit { return FleecaTheme.mintSoft }
        if entry.title == "Sprunk" { return FleecaTheme.sprunk }
        return FleecaTheme.ink.opacity(0.06)
    }

    private var iconForeground: Color {
        if entry.kind == .deposit { return FleecaTheme.fleeca }
        if entry.title == "Sprunk" { return FleecaTheme.sprunkInk }
        return FleecaTheme.ink.opacity(0.7)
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
            VStack(spacing: 6) {
                ZStack {
                    Circle()
                        .fill(Color.white.opacity(0.15))
                        .frame(width: 48, height: 48)
                    Image(systemName: symbol)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                }
                Text(title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.white.opacity(0.85))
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
                .font(.system(size: 16, weight: .semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(enabled ? FleecaTheme.fleeca : FleecaTheme.ink.opacity(0.2))
                .foregroundColor(.white)
                .clipShape(Capsule())
        }
        .disabled(!enabled)
        .buttonStyle(PressScaleStyle())
    }
}
