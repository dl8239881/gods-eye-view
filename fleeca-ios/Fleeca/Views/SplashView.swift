import SwiftUI

struct SplashView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appear = false

    var body: some View {
        ZStack {
            FleecaTheme.heroGradient.ignoresSafeArea()
            VStack(spacing: 18) {
                FleecaMark(size: 96, fill: Color.white.opacity(0.14), ink: .white, ring: FleecaTheme.mint)
                    .scaleEffect(appear ? 1 : 0.72)
                    .opacity(appear ? 1 : 0)
                FleecaWordmark(color: .white, size: 28)
                    .opacity(appear ? 1 : 0)
                    .offset(y: appear ? 0 : 10)
                Text("Everything, at a price.")
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.8))
                    .opacity(appear ? 1 : 0)
            }
        }
        .onAppear {
            if reduceMotion {
                appear = true
            } else {
                withAnimation(.spring(response: 0.7, dampingFraction: 0.78)) {
                    appear = true
                }
            }
        }
    }
}

struct RollingBalanceText: View {
    let value: Double
    var font: Font = .system(size: 40, weight: .heavy).monospacedDigit()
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
        Text(FleecaFormat.usd(value))
    }
}

struct SuccessCheckmark: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var drawn = false

    var body: some View {
        ZStack {
            Circle()
                .fill(FleecaTheme.fleeca)
                .frame(width: 72, height: 72)
            Image(systemName: "checkmark")
                .font(.system(size: 30, weight: .bold))
                .foregroundColor(.white)
                .scaleEffect(drawn ? 1 : 0.4)
                .opacity(drawn ? 1 : 0)
        }
        .onAppear {
            if reduceMotion {
                drawn = true
            } else {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.62)) {
                    drawn = true
                }
            }
        }
    }
}

struct InAppBannerView: View {
    let banner: InAppBanner

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            FleecaMark(size: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(banner.title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(FleecaTheme.ink)
                Text(banner.body)
                    .font(.system(size: 12))
                    .foregroundColor(FleecaTheme.ink.opacity(0.6))
                    .lineLimit(2)
            }
            Spacer()
        }
        .padding(12)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: .black.opacity(0.12), radius: 12, y: 6)
        .padding(.horizontal, 14)
    }
}
