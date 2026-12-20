import SwiftUI

struct CheckingView: View {
    @EnvironmentObject private var store: BuckStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ScreenHeader(title: "Checking", subtitle: "Unlimited balance")
                BuckCardSurface(highlighted: true) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(store.holderName.uppercased())
                            .font(BuckTheme.display(14))
                            .foregroundStyle(BuckTheme.pink)
                        AnimatedMoney(
                            value: store.checkingBalance,
                            font: BuckTheme.display(46, weight: .bold),
                            color: BuckTheme.cream,
                            whole: false
                        )
                        .hiddenBalanceEditor()
                        HStack {
                            Text("UNLIMITED")
                            Spacer()
                            Text("AVAILABLE")
                        }
                        .font(BuckTheme.display(13))
                        .foregroundStyle(BuckTheme.mute)
                    }
                }

                NavigationLink(value: BuckRoute.pay) {
                    checkingAction("Pay Someone", "Send money to a contact")
                }
                NavigationLink(value: BuckRoute.buckYourself) {
                    checkingAction("Buck Yourself", "Move money into Family Savings")
                }
                NavigationLink(value: BuckRoute.transactions) {
                    checkingAction("View Transactions", "RydeMe, Scooter Bros, and the rest")
                }
                NavigationLink(value: BuckRoute.request) {
                    checkingAction("Request Payment", "Ask a contact to pay you")
                }
            }
            .padding(18)
        }
        .background(NeonBackground())
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarHidden(false)
    }

    private func checkingAction(_ title: String, _ subtitle: String) -> some View {
        BuckCardSurface {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(title.uppercased())
                        .font(BuckTheme.display(20))
                        .foregroundStyle(BuckTheme.cream)
                    Text(subtitle)
                        .font(BuckTheme.body(13))
                        .foregroundStyle(BuckTheme.mute)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundStyle(.white.opacity(0.35))
            }
        }
    }
}
