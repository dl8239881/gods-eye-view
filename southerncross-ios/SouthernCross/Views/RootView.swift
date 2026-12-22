import SwiftUI

struct RootView: View {
    @EnvironmentObject private var store: BankStore
    @EnvironmentObject private var lock: LockController
    @EnvironmentObject private var wallet: WalletPassController
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack(alignment: .top) {
            Group {
                if store.showSplash {
                    SplashView()
                        .transition(.opacity)
                } else if lock.needsPINSetup {
                    PINSetupView()
                } else if lock.isLocked {
                    LockScreenView()
                } else if store.hasCompletedOnboarding {
                    MainTabs()
                } else {
                    OnboardingView()
                }
            }

            if let banner = store.inAppBanner, !store.showSplash, !lock.isLocked {
                InAppBannerView(banner: banner)
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .zIndex(2)
            }

            if lock.privacyCover && !store.showSplash {
                PrivacyCoverView()
                    .zIndex(3)
            }

            if let goal = store.celebrationGoal, !store.showSplash, !lock.isLocked {
                CelebrationOverlay(goal: goal) {
                    store.celebrationGoal = nil
                }
                .zIndex(4)
            }
        }
        .animation(reduceMotion ? nil : .spring(response: 0.45, dampingFraction: 0.86), value: store.showSplash)
        .animation(reduceMotion ? nil : .spring(response: 0.4, dampingFraction: 0.84), value: store.inAppBanner?.id)
        .sheet(item: $store.presentedSheet) { sheet in
            sheetView(sheet)
        }
        .sheet(isPresented: $wallet.showAddPass) {
            if let pass = wallet.pendingPass {
                AddPassSheet(pass: pass) {
                    wallet.showAddPass = false
                }
            }
        }
        .onAppear {
            guard store.showSplash else { return }
            if ProcessInfo.processInfo.arguments.contains("-SCBHoldSplash") { return }
            let delay = reduceMotion ? 0.35 : 1.4
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                store.showSplash = false
            }
        }
    }

    @ViewBuilder
    private func sheetView(_ sheet: BankStore.AppSheet) -> some View {
        switch sheet {
        case .pay: PayFlowView(mode: .pay)
        case .request: PayFlowView(mode: .request)
        case .transfer: TransferView()
        case .inbox: InboxView()
        case .notifications: NotificationsView()
        case .settings: SettingsView()
        case .editAccount(let id): EditAccountView(accountId: id)
        case .contacts: ContactsImportView()
        case .insights: InsightsView()
        case .branches: BranchesView()
        case .scheduled: ScheduledView()
        case .wallet: WalletSettingsView()
        case .alerts: AlertsView()
        case .searchTx: TransactionSearchView()
        case .goals: GoalsView()
        case .roundUps: RoundUpHistoryView()
        case .widgets: WidgetGalleryView()
        }
    }
}

struct MainTabs: View {
    @EnvironmentObject private var store: BankStore

    var body: some View {
        VStack(spacing: 0) {
            Group {
                switch store.selectedTab {
                case .home: HomeView()
                case .pay: PayHubView()
                case .invest: InvestView()
                case .card: CardsView()
                case .more: MoreView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            HStack {
                ForEach(AppTab.allCases) { tab in
                    Button {
                        SCBHaptics.select()
                        store.selectedTab = tab
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: tab.symbol)
                                .font(.system(size: 16, weight: .semibold))
                            Text(tab.title)
                                .font(.system(size: 10, weight: .semibold))
                        }
                        .foregroundColor(store.selectedTab == tab ? SCBTheme.gold : SCBTheme.muted)
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.top, 10)
            .padding(.bottom, 8)
            .background(SCBTheme.surface.ignoresSafeArea(edges: .bottom))
            .overlay(Rectangle().fill(SCBTheme.hairline).frame(height: 1), alignment: .top)
        }
        .background(SCBTheme.paper.ignoresSafeArea())
    }
}
