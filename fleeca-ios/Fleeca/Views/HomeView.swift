import SwiftUI
import UIKit

struct HomeView: View {
    @EnvironmentObject private var store: FleecaStore

    var body: some View {
        VStack(spacing: 0) {
            header
            ledger
        }
        .background(FleecaTheme.paper)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                FleecaWordmark(color: .white, size: 20)
                Spacer()
                Button {
                    FleecaHaptics.tap()
                    store.presentedSheet = .services
                } label: {
                    Image(systemName: "square.grid.2x2")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 34, height: 34)
                        .background(Color.white.opacity(0.15))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                Button {
                    FleecaHaptics.tap()
                    store.presentedSheet = .notifications
                } label: {
                    ZStack(alignment: .topTrailing) {
                        Image(systemName: "bell")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(width: 34, height: 34)
                            .background(Color.white.opacity(0.15))
                            .clipShape(Circle())
                        if store.unreadCount > 0 {
                            Text(store.unreadCount > 9 ? "9+" : "\(store.unreadCount)")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 4)
                                .padding(.vertical, 1)
                                .background(FleecaTheme.badge)
                                .clipShape(Capsule())
                                .offset(x: 6, y: -4)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 8)

            Text("Free Money Checking ··\(store.accountLast4)")
                .font(.system(size: 13))
                .foregroundColor(.white.opacity(0.7))
                .padding(.top, 22)

            RollingBalanceText(value: store.balance)
                .padding(.top, 4)
                .onLongPressGesture {
                    FleecaHaptics.press()
                    store.presentedSheet = .editBalance
                }

            Text("Available balance · fees pending")
                .font(.system(size: 13))
                .foregroundColor(.white.opacity(0.6))
                .padding(.top, 4)

            HStack(spacing: 8) {
                CircleAction(title: "Send", symbol: "arrow.right") {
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
            .padding(.top, 20)
            .padding(.bottom, 28)
        }
        .padding(.horizontal, 22)
        .background(FleecaTheme.headerGradient.ignoresSafeArea(edges: .top))
    }

    private var ledger: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Today")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(FleecaTheme.ink)
                Spacer()
                Button("See all fees") {
                    store.selectedTab = .fees
                }
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(FleecaTheme.fleeca)
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)

            ScrollView {
                VStack(spacing: 0) {
                    ForEach(store.todayTransactions) { entry in
                        TransactionRow(entry: entry)
                            .transition(.move(edge: .top).combined(with: .opacity))
                        Divider().background(FleecaTheme.ink.opacity(0.05))
                    }
                    .animation(.spring(response: 0.4, dampingFraction: 0.86), value: store.todayTransactions.map(\.id))
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 16)
            }
        }
        .background(
            FleecaTheme.bone
                .clipShape(RoundedCorner(radius: 24, corners: [.topLeft, .topRight]))
        )
        .offset(y: -18)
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
                    .foregroundColor(FleecaTheme.ink.opacity(0.55))
                TextField("0.00", text: $text)
                    .keyboardType(.decimalPad)
                    .font(.system(size: 32, weight: .bold).monospacedDigit())
                    .padding()
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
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
