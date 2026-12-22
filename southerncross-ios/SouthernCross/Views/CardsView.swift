import SwiftUI

struct CardsView: View {
    @EnvironmentObject private var store: BankStore
    @EnvironmentObject private var wallet: WalletPassController
    @StateObject private var tilt = TiltMonitor()
    @State private var flipped = false
    @State private var merchant = "Batavia Coast Cafe"
    @State private var amount = "6.50"
    @State private var purchaseError: String?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                Text("Card")
                    .font(.system(size: 28, weight: .semibold, design: .serif))
                    .foregroundColor(SCBTheme.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                card
                    .onTapGesture {
                        SCBHaptics.press()
                        withAnimation(reduceMotion ? nil : .spring(response: 0.55, dampingFraction: 0.8)) {
                            flipped.toggle()
                        }
                    }
                AddPassButton {
                    SCBHaptics.press()
                    wallet.addToWallet(bank: store)
                }
                .frame(height: 44)
                if let message = wallet.statusMessage {
                    Text(message).font(.footnote).foregroundColor(SCBTheme.muted)
                }
                contactlessPay
                controls
            }
            .padding(20)
        }
        .background(SCBTheme.paper.ignoresSafeArea())
        .onAppear { tilt.start() }
        .onDisappear { tilt.stop() }
    }

    private var card: some View {
        ZStack {
            cardFace(back: false).opacity(flipped ? 0 : 1)
            cardFace(back: true)
                .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
                .opacity(flipped ? 1 : 0)
        }
        .rotation3DEffect(.degrees(flipped ? 180 : 0), axis: (x: 0, y: 1, z: 0))
        .rotation3DEffect(.degrees(reduceMotion ? 0 : tilt.roll * 8), axis: (x: 0, y: 1, z: 0))
        .rotation3DEffect(.degrees(reduceMotion ? 0 : tilt.pitch * 6), axis: (x: 1, y: 0, z: 0))
        .frame(height: 210)
    }

    private func cardFace(back: Bool) -> some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(SCBTheme.cardGradient)
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.18 + tilt.roll * 0.12),
                            SCBTheme.gold.opacity(0.18),
                            Color.clear
                        ],
                        startPoint: UnitPoint(x: 0.2 + tilt.roll * 0.3, y: 0.1),
                        endPoint: UnitPoint(x: 0.9, y: 0.9)
                    )
                )
            if back {
                VStack(alignment: .leading, spacing: 12) {
                    Rectangle().fill(Color.black.opacity(0.55)).frame(height: 38).padding(.top, 22)
                    Text("BSB \(SCBFormat.bsb(store.everyday.bsb))")
                    Text("Account \(store.everyday.number)")
                    Text(store.cardFrozen ? "Frozen" : "Southern Cross Bank")
                    Spacer()
                }
                .font(.system(size: 13, weight: .medium, design: .monospaced))
                .foregroundColor(.white)
                .padding(20)
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        SCBMark(size: 28, ink: SCBTheme.goldBright, ring: SCBTheme.gold)
                        Text("SCB")
                            .font(.system(size: 16, weight: .bold, design: .serif))
                            .foregroundColor(.white)
                        Spacer()
                        Text(store.cardFrozen ? "FROZEN" : "DEBIT")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(SCBTheme.goldBright)
                    }
                    Spacer()
                    Text("····  ····  ····  \(store.cardLast4)")
                        .font(.system(size: 20, weight: .semibold, design: .monospaced))
                        .foregroundColor(.white)
                    HStack {
                        Text(store.holderName.uppercased())
                        Spacer()
                        Text(store.cardExpiry)
                    }
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.white.opacity(0.85))
                }
                .padding(20)
            }
        }
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(SCBTheme.gold.opacity(0.35), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.25), radius: 18, y: 10)
        .opacity(store.cardFrozen ? 0.7 : 1)
    }

    private var contactlessPay: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                Text("Contactless payment")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(SCBTheme.ink)
                TextField("Merchant", text: $merchant)
                    .textFieldStyle(.roundedBorder)
                TextField("Amount", text: $amount)
                    .keyboardType(.decimalPad)
                    .textFieldStyle(.roundedBorder)
                if let purchaseError {
                    Text(purchaseError).font(.footnote).foregroundColor(SCBTheme.loss)
                }
                Button("Pay with card") {
                    let value = Double(amount) ?? 0
                    if store.recordCardPurchase(merchant: merchant, amount: value) {
                        purchaseError = nil
                    } else {
                        purchaseError = store.cardFrozen ? "Unfreeze the card to pay." : "Check the amount, card controls, and Everyday balance."
                        SCBHaptics.error()
                    }
                }
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(SCBTheme.navyDeep)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(SCBTheme.goldGradient)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
    }

    private var controls: some View {
        GlassCard {
            VStack(spacing: 12) {
                toggle("Freeze card", isOn: Binding(get: { store.cardFrozen }, set: { _ in store.toggleFreeze() }))
                toggle("Contactless", isOn: $store.contactless)
                toggle("Online payments", isOn: $store.onlinePayments)
                toggle("ATM withdrawals", isOn: $store.atmWithdrawals)
                toggle("International", isOn: $store.international)
            }
        }
        .onChange(of: store.contactless) { _ in store.persist() }
        .onChange(of: store.onlinePayments) { _ in store.persist() }
        .onChange(of: store.atmWithdrawals) { _ in store.persist() }
        .onChange(of: store.international) { _ in store.persist() }
    }

    private func toggle(_ title: String, isOn: Binding<Bool>) -> some View {
        Toggle(title, isOn: isOn)
            .tint(SCBTheme.gold)
            .foregroundColor(SCBTheme.ink)
    }
}
