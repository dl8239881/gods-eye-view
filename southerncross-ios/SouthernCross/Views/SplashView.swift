import SwiftUI

struct SplashView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appear = false
    @State private var twinkle = false

    var body: some View {
        ZStack {
            SCBTheme.heroGradient.ignoresSafeArea()
            VStack(spacing: 18) {
                ZStack {
                    ForEach(0..<5, id: \.self) { idx in
                        Circle()
                            .fill(SCBTheme.goldBright.opacity(twinkle ? 0.9 : 0.25))
                            .frame(width: idx == 3 ? 8 : 5, height: idx == 3 ? 8 : 5)
                            .offset(starOffset(idx))
                    }
                    SCBMark(size: 108, ink: SCBTheme.goldBright, ring: SCBTheme.gold)
                        .scaleEffect(appear ? 1 : 0.7)
                        .opacity(appear ? 1 : 0)
                }
                Text("Southern Cross")
                    .font(.system(size: 30, weight: .semibold, design: .serif))
                    .foregroundColor(.white)
                    .opacity(appear ? 1 : 0)
                Text("Bank")
                    .font(.system(size: 14, weight: .medium))
                    .tracking(4)
                    .foregroundColor(SCBTheme.goldBright)
                    .opacity(appear ? 1 : 0)
            }
        }
        .onAppear {
            if reduceMotion {
                appear = true
                twinkle = true
            } else {
                withAnimation(.spring(response: 0.75, dampingFraction: 0.78)) { appear = true }
                withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) { twinkle = true }
            }
        }
    }

    private func starOffset(_ idx: Int) -> CGSize {
        let points: [CGSize] = [
            CGSize(width: 0, height: -62),
            CGSize(width: -58, height: -8),
            CGSize(width: 60, height: -2),
            CGSize(width: 0, height: 64),
            CGSize(width: 22, height: 28)
        ]
        return points[idx]
    }
}
