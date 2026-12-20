import SwiftUI

enum BuckTab: String, CaseIterable, Identifiable {
    case home, pay, card, inbox, more

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: return "Home"
        case .pay: return "Pay"
        case .card: return "Card"
        case .inbox: return "Inbox"
        case .more: return "More"
        }
    }

    var symbol: String {
        switch self {
        case .home: return "house.fill"
        case .pay: return "arrow.up.right"
        case .card: return "creditcard.fill"
        case .inbox: return "tray.fill"
        case .more: return "ellipsis.circle.fill"
        }
    }
}

enum BuckRoute: Hashable {
    case checking
    case savings
    case pay
    case request
    case buckYourself
    case transactions
    case atm
    case perks
    case settings
    case contacts
}

struct RootView: View {
    @EnvironmentObject private var store: BuckStore
    @State private var tab: BuckTab = .home
    @State private var homePath = NavigationPath()
    @State private var morePath = NavigationPath()
    @State private var payPrefill: PayPrefill?
    @State private var screenshotReady = false

    var body: some View {
        ZStack {
            NeonBackground()
            VStack(spacing: 0) {
                Group {
                    switch tab {
                    case .home:
                        NavigationStack(path: $homePath) {
                            HomeView(path: $homePath)
                                .navigationDestination(for: BuckRoute.self) { route in
                                    destination(route)
                                }
                        }
                    case .pay:
                        NavigationStack {
                            PayHubView(prefill: payPrefill)
                        }
                    case .card:
                        CardWalletView()
                    case .inbox:
                        InboxView()
                    case .more:
                        NavigationStack(path: $morePath) {
                            MoreView(path: $morePath)
                                .navigationDestination(for: BuckRoute.self) { route in
                                    destination(route)
                                }
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                tabBar
            }
        }
        .onAppear(perform: applyScreenshotLaunchIfNeeded)
    }

    private var tabBar: some View {
        HStack {
            ForEach(BuckTab.allCases) { item in
                Button {
                    tab = item
                } label: {
                    VStack(spacing: 4) {
                        ZStack(alignment: .topTrailing) {
                            Image(systemName: item.symbol)
                                .font(.system(size: 18, weight: .semibold))
                            if item == .inbox, store.pendingRequests.count > 0 {
                                Text("\(store.pendingRequests.count)")
                                    .font(.system(size: 9, weight: .bold))
                                    .padding(4)
                                    .background(Circle().fill(BuckTheme.magenta))
                                    .offset(x: 8, y: -6)
                            }
                        }
                        Text(item.title.uppercased())
                            .font(BuckTheme.display(11))
                    }
                    .foregroundStyle(tab == item ? BuckTheme.teal : Color.white.opacity(0.45))
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(item.title)
                .accessibilityIdentifier("tab-\(item.rawValue)")
            }
        }
        .padding(.top, 10)
        .padding(.bottom, 8)
        .background(.ultraThinMaterial.opacity(0.35))
        .overlay(alignment: .top) {
            Rectangle().fill(Color.white.opacity(0.08)).frame(height: 1)
        }
    }

    @ViewBuilder
    private func destination(_ route: BuckRoute) -> some View {
        switch route {
        case .checking: CheckingView()
        case .savings: SavingsView()
        case .pay: PaySomeoneView()
        case .request: RequestPaymentView()
        case .buckYourself: BuckYourselfView()
        case .transactions: TransactionsView()
        case .atm: ATMFinderView()
        case .perks: PerksView()
        case .settings: SettingsView()
        case .contacts: ContactsView()
        }
    }

    private func applyScreenshotLaunchIfNeeded() {
        guard !screenshotReady else { return }
        screenshotReady = true
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-BuckMeReset") {
            store.reset()
        }
        guard let index = args.firstIndex(of: "-BuckMeScreen"), args.indices.contains(index + 1) else { return }
        let screen = args[index + 1]
        switch screen {
        case "home":
            tab = .home
        case "checking":
            tab = .home
            homePath.append(BuckRoute.checking)
        case "savings":
            tab = .home
            homePath.append(BuckRoute.savings)
        case "pay":
            tab = .pay
            payPrefill = PayPrefill(mode: .pay, step: .pick)
        case "payAmount":
            tab = .pay
            payPrefill = PayPrefill(mode: .pay, step: .amount)
        case "payConfirm":
            tab = .pay
            payPrefill = PayPrefill(mode: .pay, step: .confirm)
        case "paySuccess":
            tab = .pay
            payPrefill = PayPrefill(mode: .pay, step: .success)
        case "request":
            tab = .pay
            payPrefill = PayPrefill(mode: .request, step: .pick)
        case "requestAmount":
            tab = .pay
            payPrefill = PayPrefill(mode: .request, step: .amount)
        case "requestSuccess":
            tab = .pay
            payPrefill = PayPrefill(mode: .request, step: .success)
        case "buck":
            tab = .home
            homePath.append(BuckRoute.buckYourself)
        case "transactions":
            tab = .home
            homePath.append(BuckRoute.transactions)
        case "atm":
            tab = .home
            homePath.append(BuckRoute.atm)
        case "perks":
            tab = .home
            homePath.append(BuckRoute.perks)
        case "card":
            tab = .card
        case "cardBack":
            tab = .card
            UserDefaults.standard.set(true, forKey: "buckme.screenshot.cardBack")
        case "inbox":
            tab = .inbox
        case "settings":
            tab = .more
            morePath.append(BuckRoute.settings)
        case "contacts":
            tab = .more
            morePath.append(BuckRoute.contacts)
        default:
            break
        }
    }
}

struct PayPrefill: Equatable {
    enum Mode { case pay, request }
    enum Step { case pick, amount, confirm, success }
    var mode: Mode
    var step: Step
}
