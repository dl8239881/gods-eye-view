import SwiftUI

struct SplashView: View {
    var body: some View {
        ZStack {
            BuckTheme.purpleBright.ignoresSafeArea()
            VStack(spacing: 10) {
                SpeedyBuckMark(size: 92, color: .white)
                Text("buckme")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
            }
        }
    }
}
