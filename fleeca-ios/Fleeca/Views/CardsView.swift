import SwiftUI

struct CardsView: View {
    @EnvironmentObject private var store: FleecaStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var tilt = TiltMonitor()
    @State private var flipped = false
    @State private var showBack = ProcessInfo.processInfo.arguments.contains("cardBack")
    @State private var frost: CGFloat = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Text("Cards")
                        .font(.system(size: 32, weight: .heavy, design: .rounded))
                        .foregroundColor(FleecaTheme.ink)
                    Spacer()
                    Text("+ Add card")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundColor(FleecaTheme.fleeca)
                }

                FleecaDebitCard(
                    last4: store.accountLast4,
                    holder: store.holderName,
                    frozen: store.cardFrozen,
                    frost: frost,
                    flipped: flipped || showBack,
                    pitch: tilt.pitch,
                    roll: tilt.roll
                )
                .onTapGesture {
                    FleecaHaptics.tap()
                    withAnimation(reduceMotion ? nil : .spring(response: 0.55, dampingFraction: 0.82)) {
                        flipped.toggle()
                        showBack = false
                    }
                }
                .padding(.top, 4)

                Text("Tap the card to flip. Tilt the phone for the sheen.")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(FleecaTheme.muted)

                VStack(spacing: 0) {
                    toggleRow("Freeze card", isOn: Binding(
                        get: { store.cardFrozen },
                        set: { newValue in
                            if newValue {
                                store.freezeCard()
                            } else {
                                store.requestUnfreeze()
                            }
                        }
                    ))
                    Divider()
                    toggleRow("Contactless", isOn: $store.contactless)
                    Divider()
                    toggleRow("Online payments", isOn: $store.onlinePayments)
                    Divider()
                    Button {
                        FleecaHaptics.tap()
                        store.presentedSheet = .spendingLimit
                    } label: {
                        infoRow("Spending limit", store.spendingLimitLabel)
                    }
                    .buttonStyle(.plain)
                    Divider()
                    Button {
                        store.replaceCard()
                    } label: {
                        infoRow("Replacement", "$25.00")
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 16)
                .background(FleecaTheme.surface)
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .shadow(color: Color.black.opacity(0.04), radius: 14, y: 6)
                .onChange(of: store.contactless) { _ in store.persist() }
                .onChange(of: store.onlinePayments) { _ in store.persist() }

                if store.freezeBannerVisible || store.cardFrozen {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Card frozen.")
                            .font(.system(size: 15, weight: .semibold))
                        Text("A freeze fee of $1.50 has been applied. Unfreeze here. The thaw is $2.50.")
                            .font(.system(size: 13))
                            .foregroundColor(FleecaTheme.vault.opacity(0.8))
                        Button {
                            store.requestUnfreeze()
                        } label: {
                            Text("Unfreeze card")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(FleecaTheme.fleeca)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(PressScaleStyle())
                    }
                    .foregroundColor(FleecaTheme.vault)
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(FleecaTheme.mintSoft)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .padding(20)
            .padding(.bottom, 72)
        }
        .background(FleecaTheme.paper.ignoresSafeArea())
        .onAppear {
            tilt.start()
            frost = store.cardFrozen ? 1 : 0
        }
        .onDisappear { tilt.stop() }
        .onChange(of: store.cardFrozen) { frozen in
            if reduceMotion {
                frost = frozen ? 1 : 0
            } else {
                withAnimation(.easeInOut(duration: frozen ? 0.7 : 0.85)) {
                    frost = frozen ? 1 : 0
                }
            }
        }
    }

    private func toggleRow(_ title: String, isOn: Binding<Bool>, enabled: Bool = true) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(FleecaTheme.ink)
            Spacer()
            FleecaToggle(isOn: isOn, enabled: enabled)
        }
        .padding(.vertical, 12)
    }

    private func infoRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(FleecaTheme.ink)
            Spacer()
            Text(value)
                .font(.system(size: 15).monospacedDigit())
                .foregroundColor(FleecaTheme.ink.opacity(0.55))
        }
        .padding(.vertical, 14)
    }
}

struct SpendingLimitView: View {
    @EnvironmentObject private var store: FleecaStore
    @State private var enabled = false
    @State private var amountText = "500"

    var body: some View {
        SheetChrome(title: "Spending limit", onClose: { store.presentedSheet = nil }) {
            VStack(alignment: .leading, spacing: 16) {
                Toggle("Daily limit", isOn: $enabled)
                    .tint(FleecaTheme.fleeca)
                if enabled {
                    TextField("Amount", text: $amountText)
                        .keyboardType(.decimalPad)
                        .font(.system(size: 28, weight: .bold).monospacedDigit())
                        .padding()
                        .background(FleecaTheme.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                } else {
                    Text("Unlimited")
                        .font(.system(size: 28, weight: .heavy))
                        .foregroundColor(FleecaTheme.fleeca)
                }
                Text("Turn the limit off for unlimited spending.")
                    .font(.system(size: 13))
                    .foregroundColor(FleecaTheme.ink.opacity(0.5))
                PrimaryButton(title: "Save") {
                    store.spendingLimitEnabled = enabled
                    if let value = Double(amountText.replacingOccurrences(of: ",", with: "")), value > 0 {
                        store.spendingLimit = value
                    }
                    store.persist()
                    store.presentedSheet = nil
                }
                Spacer()
            }
            .padding(20)
            .onAppear {
                enabled = store.spendingLimitEnabled
                amountText = String(format: "%.0f", store.spendingLimit)
            }
        }
    }
}

struct FleecaDebitCard: View {
    let last4: String
    let holder: String
    let frozen: Bool
    var frost: CGFloat = 0
    let flipped: Bool
    let pitch: Double
    let roll: Double

