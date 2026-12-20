import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var store: BuckStore
    @Binding var path: NavigationPath

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                header
                checkingCard
                savingsCard
                actionRow
                shortcut(title: "Perks", subtitle: store.familySavings >= 10_000 ? "20% off RydeMe unlocked" : "Reach BuckeDry for RydeMe savings", symbol: "sparkles", route: .perks)
                shortcut(title: "ATM Finder", subtitle: store.selectedATMID == nil ? "Set Destination" : "Destination set", symbol: "mappin.and.ellipse", route: .atm)
                faqCard
            }
            .padding(.horizontal, 18)
            .padding(.top, 12)
            .padding(.bottom, 28)
        }
        .background(Color.clear)
        .navigationBarHidden(true)
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            BuckLogoMark(size: 42)
            VStack(alignment: .leading, spacing: 0) {
                Text("BUCKME")
                    .font(BuckTheme.display(28))
                    .foregroundStyle(BuckTheme.cream)
                Text(store.accountTierName.uppercased())
                    .font(BuckTheme.display(13))
                    .tracking(2)
                    .foregroundStyle(BuckTheme.teal)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(store.holderName.uppercased())
                    .font(BuckTheme.display(14))
                    .foregroundStyle(BuckTheme.pink)
                Text(MoneyFormat.string(store.checkingBalance))
                    .font(BuckTheme.display(16))
                    .foregroundStyle(BuckTheme.cream)
                    .hiddenBalanceEditor()
                    .accessibilityIdentifier("header-balance")
            }
        }
    }

    private var checkingCard: some View {
        Button {
            path.append(BuckRoute.checking)
        } label: {
            BuckCardSurface(highlighted: true) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("CHECKING ACCOUNT")
                            .font(BuckTheme.display(14))
                            .tracking(1.4)
                            .foregroundStyle(BuckTheme.mute)
                        Spacer()
                        Text("LIMIT \(MoneyFormat.string(store.checkingLimit, compact: true))")
                            .font(BuckTheme.display(13))
                            .foregroundStyle(BuckTheme.gold)
                    }
                    Text(MoneyFormat.string(store.checkingBalance))
                        .font(BuckTheme.display(44))
                        .foregroundStyle(.white)
                        .hiddenBalanceEditor()
                        .accessibilityIdentifier("checking-balance")
                    LimitBar(progress: store.limitProgress, pending: store.pendingIncoming > 0)
                    HStack {
                        Text(store.pendingIncoming > 0 ? "PENDING \(MoneyFormat.string(store.pendingIncoming))" : "NO PENDING")
                            .font(BuckTheme.display(13))
                            .foregroundStyle(store.pendingIncoming > 0 ? BuckTheme.gold : BuckTheme.mute)
                        Spacer()
                        Text("\(Int(store.limitProgress * 100))% OF LIMIT")
                            .font(BuckTheme.display(13))
                            .foregroundStyle(BuckTheme.teal)
                    }
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("checking-card")
    }

    private var savingsCard: some View {
        Button {
            path.append(BuckRoute.savings)
        } label: {
            BuckCardSurface {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("FAMILY SAVINGS")
                            .font(BuckTheme.display(14))
                            .tracking(1.4)
                            .foregroundStyle(BuckTheme.mute)
                        Spacer()
                        Image(systemName: "lock.fill")
                            .foregroundStyle(BuckTheme.pink)
                    }
                    Text(MoneyFormat.string(store.familySavings))
                        .font(BuckTheme.display(34))
                        .foregroundStyle(BuckTheme.cream)
                    if let next = store.nextGoal {
                        Text("\(MoneyFormat.string(store.amountToNextGoal, compact: true)) to next goal · \(next.title)")
                            .font(BuckTheme.body(14))
                            .foregroundStyle(BuckTheme.teal)
                    } else {
                        Text("All savings goals cleared")
                            .font(BuckTheme.body(14))
                            .foregroundStyle(BuckTheme.gold)
                    }
                    Text("Locked in. Can't be withdrawn.")
                        .font(BuckTheme.body(12))
                        .foregroundStyle(BuckTheme.mute)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("savings-card")
    }

    private var actionRow: some View {
        HStack(spacing: 10) {
            miniAction("Pay", symbol: "arrow.up.right", route: .pay)
            miniAction("Request", symbol: "arrow.down.left", route: .request)
            miniAction("Buck", symbol: "arrow.down.to.line", route: .buckYourself)
        }
    }

    private func miniAction(_ title: String, symbol: String, route: BuckRoute) -> some View {
        Button {
            path.append(route)
        } label: {
            VStack(spacing: 8) {
                Image(systemName: symbol)
                    .font(.system(size: 16, weight: .bold))
                Text(title.uppercased())
                    .font(BuckTheme.display(13))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(BuckTheme.panelLift)
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("home-\(title.lowercased())")
    }

    private func shortcut(title: String, subtitle: String, symbol: String, route: BuckRoute) -> some View {
        Button {
            path.append(route)
        } label: {
            BuckCardSurface {
                HStack(spacing: 14) {
                    Image(systemName: symbol)
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(BuckTheme.teal)
                        .frame(width: 36)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title.uppercased())
                            .font(BuckTheme.display(18))
                            .foregroundStyle(BuckTheme.cream)
                        Text(subtitle)
                            .font(BuckTheme.body(13))
                            .foregroundStyle(BuckTheme.mute)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .foregroundStyle(Color.white.opacity(0.35))
                }
            }
        }
        .buttonStyle(.plain)
    }

    private var faqCard: some View {
        BuckCardSurface {
            VStack(alignment: .leading, spacing: 8) {
                Text("FAQ")
                    .font(BuckTheme.display(16))
                    .foregroundStyle(BuckTheme.pink)
                Text("Novelty fan app. No real money, no bank, no network. Incoming cash over the checking limit sits in Pending until you spend back under the cap.")
                    .font(BuckTheme.body(13))
                    .foregroundStyle(BuckTheme.mute)
            }
        }
    }
}

struct MoreView: View {
    @Binding var path: NavigationPath

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                ScreenHeader(title: "More", subtitle: "Card, contacts, and the fake books")
                moreRow("Transactions", "View the ledger", .transactions)
                moreRow("ATM Finder", "Miami stand-in for Vice City", .atm)
                moreRow("Perks", "Discounts for show", .perks)
                moreRow("Contacts", "Add, rename, delete", .contacts)
                moreRow("Settings", "Name, reset, about", .settings)
            }
            .padding(18)
        }
        .navigationBarHidden(true)
    }

    private func moreRow(_ title: String, _ subtitle: String, _ route: BuckRoute) -> some View {
        Button {
            path.append(route)
        } label: {
            BuckCardSurface {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title.uppercased())
                            .font(BuckTheme.display(18))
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
        .buttonStyle(.plain)
        .accessibilityIdentifier("more-\(title.lowercased())")
    }
}
