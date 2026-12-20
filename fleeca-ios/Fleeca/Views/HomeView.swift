import SwiftUI
import UIKit

struct HomeView: View {
    @EnvironmentObject private var store: FleecaStore

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                topBar
                hero
                actions
                ledger
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .background(FleecaTheme.paper.ignoresSafeArea())
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            FleecaMark(size: 34)
            FleecaWordmark(color: FleecaTheme.ink, size: 18)
            Spacer()
            iconButton("square.grid.2x2") {
                store.presentedSheet = .services
            }
            Button {
                FleecaHaptics.tap()
                store.presentedSheet = .notifications
            } label: {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: "bell")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(FleecaTheme.ink)
                        .frame(width: 38, height: 38)
                        .background(FleecaTheme.surface)
                        .clipShape(Circle())
                        .shadow(color: Color.black.opacity(0.05), radius: 8, y: 3)
                    if store.unreadCount > 0 {
                        Text(store.unreadCount > 9 ? "9+" : "\(store.unreadCount)")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 1)
                            .background(FleecaTheme.badge)
                            .clipShape(Capsule())
                            .offset(x: 4, y: -3)
                    }
                }
            }
            .buttonStyle(.plain)
        }
    }

    private func iconButton(_ symbol: String, action: @escaping () -> Void) -> some View {
        Button {
            FleecaHaptics.tap()
            action()
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(FleecaTheme.ink)
                .frame(width: 38, height: 38)
                .background(FleecaTheme.surface)
                .clipShape(Circle())
                .shadow(color: Color.black.opacity(0.05), radius: 8, y: 3)
        }
        .buttonStyle(.plain)
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Free Money Checking ··\(store.accountLast4)")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundColor(.white.opacity(0.78))
                Spacer()
                Text("FEES PENDING")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .tracking(1.1)
                    .foregroundColor(.white.opacity(0.7))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.white.opacity(0.12))
                    .clipShape(Capsule())
            }

            RollingBalanceText(
                value: store.balance,
                font: .system(size: 44, weight: .heavy, design: .rounded).monospacedDigit()
            )
            .onLongPressGesture {
                FleecaHaptics.press()
                store.presentedSheet = .editBalance
            }

            Text("Available balance")
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.white.opacity(0.62))

            Button {
                FleecaHaptics.tap()
                store.selectedTab = .cards
            } label: {
                HStack(spacing: 12) {
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [FleecaTheme.gold, Color(red: 0.62, green: 0.48, blue: 0.27)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 28, height: 20)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(store.cardFrozen ? "Debit frozen" : "Fleeca Debit")
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                        Text("•••• \(store.accountLast4)")
                            .font(.system(size: 12, weight: .medium).monospacedDigit())
                            .opacity(0.75)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .opacity(0.7)
                }
                .foregroundColor(.white)
                .padding(12)
                .background(Color.white.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .buttonStyle(PressScaleStyle())
        }
        .padding(20)
        .background(
            ZStack(alignment: .topTrailing) {
                FleecaTheme.heroGradient
                Circle()
                    .fill(Color.white.opacity(0.08))
                    .frame(width: 180, height: 180)
                    .offset(x: 50, y: -70)
                Circle()
                    .stroke(Color.white.opacity(0.08), lineWidth: 18)
                    .frame(width: 120, height: 120)
                    .offset(x: 36, y: 88)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .shadow(color: FleecaTheme.vault.opacity(0.28), radius: 22, y: 12)
    }

    private var actions: some View {
        HStack(spacing: 10) {
            CircleAction(title: "Send", symbol: "arrow.up.right") {
                store.presentedSheet = .send
            }
            CircleAction(title: "Pay", symbol: "creditcard") {
                store.presentedSheet = .pay
            }
            CircleAction(title: store.cardFrozen ? "Unfreeze" : "Freeze", symbol: store.cardFrozen ? "sun.max" : "snowflake") {
                store.selectedTab = .cards
                if store.cardFrozen {
                    store.requestUnfreeze()
                } else {
                    store.freezeCard()
                }
            }
            CircleAction(title: "Branches", symbol: "building.columns") {
                store.selectedTab = .branches
            }
        }
    }

    private var ledger: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Today")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundColor(FleecaTheme.ink)
                Spacer()
                Button("See all fees") {
                    FleecaHaptics.tap()
                    store.selectedTab = .fees
                }
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundColor(FleecaTheme.fleeca)
            }

            VStack(spacing: 0) {
                ForEach(store.todayTransactions) { entry in
                    TransactionRow(entry: entry)
                        .transition(.move(edge: .top).combined(with: .opacity))
                    if entry.id != store.todayTransactions.last?.id {
                        Divider().background(FleecaTheme.hairline)
                    }
                }
                .animation(.spring(response: 0.4, dampingFraction: 0.86), value: store.todayTransactions.map(\.id))
            }
            .padding(.horizontal, 14)
            .background(FleecaTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .shadow(color: Color.black.opacity(0.04), radius: 14, y: 6)
        }
    }
}

struct RoundedCorner: Shape {
    var radius: CGFloat
    var corners: UIRectCorner

    func path(in rect: CGRect) -> Path {
        Path(UIBezierPath(
            roundedRect: rect,
            byRoundingCorners: corners,
            cornerRadii: CGSize(width: radius, height: radius)
        ).cgPath)
    }
}

struct EditBalanceView: View {
    @EnvironmentObject private var store: FleecaStore
    @State private var text = ""

    var body: some View {
        SheetChrome(title: "Available balance", onClose: { store.presentedSheet = nil }) {
            VStack(alignment: .leading, spacing: 16) {
                Text("Available balance · fees pending")
                    .font(.system(size: 14))
                    .foregroundColor(FleecaTheme.muted)
                TextField("0.00", text: $text)
                    .keyboardType(.decimalPad)
                    .font(.system(size: 32, weight: .bold, design: .rounded).monospacedDigit())
                    .padding()
                    .background(FleecaTheme.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                PrimaryButton(title: "Update balance") {
                    let cleaned = text.replacingOccurrences(of: "$", with: "").replacingOccurrences(of: ",", with: "")
                    if let value = Double(cleaned) {
                        store.setBalance(value)
                        FleecaHaptics.success()
                    } else {
                        FleecaHaptics.error()
                    }
                    store.presentedSheet = nil
                }
                Spacer()
            }
            .padding(20)
            .onAppear {
                text = String(format: "%.2f", store.balance)
            }
        }
    }
}
