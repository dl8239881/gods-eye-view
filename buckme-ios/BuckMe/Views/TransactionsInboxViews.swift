import SwiftUI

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
                    ContactAvatar(
                        name: request.contactName,
                        size: 38,
                        palette: abs(request.contactName.hashValue % 8)
                    )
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
                                if !store.payIncoming(request) {
                                    BuckHaptics.error()
                                }
                            }
                        } else {
                            BuckPrimaryButton(title: "Mark Paid") {
                                store.markOutgoingPaid(request)
                            }
                        }
                        BuckGhostButton(title: "Decline") {
                            BuckHaptics.error()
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
