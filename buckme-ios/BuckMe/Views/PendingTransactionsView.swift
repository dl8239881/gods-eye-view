import SwiftUI

struct PendingTransactionsView: View {
    @EnvironmentObject private var store: BuckStore
    @Environment(\.dismiss) private var dismiss
    @State private var selectedID: UUID?

    var body: some View {
        VStack(spacing: 0) {
            IFruitHeader(
                title: "Pending Transaction",
                bar: BuckTheme.danger,
                titleColor: .white,
                chevronColor: .white,
                onBack: { dismiss() }
            )
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Pending")
                        .font(BuckTheme.body(14, weight: .semibold))
                        .foregroundStyle(BuckTheme.mute)
                        .padding(.top, 8)

                    ForEach(pendingRows) { entry in
                        pendingCard(entry)
                    }

                    Text("All")
                        .font(BuckTheme.body(14, weight: .semibold))
                        .foregroundStyle(BuckTheme.mute)
                        .padding(.top, 8)

                    ForEach(store.transactions.filter { !$0.pending }.prefix(6)) { entry in
                        allRow(entry)
                    }
                }
                .padding(16)
            }
        }
        .background(BuckTheme.lavender)
        .navigationBarHidden(true)
        .onAppear { selectedID = pendingRows.first?.id }
    }

    private var pendingRows: [LedgerEntry] {
        let rows = store.pendingEntries
        if rows.isEmpty, store.pendingIncoming > 0 {
            return [
                LedgerEntry(title: "Randy", subtitle: "Pending transfer", amount: store.pendingIncoming, kind: .paymentIn, pending: true)
            ]
        }
        return rows
    }

    private func pendingCard(_ entry: LedgerEntry) -> some View {
        Button {
            selectedID = entry.id
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 10) {
                    ContactAvatar(name: entry.title, size: 36, palette: abs(entry.title.hashValue % 8))
                    Text(entry.title)
                        .font(BuckTheme.body(16, weight: .semibold))
                        .foregroundStyle(BuckTheme.cream)
                    Spacer()
                }
                Rectangle().fill(BuckTheme.hairline).frame(height: 1)
                HStack(spacing: 8) {
                    Image(systemName: "clock")
                        .foregroundStyle(BuckTheme.purple)
                    Text(MoneyFormat.signed(entry.amount))
                        .font(BuckTheme.display(18, weight: .bold))
                        .foregroundStyle(BuckTheme.purple)
                    Spacer()
                }
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.white)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(selectedID == entry.id ? Color.black.opacity(0.75) : BuckTheme.cardBorder, lineWidth: selectedID == entry.id ? 2 : 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }

    private func allRow(_ entry: LedgerEntry) -> some View {
        HStack(spacing: 12) {
            transactionIcon(entry)
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.title)
                    .font(BuckTheme.body(16, weight: .semibold))
                    .foregroundStyle(BuckTheme.cream)
                Text(MoneyFormat.signed(entry.amount))
                    .font(BuckTheme.body(15, weight: .semibold))
                    .foregroundStyle(entry.amount >= 0 ? BuckTheme.purple : BuckTheme.cream)
            }
            Spacer()
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(BuckTheme.cardBorder, lineWidth: 1)
                )
        )
    }
}

struct TransactionsView: View {
    @EnvironmentObject private var store: BuckStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            IFruitHeader(title: "Transactions", onBack: { dismiss() })
            ScrollView {
                LazyVStack(spacing: 10) {
                    ForEach(store.transactions.filter { !$0.pending }) { entry in
                        HStack(spacing: 12) {
                            transactionIcon(entry)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(entry.title)
                                    .font(BuckTheme.body(16, weight: .semibold))
                                    .foregroundStyle(BuckTheme.cream)
                                Text(MoneyFormat.signed(entry.amount))
                                    .font(BuckTheme.body(15, weight: .semibold))
                                    .foregroundStyle(entry.amount >= 0 ? BuckTheme.purple : BuckTheme.cream)
                            }
                            Spacer()
                        }
                        .padding(14)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(Color.white)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .stroke(BuckTheme.cardBorder, lineWidth: 1)
                                )
                        )
                        .transition(.move(edge: .top).combined(with: .opacity))
                    }
                }
                .padding(16)
                .animation(BuckMotion.spring, value: store.transactions.map(\.id))
            }
            .refreshable {
                BuckHaptics.tap()
            }
        }
        .background(BuckTheme.lavender)
        .navigationBarHidden(true)
    }
}

@ViewBuilder
func transactionIcon(_ entry: LedgerEntry) -> some View {
    let title = entry.title.lowercased()
    ZStack {
        Circle().fill(BuckTheme.lavender)
        if title.contains("buckme") {
            SpeedyBuckMark(size: 18, color: BuckTheme.purple)
        } else if title.contains("unknown") {
            Text("…")
                .font(BuckTheme.display(18, weight: .bold))
                .foregroundStyle(BuckTheme.purple)
        } else if title.contains("atm") || entry.amount >= 0 {
            ContactAvatar(name: entry.title, size: 34, palette: abs(entry.title.hashValue % 8))
        } else {
            Image(systemName: "cart.fill")
                .foregroundStyle(BuckTheme.purple)
        }
    }
    .frame(width: 36, height: 36)
}
