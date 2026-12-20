import SwiftUI

struct AlertBanner: View {
    var alert: BuckAlert
    var onTap: () -> Void
    var onDismiss: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                BuckLogoMark(size: 32)
                VStack(alignment: .leading, spacing: 2) {
                    Text(alert.title.uppercased())
                        .font(BuckTheme.display(12))
                        .foregroundStyle(BuckTheme.teal)
                    Text(alert.body)
                        .font(BuckTheme.body(14))
                        .foregroundStyle(BuckTheme.cream)
                        .lineLimit(2)
                }
                Spacer()
                Button(action: onDismiss) {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(BuckTheme.mute)
                }
                .buttonStyle(.plain)
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(BuckTheme.panel.opacity(0.96))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(BuckTheme.sunset, lineWidth: 1.2)
                    )
            )
            .shadow(color: BuckTheme.magenta.opacity(0.35), radius: 16, y: 8)
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 14)
        .accessibilityIdentifier("alert-banner")
    }
}

struct NotificationsView: View {
    @EnvironmentObject private var store: BuckStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                ScreenHeader(title: "Alerts", subtitle: "BuckMe activity")
                if store.alerts.isEmpty {
                    Text("No alerts yet.")
                        .font(BuckTheme.body(15))
                        .foregroundStyle(BuckTheme.mute)
                }
                ForEach(store.alerts) { alert in
                    BuckCardSurface(highlighted: !alert.read) {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: icon(for: alert.kind))
                                .foregroundStyle(alert.read ? BuckTheme.mute : BuckTheme.teal)
                                .frame(width: 24)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(alert.body)
                                    .font(BuckTheme.body(15))
                                    .foregroundStyle(BuckTheme.cream)
                                Text(alert.date.formatted(date: .abbreviated, time: .shortened))
                                    .font(BuckTheme.body(12))
                                    .foregroundStyle(BuckTheme.mute)
                            }
                            Spacer()
                            if !alert.read {
                                Circle().fill(BuckTheme.magenta).frame(width: 8, height: 8)
                            }
                        }
                    }
                }
            }
            .padding(18)
        }
        .background(NeonBackground())
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarHidden(false)
        .onAppear { store.markAlertsRead() }
        .accessibilityIdentifier("alerts-list")
    }

    private func icon(for kind: AlertKind) -> String {
        switch kind {
        case .paymentIn: return "arrow.down.left"
        case .paymentOut: return "arrow.up.right"
        case .requestIn, .requestOut: return "tray.fill"
        case .savingsGoal: return "flag.fill"
        case .pendingLimit: return "exclamationmark.circle.fill"
        case .simulated: return "bell.fill"
        }
    }
}
