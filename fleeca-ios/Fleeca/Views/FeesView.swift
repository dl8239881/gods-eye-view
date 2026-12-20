import SwiftUI

struct FeesView: View {
    @EnvironmentObject private var store: FleecaStore
    var asSheet: Bool = false

    var body: some View {
        Group {
            if asSheet {
                SheetChrome(title: "Fees", onClose: { store.presentedSheet = nil }) {
                    list
                }
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Fees")
                        .font(.system(size: 32, weight: .heavy, design: .rounded))
                        .foregroundColor(FleecaTheme.ink)
                        .padding(.horizontal, 20)
                        .padding(.top, 16)
                    Text("Every charge, itemised.")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(FleecaTheme.muted)
                        .padding(.horizontal, 20)
                        .padding(.bottom, 8)
                    list
                }
                .background(FleecaTheme.paper.ignoresSafeArea())
            }
        }
    }

    private var list: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                schedule
                VStack(spacing: 0) {
                    ForEach(store.transactions) { entry in
                        TransactionRow(entry: entry)
                        if entry.id != store.transactions.last?.id {
                            Divider().background(FleecaTheme.hairline)
                        }
                    }
                }
                .padding(.horizontal, 14)
                .background(FleecaTheme.surface)
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .shadow(color: Color.black.opacity(0.04), radius: 14, y: 6)
            }
            .padding(20)
        }
    }

    private var schedule: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Award-winning fee schedule")
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundColor(FleecaTheme.fleeca)
            feeLine("Monthly maintenance", "$12.00")
            feeLine("Paper statement", "$3.00")
            feeLine("ATM fee", "$2.50")
            feeLine("Notification fee", "$0.08")
            feeLine("Card freeze", "$1.50")
            feeLine("Card unfreeze", "$2.50")
            feeLine("Card replacement", "$25.00")
            feeLine("Safe deposit box 167", "$167.00 / year")
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(FleecaTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: Color.black.opacity(0.04), radius: 14, y: 6)
    }

    private func feeLine(_ name: String, _ amount: String) -> some View {
        HStack {
            Text(name)
                .foregroundColor(FleecaTheme.ink)
            Spacer()
            Text(amount)
                .foregroundColor(FleecaTheme.muted)
                .monospacedDigit()
        }
        .font(.system(size: 14, weight: .medium))
    }
}
