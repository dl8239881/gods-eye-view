import Combine
import Foundation
import LocalAuthentication
import SwiftUI

@MainActor
final class LockController: ObservableObject {
    @Published var isLocked = true
    @Published var needsPINSetup = false
    @Published var pinLength = 4
    @Published var faceIDEnabled = false
    @Published var autoLock: AutoLockTimeout = .immediately
    @Published var failedAttempts = 0
    @Published var lockoutUntil: Date?
    @Published var privacyCover = false
    @Published var biometricsAvailable = false
    @Published var biometryName = "Face ID"
    @Published var lastError: String?

    private let pinHashAccount = "pin.hash"
    private let pinSaltAccount = "pin.salt"
    private let pinLengthAccount = "pin.length"
    private var backgroundedAt: Date?
    private let maxAttempts = 5
    private let lockoutSeconds: TimeInterval = 30

    var isLockedOut: Bool {
        if let until = lockoutUntil, until > Date() { return true }
        return false
    }

    var remainingLockout: Int {
        guard let until = lockoutUntil else { return 0 }
        return max(0, Int(until.timeIntervalSinceNow.rounded(.up)))
    }

    init() {
        refreshBiometrics()
        pinLength = Int(KeychainStore.string(account: pinLengthAccount) ?? "4") ?? 4
        faceIDEnabled = UserDefaults.standard.bool(forKey: "scb.faceid")
        if let raw = UserDefaults.standard.object(forKey: "scb.autolock") as? Int, let value = AutoLockTimeout(rawValue: raw) {
            autoLock = value
        }
        needsPINSetup = KeychainStore.get(account: pinHashAccount) == nil
        isLocked = !needsPINSetup
        if let args = Optional(ProcessInfo.processInfo.arguments) {
            if let idx = args.firstIndex(of: "-SCBSetupPIN"), args.indices.contains(idx + 1) {
                let pin = args[idx + 1]
                if pin.count == 4 || pin.count == 6 {
                    setPIN(pin)
                    needsPINSetup = false
                    isLocked = args.contains("-SCBScreen") && args.contains("lock")
                }
            }
            if args.contains("-SCBUnlock") {
                isLocked = false
                needsPINSetup = false
            }
        }
    }

    func refreshBiometrics() {
        let context = LAContext()
        var error: NSError?
        biometricsAvailable = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
        switch context.biometryType {
        case .faceID: biometryName = "Face ID"
        case .touchID: biometryName = "Touch ID"
        default: biometryName = "Biometrics"
        }
    }

    func setPIN(_ pin: String) {
        let salt = PINHasher.randomSalt()
        KeychainStore.set(salt, account: pinSaltAccount)
        KeychainStore.setString(PINHasher.hash(pin: pin, salt: salt), account: pinHashAccount)
        KeychainStore.setString("\(pin.count)", account: pinLengthAccount)
        pinLength = pin.count
        needsPINSetup = false
        failedAttempts = 0
        lockoutUntil = nil
        isLocked = false
    }

    func verifyPIN(_ pin: String) -> Bool {
        if isLockedOut { return false }
        guard let salt = KeychainStore.get(account: pinSaltAccount),
              let stored = KeychainStore.string(account: pinHashAccount) else { return false }
        let ok = PINHasher.hash(pin: pin, salt: salt) == stored
        if ok {
            failedAttempts = 0
            lockoutUntil = nil
            isLocked = false
            lastError = nil
            SCBHaptics.success()
            return true
        }
        failedAttempts += 1
        SCBHaptics.error()
        if failedAttempts >= maxAttempts {
            lockoutUntil = Date().addingTimeInterval(lockoutSeconds)
            failedAttempts = 0
            lastError = "Too many attempts. Try again in \(Int(lockoutSeconds)) seconds."
        } else {
            lastError = "Incorrect PIN. \(maxAttempts - failedAttempts) attempts left."
        }
        return false
    }

    func unlockWithBiometrics() async {
        guard faceIDEnabled, biometricsAvailable, !isLockedOut else { return }
        let context = LAContext()
        context.localizedCancelTitle = "Use PIN"
        do {
            let ok = try await context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: "Unlock Southern Cross")
            if ok {
                isLocked = false
                lastError = nil
                SCBHaptics.success()
            }
        } catch {
            lastError = nil
        }
    }

    func lock() {
        guard !needsPINSetup else { return }
        isLocked = true
    }

    func handleScenePhase(_ phase: ScenePhase) {
        switch phase {
        case .inactive:
            privacyCover = true
        case .background:
            privacyCover = true
            backgroundedAt = Date()
            if autoLock == .immediately {
                lock()
            }
        case .active:
            privacyCover = false
            if let start = backgroundedAt, autoLock != .immediately {
                if Date().timeIntervalSince(start) >= Double(autoLock.rawValue) {
                    lock()
                }
            }
            backgroundedAt = nil
            if let until = lockoutUntil, until <= Date() {
                lockoutUntil = nil
            }
        @unknown default:
            break
        }
    }

    func setFaceIDEnabled(_ enabled: Bool) {
        faceIDEnabled = enabled
        UserDefaults.standard.set(enabled, forKey: "scb.faceid")
    }

    func setAutoLock(_ value: AutoLockTimeout) {
        autoLock = value
        UserDefaults.standard.set(value.rawValue, forKey: "scb.autolock")
    }
}