    var body: some View {
        ZStack {
            front
                .opacity(flipped ? 0 : 1)
            back
                .opacity(flipped ? 1 : 0)
                .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
        }
        .rotation3DEffect(.degrees(flipped ? 180 : 0), axis: (x: 0, y: 1, z: 0))
        .rotation3DEffect(.degrees(roll * 12), axis: (x: 0, y: 1, z: 0))
        .rotation3DEffect(.degrees(-pitch * 9), axis: (x: 1, y: 0, z: 0))
        .shadow(color: Color(red: 0.02, green: 0.16, blue: 0.07).opacity(0.38), radius: 22, y: 14)
    }

    private var front: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(FleecaTheme.cardGradient)
            sheen
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    HStack(spacing: 8) {
                        FleecaMark(size: 26, fill: Color.white.opacity(0.16), ink: .white, ring: Color.white.opacity(0.7))
                        FleecaWordmark(color: .white, size: 16)
                    }
                    Spacer()
                    Text("DEBIT")
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .tracking(2.4)
                        .foregroundColor(.white.opacity(0.8))
                }
                chip
                    .padding(.top, 22)
                Spacer()
                HStack(alignment: .bottom) {
                    Text("•••• \(last4)")
                        .font(.system(size: 16, weight: .medium).monospacedDigit())
                        .tracking(2.2)
                    Spacer()
                    Text("EST. 1899")
                        .font(.system(size: 11, weight: .semibold))
                        .tracking(1.6)
                        .foregroundColor(.white.opacity(0.75))
                }
            }
            .foregroundColor(.white)
            .padding(18)

            frostOverlay
        }
        .frame(height: 210)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var frostOverlay: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white.opacity(0.18 + 0.32 * frost))
                .mask(
                    LinearGradient(
                        colors: [.white, .white.opacity(0.2), .clear],
                        startPoint: .topLeading,
                        endPoint: UnitPoint(x: 0.2 + 0.9 * frost, y: 0.2 + 0.9 * frost)
                    )
                )
            if frost > 0.15 {
                HStack(spacing: 6) {
                    Image(systemName: "snowflake")
                    Text("Frozen")
                        .font(.system(size: 14, weight: .semibold))
                }
                .foregroundColor(FleecaTheme.vault)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(Color.white.opacity(0.92))
                .clipShape(Capsule())
                .opacity(Double(frost))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .allowsHitTesting(false)
    }

    private var back: some View {
        ZStack(alignment: .top) {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(FleecaTheme.cardGradient)
            VStack(spacing: 14) {
                Rectangle()
                    .fill(Color.black.opacity(0.75))
                    .frame(height: 42)
                    .padding(.top, 22)
                HStack {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.white.opacity(0.9))
                        .frame(height: 32)
                    Text("189")
                        .font(.system(size: 13, weight: .semibold).monospacedDigit())
                        .foregroundColor(FleecaTheme.ink)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 6)
                        .background(FleecaTheme.gold.opacity(0.85))
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                }
                .padding(.horizontal, 18)
                HStack {
                    Text(holder.uppercased())
                        .font(.system(size: 12, weight: .semibold))
                        .tracking(1.2)
                    Spacer()
                    Text("FLEECA")
                        .font(.system(size: 11, weight: .bold))
                        .tracking(1.4)
                }
                .foregroundColor(.white.opacity(0.85))
                .padding(.horizontal, 18)
                Spacer()
                Text("Fees apply.")
                    .font(.system(size: 10))
                    .foregroundColor(.white.opacity(0.55))
                    .padding(.bottom, 16)
            }
        }
        .frame(height: 210)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var chip: some View {
        RoundedRectangle(cornerRadius: 5, style: .continuous)
            .fill(
                LinearGradient(
                    colors: [
                        Color(red: 0.937, green: 0.878, blue: 0.706),
                        Color(red: 0.788, green: 0.663, blue: 0.420),
                        Color(red: 0.612, green: 0.478, blue: 0.271)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .frame(width: 38, height: 28)
            .overlay(
                RoundedRectangle(cornerRadius: 5)
                    .stroke(Color.black.opacity(0.15), lineWidth: 1)
            )
    }

    private var sheen: some View {
        let x = 0.5 + roll * 0.45
        let y = 0.35 + pitch * 0.35
        return LinearGradient(
            colors: [
                Color.white.opacity(0.0),
                Color.white.opacity(0.28),
                Color.white.opacity(0.0)
            ],
            startPoint: UnitPoint(x: x - 0.35, y: y - 0.4),
            endPoint: UnitPoint(x: x + 0.45, y: y + 0.5)
        )
        .blendMode(.screen)
        .allowsHitTesting(false)
    }
}
