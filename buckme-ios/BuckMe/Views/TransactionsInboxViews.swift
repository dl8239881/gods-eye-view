import SwiftUI

struct TransactionsView: View {
    @EnvironmentObject private var store: BuckStore
    @State private var filter = "All"

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ScreenHeader(title: "Transactions", subtitle: "Filter: \(filter)")
                .padding(.horizontal, 18)
                .padding(.top, 8)
            Picker("Filter", selection: $filter) {
                Text("All").tag("All")
                Text("In").tag("In")
                Text("Out").tag("Out")
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 18)

            ScrollView {
                LazyVStack(spacing: 10) {
                    ForEach(filtered) { entry in
                        BuckCardSurface {
                            HStack {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(entry.title.uppercased())
                                        .font(BuckTheme.display(18))
                                        .foregroundStyle(BuckTheme.cream)
                                    Text(entry.subtitle)
                                        .font(BuckTheme.body(13))
                                        .foregroundStyle(BuckTheme.mute)
                                    Text(entry.date.formatted(date: .abbreviated, time: .shortened))
                                        .font(BuckTheme.body(11))
                                        .foregroundStyle(Color.white.opacity(0.35))
                                }
                                Spacer()
                                VStack(alignment: .trailing, spacing: 4) {
                                    Text(MoneyFormat.signed(entry.amount))
                                        .font(BuckTheme.display(18))
                                        .foregroundStyle(entry.amount >= 0 ? BuckTheme.success : BuckTheme.pink)
                                    if entry.pending {
                                        Text("PENDING")
                                            .font(BuckTheme.display(11))
                                            .foregroundStyle(BuckTheme.gold)
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(18)
            }
        }
        .background(NeonBackground())
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarHidden(false)
    }

    private var filtered: [LedgerEntry] {
        switch filter {
        case "In": return store.transactions.filter { $0.amount >= 0 }
        case "Out": return store.transactions.filter { $0.amount < 0 }
        default: return store.transactions
        }
    }
}

struct InboxView: View {
    @EnvironmentObject private var store: BuckStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                ScreenHeader(title: "Inbox", subtitle: "Requests in and out")
                if store.requests.isEmpty {
                    Text("No requests yet.")
                        .font(BuckTheme.body(15))
                        .foregroundStyle(BuckTheme.mute)
                }
                ForEach(store.requests) { request in
                    requestCard(request)
                }
            }
            .padding(18)
        }
        .background(NeonBackground())
    }

    private func requestCard(_ request: PaymentRequest) -> some View {
        BuckCardSurface(highlighted: request.status == .pending) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    ContactAvatar(name: request.contactName, size: 38)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(request.contactName.uppercased())
                            .font(BuckTheme.display(18))
                            .foregroundStyle(BuckTheme.cream)
                        Text(request.direction == .incoming ? "ASKING YOU" : "YOU ASKED")
                            .font(BuckTheme.display(12))
                            .foregroundStyle(BuckTheme.teal)
                    }
                    Spacer()
                    Text(MoneyFormat.string(request.amount))
                        .font(BuckTheme.display(20))
                        .foregroundStyle(BuckTheme.gold)
                }
                if !request.note.isEmpty {
                    Text(request.note)
                        .font(BuckTheme.body(14))
                        .foregroundStyle(BuckTheme.mute)
                }
                Text(request.status.rawValue.uppercased())
                    .font(BuckTheme.display(12))
                    .foregroundStyle(statusColor(request.status))

                if request.status == .pending {
                    HStack(spacing: 10) {
                        if request.direction == .incoming {
                            BuckPrimaryButton(title: "Pay") {
                                _ = store.payIncoming(request)
                            }
                        } else {
                            BuckPrimaryButton(title: "Mark Paid") {
                                store.markOutgoingPaid(request)
                            }
                        }
                        BuckGhostButton(title: "Decline") {
                            store.decline(request)
                        }
                    }
                }
            }
        }
    }

    private func statusColor(_ status: RequestStatus) -> Color {
        switch status {
        case .pending: return BuckTheme.gold
        case .paid: return BuckTheme.success
        case .declined: return BuckTheme.danger
        }
    }
}
