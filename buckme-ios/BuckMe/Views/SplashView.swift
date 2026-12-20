import SwiftUI

struct SplashView: View {
    @State private var linesIn = false
    @State private var wordIn = false

    var body: some View {
        ZStack {
            BuckTheme.purpleBright.ignoresSafeArea()
            VStack(spacing: 10) {
                HStack(spacing: 8) {
                    VStack(alignment: .trailing, spacing: 7) {
                        Capsule().fill(Color.white).frame(width: 28, height: 7)
                        Capsule().fill(Color.white).frame(width: 40, height: 7)
                        Capsule().fill(Color.white).frame(width: 22, height: 7)
                    }
                    .offset(x: linesIn ? 0 : -46)
                    .opacity(linesIn ? 1 : 0)
                    Text("b")
                        .font(.system(size: 78, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                        .scaleEffect(wordIn ? 1 : 0.86)
                }
                Text("buckme")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .opacity(wordIn ? 1 : 0)
                    .offset(y: wordIn ? 0 : 8)
            }
        }
        .onAppear {
            if BuckMotion.reduceMotion {
                linesIn = true
                wordIn = true
                return
            }
            withAnimation(.spring(response: 0.46, dampingFraction: 0.72)) {
                linesIn = true
            }
            withAnimation(.easeOut(duration: 0.35).delay(0.18)) {
                wordIn = true
            }
        }
    }
}
