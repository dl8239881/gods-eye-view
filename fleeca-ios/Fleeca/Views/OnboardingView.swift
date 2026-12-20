import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject private var store: FleecaStore
    var asSheet: Bool = false

    @State private var name = ""
    @State private var branch = "Ocean Beach"
    @State private var opened = false

    private let branches = ["Ocean Beach", "Vickery Drive", "Legion Square", "Vespucci Boulevard"]

    var body: some View {
        ZStack {
            FleecaTheme.heroGradient.ignoresSafeArea()
            VStack(spacing: 18) {
                Spacer()
                FleecaMark(size: 72, fill: Color.white.opacity(0.14), ink: .white, ring: FleecaTheme.mint)
                FleecaWordmark(color: .white, size: 28)
                Text("Everything, at a price.")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.white.opacity(0.8))
                Text("Est. 1899 · Now in Vice City")
                    .font(.system(size: 13))
                    .foregroundColor(.white.opacity(0.65))

                if opened {
                    openedCard
                } else {
                    formCard
                }
                Spacer()
            }
            .padding(22)
        }
        .onAppear {
            store.requestNotificationPermission()
        }
    }

    private var formCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Open an account in four minutes.")
                .font(.system(size: 22, weight: .heavy))
                .foregroundColor(FleecaTheme.ink)
            Text("Closing one takes four to six weeks.")
                .font(.system(size: 14))
                .foregroundColor(FleecaTheme.ink.opacity(0.55))

            Text("FULL NAME")
                .font(.system(size: 11, weight: .semibold))
                .tracking(1.4)
                .foregroundColor(FleecaTheme.ink.opacity(0.5))
            TextField("As it appears on your ID", text: $name)
                .padding(12)
                .background(FleecaTheme.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(FleecaTheme.hairline, lineWidth: 1)
                )

            Text("PREFERRED BRANCH")
                .font(.system(size: 11, weight: .semibold))
                .tracking(1.4)
                .foregroundColor(FleecaTheme.ink.opacity(0.5))
            Picker("Preferred branch", selection: $branch) {
                ForEach(branches, id: \.self) { Text($0) }
            }
            .pickerStyle(.menu)
            .padding(8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(FleecaTheme.surface)
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(FleecaTheme.hairline, lineWidth: 1)
            )

            PrimaryButton(title: "Open an account") {
                store.completeOnboarding(name: name)
                opened = true
            }
            Text("By applying you accept the fee schedule, including fees not yet listed.")
                .font(.system(size: 11))
                .foregroundColor(FleecaTheme.ink.opacity(0.45))
        }
        .padding(20)
        .background(FleecaTheme.bone)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var openedCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Account opened")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(FleecaTheme.fleeca)
            Text("Welcome to Fleeca, new customer.")
                .font(.system(size: 24, weight: .heavy))
                .foregroundColor(FleecaTheme.ink)
            Text("Free Money Checking ··\(store.newAccountLast4)")
                .font(.system(size: 14))
                .foregroundColor(FleecaTheme.ink.opacity(0.55))
            Text("-$4.99")
                .font(.system(size: 36, weight: .heavy).monospacedDigit())
                .foregroundColor(FleecaTheme.ink)

            welcomeRow("Processing fee", "-$4.99")
            welcomeRow("Welcome gift", "$0.00")
            welcomeRow("Notification fee", "$0.00", note: "first one is on us")

            PrimaryButton(title: "Continue") {
                store.finishOnboarding()
                if asSheet {
                    store.presentedSheet = nil
                }
            }
        }
        .padding(20)
        .background(FleecaTheme.bone)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func welcomeRow(_ title: String, _ amount: String, note: String? = nil) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .foregroundColor(FleecaTheme.ink)
                if let note {
                    Text(note)
                        .font(.system(size: 12))
                        .foregroundColor(FleecaTheme.ink.opacity(0.45))
                }
            }
            Spacer()
            Text(amount)
                .monospacedDigit()
                .foregroundColor(FleecaTheme.ink)
        }
        .font(.system(size: 15, weight: .medium))
        .padding(.vertical, 4)
    }
}
