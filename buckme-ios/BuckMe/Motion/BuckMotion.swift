import SwiftUI
import UIKit

enum BuckHaptics {
    static func tap() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func press() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    static func error() {
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    }

    static func warning() {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }
}

enum BuckMotion {
    static var reduceMotion: Bool {
        UIAccessibility.isReduceMotionEnabled
    }

    static var spring: Animation {
        reduceMotion ? .easeOut(duration: 0.15) : .spring(response: 0.42, dampingFraction: 0.78)
    }

    static var count: Animation {
        reduceMotion ? .linear(duration: 0.01) : .easeOut(duration: 0.55)
    }
}

struct PressScaleStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !BuckMotion.reduceMotion ? 0.97 : 1)
            .animation(BuckMotion.spring, value: configuration.isPressed)
    }
}

struct AnimatedMoney: View {
    var value: Double
    var font: Font
    var color: Color
    var whole: Bool = true

    var body: some View {
        CountingMoney(value: value, whole: whole)
            .font(font)
            .foregroundStyle(color)
            .lineLimit(1)
            .minimumScaleFactor(0.35)
            .animation(BuckMotion.count, value: value)
    }
}

private struct CountingMoney: View, Animatable {
    var value: Double
    var whole: Bool

    var animatableData: Double {
        get { value }
        set { value = newValue }
    }

    var body: some View {
        Text(whole ? MoneyFormat.whole(value) : MoneyFormat.string(value))
    }
}

struct ConfettiBurst: View {
    @State private var animate = false

    var body: some View {
        ZStack {
            ForEach(0..<18, id: \.self) { index in
                Capsule()
                    .fill(index.isMultiple(of: 2) ? BuckTheme.purple : BuckTheme.purpleBright)
                    .frame(width: 6, height: 14)
                    .offset(y: animate ? -CGFloat(70 + (index % 5) * 12) : 0)
                    .rotationEffect(.degrees(animate ? Double(index) * 28 : 0))
                    .opacity(animate ? 0 : 1)
                    .offset(x: CGFloat((index % 6) - 3) * 16)
            }
        }
        .allowsHitTesting(false)
        .onAppear {
            guard !BuckMotion.reduceMotion else { return }
            withAnimation(.easeOut(duration: 0.8)) {
                animate = true
            }
        }
    }
}
