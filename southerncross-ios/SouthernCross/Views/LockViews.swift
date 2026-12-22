import SwiftUI

struct PINSetupView: View {
    @EnvironmentObject private var lock: LockController
    @State private var length = 4
    @State private var first = ""
    @State private var confirm = ""
    @State private var confirming = false
    @State private var message = "Choose a 4 or 6 digit PIN"

    var body: some View {
        ZStack {
            SCBTheme.heroGradient.ignoresSafeArea()
            VStack(spacing: 22) {
                SCBMark(size: 64)
                Text("Secure Southern Cross")
                    .font(.system(size: 24, weight: .semibold, design: .serif))
                    .foregroundColor(.white)
                Text(message)
                    .font(.system(size: 14))
                    .foregroundColor(.white.opacity(0.75))
                HStack(spacing: 8) {
                    pinLengthChip(4)
                    pinLengthChip(6)
                }
                .padding(.horizontal, 48)
                .onChange(of: length) { _ in
                    first = ""; confirm = ""; confirming = false
                    message = "Choose a 4 or 6 digit PIN"
                }
                PINPad(pin: confirming ? $confirm : $first, length: length) { value in
                    if !confirming {
                        confirming = true
                        message = "Confirm your PIN"
                    } else if value == first {
                        lock.setPIN(value)
                    } else {
                        SCBHaptics.error()
                        first = ""; confirm = ""; confirming = false
                        message = "PINs did not match. Try again."
                    }
                }
                Spacer()
            }
            .padding(.top, 48)
        }
    }

    private func pinLengthChip(_ value: Int) -> some View {
        Button {
            SCBHaptics.select()
            length = value
        } label: {
            Text("\(value) digits")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(length == value ? SCBTheme.navyDeep : .white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(length == value ? SCBTheme.gold : Color.white.opacity(0.12))
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

struct LockScreenView: View {
    @EnvironmentObject private var lock: LockController
    @State private var pin = ""

    var body: some View {
        ZStack {
            SCBTheme.heroGradient.ignoresSafeArea()
            VStack(spacing: 20) {
                SCBMark(size: 72)
                Text("Southern Cross")
                    .font(.system(size: 26, weight: .semibold, design: .serif))
                    .foregroundColor(.white)
                Text(lock.isLockedOut ? "Locked for \(lock.remainingLockout)s" : "Enter your PIN")
                    .foregroundColor(.white.opacity(0.75))
                if let error = lock.lastError {
                    Text(error)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(SCBTheme.goldBright)
                }
                PINPad(pin: $pin, length: lock.pinLength) { value in
                    if !lock.verifyPIN(value) {
                        pin = ""
                    }
                }
                if lock.faceIDEnabled && lock.biometricsAvailable {
                    Button {
                        Task { await lock.unlockWithBiometrics() }
                    } label: {
                        Label("Unlock with \(lock.biometryName)", systemImage: "faceid")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(SCBTheme.goldBright)
                    }
                    .padding(.top, 8)
                }
                Spacer()
            }
            .padding(.top, 56)
        }
        .onAppear {
            if lock.faceIDEnabled {
                Task { await lock.unlockWithBiometrics() }
            }
        }
    }
}

struct PrivacyCoverView: View {
    var body: some View {
        ZStack {
            SCBTheme.navyDeep.ignoresSafeArea()
            VStack(spacing: 12) {
                SCBMark(size: 72)
                Text("Southern Cross")
                    .font(.system(size: 20, weight: .semibold, design: .serif))
                    .foregroundColor(.white)
            }
        }
    }
}
