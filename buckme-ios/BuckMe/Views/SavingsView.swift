import SwiftUI

struct SavingsView: View {
    @EnvironmentObject private var store: BuckStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ScreenHeader(title: "Family Savings", subtitle: "Save for the future. Deposits stay put.")
                BuckCardSurface(highlighted: true) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(statusTitle.uppercased())
                            .font(BuckTheme.display(14))
                            .tracking(1.5)
                            .foregroundStyle(BuckTheme.gold)
                        Text(MoneyFormat.string(store.familySavings))
                            .font(BuckTheme.display(42))
                            .foregroundStyle(BuckTheme.cream)
                        if let next = store.nextGoal {
                            Text("\(MoneyFormat.string(store.amountToNextGoal)) to \(next.title)")
                                .font(BuckTheme.body(15))
                                .foregroundStyle(BuckTheme.teal)
                        }
                        Text("You will not be able to withdraw once transferred.")
                            .font(BuckTheme.body(13))
                            .foregroundStyle(BuckTheme.mute)
                    }
                }

                ForEach(store.goals) { goal in
                    goalRow(goal)
                }

                NavigationLink(value: BuckRoute.buckYourself) {
                    Text("BUCK YOURSELF")
                        .font(BuckTheme.display(20))
                        .tracking(1.2)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Capsule().fill(BuckTheme.sunset))
                }
            }
            .padding(18)
        }
        .background(NeonBackground())
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarHidden(false)
    }

    private var statusTitle: String {
        if store.familySavings >= 1_000_000 { return "Rich as Buck" }
        if store.familySavings >= 500_000 { return "Premium" }
        if store.familySavings >= 100_000 { return "Gold" }
        if store.familySavings >= 10_000 { return "Bucked Dry" }
        if store.familySavings >= 5_000 { return "Buckin' Broke no more" }
        return "Buckin' Broke"
    }

    private func goalRow(_ goal: SavingsGoal) -> some View {
        let progress = min(store.familySavings / goal.target, 1)
        let done = store.familySavings >= goal.target
        return BuckCardSurface {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: done ? "checkmark.seal.fill" : "lock.fill")
                        .foregroundStyle(done ? BuckTheme.success : BuckTheme.mute)
                    Text(goal.title.uppercased())
                        .font(BuckTheme.display(18))
                        .foregroundStyle(BuckTheme.cream)
                    Spacer()
                    Text(MoneyFormat.string(goal.target, compact: true))
                        .font(BuckTheme.display(16))
                        .foregroundStyle(BuckTheme.gold)
                }
                LimitBar(progress: progress, pending: false)
                Text(goal.perk)
                    .font(BuckTheme.body(13))
                    .foregroundStyle(BuckTheme.mute)
            }
        }
    }
}
