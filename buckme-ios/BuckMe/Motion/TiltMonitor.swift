import Combine
import CoreMotion
import Foundation
import SwiftUI

@MainActor
final class TiltMonitor: ObservableObject {
    @Published var pitch: Double = 0
    @Published var roll: Double = 0

    private let manager = CMMotionManager()
    private var fallbackTimer: Timer?
    private var fallbackPhase: Double = 0

    func start() {
        if manager.isDeviceMotionAvailable {
            manager.deviceMotionUpdateInterval = 1.0 / 30.0
            manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
                guard let self, let motion else { return }
                self.pitch = motion.attitude.pitch
                self.roll = motion.attitude.roll
            }
            // Simulator often reports motion as available but never delivers samples.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
                guard let self else { return }
                if self.pitch == 0 && self.roll == 0 {
                    self.manager.stopDeviceMotionUpdates()
                    self.startFallback()
                }
            }
        } else {
            startFallback()
        }
    }

    func stop() {
        manager.stopDeviceMotionUpdates()
        fallbackTimer?.invalidate()
        fallbackTimer = nil
    }

    private func startFallback() {
        fallbackTimer?.invalidate()
        fallbackTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                self.fallbackPhase += 0.035
                self.roll = sin(self.fallbackPhase) * 0.35
                self.pitch = cos(self.fallbackPhase * 0.8) * 0.22
            }
        }
    }
}
