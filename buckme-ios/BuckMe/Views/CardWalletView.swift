import SwiftUI

struct CardWalletView: View {
    @EnvironmentObject private var store: BuckStore
    @StateObject private var tilt = TiltMonitor()
    @State private var flipped = false
    @State private var selected = 0

    var body: some View {
        VStack(spacing: 18) {
            ScreenHeader(title: "Wallet", subtitle: "buckme card")
                .padding(.horizontal, 18)
                .padding(.top, 12)

            ZStack {
                walletCard(kind: .savings, index: 1)
                    .offset(y: selected == 1 ? 0 : 28)
                    .scaleEffect(selected == 1 ? 1 : 0.94)
                    .opacity(selected == 1 ? 1 : 0.72)
                    .onTapGesture { withAnimation(.spring()) { selected = 1; flipped = false } }

                walletCard(kind: .checking, index: 0)
                    .offset(y: selected == 0 ? 0 : 36)
                    .scaleEffect(selected == 0 ? 1 : 0.94)
                    .opacity(selected == 0 ? 1 : 0.78)
                    .onTapGesture { withAnimation(.spring()) { selected = 0 } }
            }
            .padding(.horizontal, 22)
            .padding(.top, 12)

            Text(selected == 0 ? "Tap the card to flip · tilt for the sheen" : "Family Savings card")
                .font(BuckTheme.body(13))
                .foregroundStyle(BuckTheme.mute)

            BuckCardSurface {
                VStack(alignment: .leading, spacing: 6) {
                    Text(store.holderName.uppercased())
                        .font(BuckTheme.display(18))
                        .foregroundStyle(BuckTheme.cream)
                    Text(selected == 0 ? "Checking •••• 1986" : "Family Savings •••• 1986")
                        .font(BuckTheme.body(14))
                        .foregroundStyle(BuckTheme.mute)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 18)

            Spacer()
        }
        .onAppear {
            tilt.start()
            if UserDefaults.standard.bool(forKey: "buckme.screenshot.cardBack") {
                flipped = true
                UserDefaults.standard.set(false, forKey: "buckme.screenshot.cardBack")
            }
        }
        .onDisappear { tilt.stop() }
    }

    private func walletCard(kind: CardKind, index: Int) -> some View {
        let isFront = !(kind == .checking && flipped && selected == 0)
        return ZStack {
            cardFace(kind: kind, front: true)
                .opacity(isFront ? 1 : 0)
                .rotation3DEffect(.degrees(isFront ? 0 : 180), axis: (x: 0, y: 1, z: 0))
            cardFace(kind: kind, front: false)
                .opacity(isFront ? 0 : 1)
                .rotation3DEffect(.degrees(isFront ? -180 : 0), axis: (x: 0, y: 1, z: 0))
        }
        .frame(height: 220)
        .rotation3DEffect(.degrees(BuckMotion.reduceMotion ? 0 : tilt.roll * 12), axis: (x: 0, y: 1, z: 0))
        .rotation3DEffect(.degrees(BuckMotion.reduceMotion ? 0 : tilt.pitch * 9), axis: (x: 1, y: 0, z: 0))
        .animation(BuckMotion.reduceMotion ? nil : .interactiveSpring(response: 0.28, dampingFraction: 0.82), value: tilt.roll)
        .onTapGesture {
            guard kind == .checking, selected == 0 else {
                selected = index
                return
            }
            BuckHaptics.press()
            withAnimation(BuckMotion.spring) {
                flipped.toggle()
            }
        }
        .accessibilityIdentifier(kind == .checking ? "checking-wallet-card" : "savings-wallet-card")
    }

    private func cardFace(kind: CardKind, front: Bool) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: kind == .checking
                            ? [Color.black, BuckTheme.purple, BuckTheme.purpleBright]
                            : [BuckTheme.purple, Color.black],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            holographicOverlay

            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color.white.opacity(0.28), lineWidth: 1)

            if front {
                VStack(alignment: .leading, spacing: 18) {
                    HStack {
                        SpeedyBuckMark(size: 28, color: .white)
                        Text(kind == .checking ? "BUCKME" : "FAMILY")
                            .font(BuckTheme.display(22))
                            .foregroundStyle(.white)
                        Spacer()
                        Text(kind == .checking ? store.accountTierName.uppercased() : "LOCKED")
                            .font(BuckTheme.display(12))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(Color.black.opacity(0.25)))
                            .foregroundStyle(.white)
                    }
                    Spacer()
                    Text(kind == .checking ? "••••  ••••  ••••  1986" : "SAVINGS  ••••  1986")
                        .font(BuckTheme.display(22))
                        .foregroundStyle(.white)
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("CARDHOLDER")
                                .font(BuckTheme.display(10))
                                .foregroundStyle(.white.opacity(0.7))
                            Text(store.holderName.uppercased())
                                .font(BuckTheme.display(16))
                                .foregroundStyle(.white)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text("EXPIRES")
                                .font(BuckTheme.display(10))
                                .foregroundStyle(.white.opacity(0.7))
                            Text("12/86")
                                .font(BuckTheme.display(16))
                                .foregroundStyle(.white)
                        }
                    }
                }
                .padding(20)
            } else {
                VStack(alignment: .leading, spacing: 12) {
                    Rectangle()
                        .fill(Color.black.opacity(0.7))
                        .frame(height: 42)
                        .padding(.top, 18)
                    HStack {
                        Text("AUTHORIZED SIGNATURE")
                            .font(BuckTheme.display(14))
                            .foregroundStyle(.white)
                        Spacer()
                        Text("1986")
                            .font(BuckTheme.display(16))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color.white)
                            .foregroundStyle(.black)
                    }
                    .padding(.horizontal, 18)
                    Text("BuckMe  ·  Vice City  ·  Leonida")
                        .font(BuckTheme.body(12))
                        .foregroundStyle(.white.opacity(0.85))
                        .padding(.horizontal, 18)
                    Spacer()
                }
            }
        }
        .shadow(color: BuckTheme.magenta.opacity(0.35), radius: 18, y: 10)
    }

    private var holographicOverlay: some View {
        let x = 0.5 + tilt.roll * 0.45
        let y = 0.5 + tilt.pitch * 0.45
        return RoundedRectangle(cornerRadius: 22, style: .continuous)
            .fill(
                LinearGradient(
                    colors: [
                        Color.white.opacity(0.0),
                        BuckTheme.teal.opacity(0.45),
                        Color.white.opacity(0.55),
                        BuckTheme.magenta.opacity(0.40),
                        BuckTheme.gold.opacity(0.28),
                        Color.white.opacity(0.0)
                    ],
                    startPoint: UnitPoint(x: x - 0.4, y: y - 0.3),
                    endPoint: UnitPoint(x: x + 0.5, y: y + 0.6)
                )
            )
            .blendMode(.overlay)
            .allowsHitTesting(false)
    }
}

private enum CardKind {
    case checking
    case savings
}
