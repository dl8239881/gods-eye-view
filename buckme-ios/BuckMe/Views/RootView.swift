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
    case alerts
    case pending
}

struct RootView: View {
    @EnvironmentObject private var store: BuckStore
    @State private var tab: BuckTab = .home
    @State private var homePath = NavigationPath()
    @State private var morePath = NavigationPath()
    @State private var payPrefill: PayPrefill?
    @State private var screenshotReady = false
    @State private var showAlerts = false
    @State private var showSplash = true

    var body: some View {
        ZStack(alignment: .top) {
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

            if let banner = store.activeBanner {
                AlertBanner(
                    alert: banner,
                    onTap: {
                        store.dismissBanner()
                        showAlerts = true
                    },
                    onDismiss: { store.dismissBanner() }
                )
                .padding(.top, 8)
                .transition(.asymmetric(
                    insertion: .move(edge: .top).combined(with: .opacity),
                    removal: .opacity
                ))
                .onAppear { BuckHaptics.warning() }
            }
        }
        .animation(BuckMotion.reduceMotion ? .easeOut(duration: 0.15) : .spring(response: 0.38, dampingFraction: 0.62), value: store.activeBanner?.id)
        .sheet(isPresented: $showAlerts) {
            NavigationStack {
                NotificationsView()
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Close") { showAlerts = false }
                        }
                    }
            }
            .environmentObject(store)
        }
        .overlay {
            if showSplash {
                SplashView()
                    .transition(.opacity)
            }
        }
        .onAppear {
            applyScreenshotLaunchIfNeeded()
            let args = ProcessInfo.processInfo.arguments
            if args.contains("-BuckMeScreen"), !args.contains("splash") {
                showSplash = false
                return
            }
            let hold: UInt64 = args.contains("splash") ? 8_000_000_000 : 1_400_000_000
            Task {
                try? await Task.sleep(nanoseconds: hold)
                withAnimation(.easeOut(duration: 0.25)) { showSplash = false }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .buckMeOpenAlerts)) { _ in
            showAlerts = true
        }
    }

    private var tabBar: some View {
        HStack {
            ForEach(BuckTab.allCases) { item in
                Button {
                    BuckHaptics.tap()
                    withAnimation(BuckMotion.spring) { tab = item }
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
                    .foregroundStyle(tab == item ? BuckTheme.purple : BuckTheme.mute)
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(item.title)
                .accessibilityIdentifier("tab-\(item.rawValue)")
            }
        }
        .padding(.top, 10)
        .padding(.bottom, 8)
        .background(Color.white)
        .overlay(alignment: .top) {
            Rectangle().fill(BuckTheme.hairline).frame(height: 1)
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
        case .alerts: NotificationsView()
        case .pending: PendingTransactionsView()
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
        store.applyScreenshotDemo(screen)
        if screen == "splash" {
            showSplash = true
            tab = .home
            return
        }
        switch screen {
        case "home", "premium":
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
        case "pending":
            tab = .home
            homePath.append(BuckRoute.pending)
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
        case "alerts":
            tab = .home
            showAlerts = true
        case "banner":
            tab = .home
            store.showPreviewBanner()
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
