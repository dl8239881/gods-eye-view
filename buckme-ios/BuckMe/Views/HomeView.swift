import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var store: BuckStore
    @Binding var path: NavigationPath

    var body: some View {
        VStack(spacing: 0) {
            topBanner
            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    balanceCard
                    savingsCard
                    menuRow("Perks", route: .perks)
                    menuRow("ATM Finder", route: .atm)
                    menuRow("Pay Someone", route: .pay)
                    menuRow("Buck Yourself", route: .buckYourself)
                    menuRow("View Transactions", route: .transactions)
                    if store.pendingIncoming > 0 {
                        menuRow("Pending Transaction", route: .pending)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 14)
                .padding(.bottom, 28)
            }
        }
        .background(BuckTheme.lavender)
        .navigationBarHidden(true)
    }

    private var topBanner: some View {
        HStack(spacing: 8) {
            SpeedyBuckMark(size: 22, color: .white)
            Text(store.atMaxBalance ? "Max Balance Reached" : "buckme")
                .font(BuckTheme.display(16, weight: .bold))
                .foregroundStyle(.white)
            Spacer()
            Button {
                path.append(BuckRoute.alerts)
            } label: {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: "bell.fill")
                        .foregroundStyle(.white)
                    if store.unreadAlertCount > 0 {
                        Circle().fill(Color.white).frame(width: 7, height: 7).offset(x: 3, y: -2)
                    }
                }
            }
            .accessibilityIdentifier("alerts-bell")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(store.atMaxBalance ? BuckTheme.danger : BuckTheme.purple)
    }

    private var balanceCard: some View {
        Button {
            path.append(BuckRoute.checking)
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("buckme")
                        .font(BuckTheme.display(18, weight: .bold))
                    Text(store.accountTierName.uppercased())
                        .font(BuckTheme.display(13, weight: .semibold))
                        .opacity(0.8)
                }
                .foregroundStyle(.white)
                Text(MoneyFormat.whole(store.checkingBalance))
                    .font(BuckTheme.display(40, weight: .bold))
                    .foregroundStyle(.white)
                    .hiddenBalanceEditor()
                    .accessibilityIdentifier("checking-balance")
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 11, weight: .bold))
                    Text("Limit \(limitLabel)")
                        .font(BuckTheme.body(13, weight: .semibold))
                }
                .foregroundStyle(BuckTheme.cream)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Capsule().fill(Color.white))
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color(red: 0.08, green: 0.08, blue: 0.10))
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("checking-card")
    }

    private var savingsCard: some View {
        Button {
            path.append(BuckRoute.savings)
        } label: {
            VStack(spacing: 10) {
                PalmIslandArt()
                Text(MoneyFormat.whole(store.familySavings))
                    .font(BuckTheme.display(28, weight: .bold))
                    .foregroundStyle(BuckTheme.cream)
                Text(goalLabel)
                    .font(BuckTheme.body(14, weight: .semibold))
                    .foregroundStyle(BuckTheme.mute)
                Text("Offshore Investment")
                    .font(BuckTheme.body(14, weight: .semibold))
                    .foregroundStyle(BuckTheme.purple)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .overlay(
                        Capsule().stroke(BuckTheme.purple, lineWidth: 1.4)
                    )
            }
            .padding(16)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.white)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(BuckTheme.cardBorder, lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("savings-card")
    }

    private func menuRow(_ title: String, route: BuckRoute) -> some View {
        Button {
            path.append(route)
        } label: {
            HStack {
                Text(title)
                    .font(BuckTheme.body(17, weight: .semibold))
                    .foregroundStyle(BuckTheme.cream)
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundStyle(BuckTheme.mute)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.white)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(BuckTheme.cardBorder, lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }

    private var limitLabel: String {
        if store.checkingLimit >= 1_000_000 {
            return "$\(Int(store.checkingLimit / 1_000_000))M"
        }
        if store.checkingLimit >= 1_000 {
            return "$\(Int(store.checkingLimit / 1_000))K"
        }
        return MoneyFormat.whole(store.checkingLimit)
    }

    private var goalLabel: String {
        if store.familySavings >= 2_000_000 { return "Goal $2M" }
        if let next = store.nextGoal {
            if next.target >= 1_000_000 {
                return "Goal $\(Int(next.target / 1_000_000))M"
            }
            if next.target >= 1_000 {
                return "Goal $\(Int(next.target / 1_000))K"
            }
            return "Goal \(MoneyFormat.whole(next.target))"
        }
        return "Goal reached"
    }
}

struct MoreView: View {
    @Binding var path: NavigationPath

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                ScreenHeader(title: "More", subtitle: "Accounts, contacts, and cash machines")
                moreRow("Transactions", "View the ledger", .transactions)
                moreRow("Pending", "Held over the limit", .pending)
                moreRow("ATM Finder", "Find a cash machine", .atm)
                moreRow("Perks", "Member discounts", .perks)
                moreRow("Contacts", "Add, rename, delete", .contacts)
                moreRow("Alerts", "Payments, requests, goals", .alerts)
                moreRow("Settings", "Name, reset, alerts", .settings)
            }
            .padding(18)
        }
        .background(BuckTheme.lavender)
        .navigationBarHidden(true)
    }

    private func moreRow(_ title: String, _ subtitle: String, _ route: BuckRoute) -> some View {
        Button {
            path.append(route)
        } label: {
            BuckCardSurface {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(BuckTheme.display(18, weight: .bold))
                            .foregroundStyle(BuckTheme.cream)
                        Text(subtitle)
                            .font(BuckTheme.body(13))
                            .foregroundStyle(BuckTheme.mute)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .foregroundStyle(BuckTheme.mute)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("more-\(title.lowercased())")
    }
}
