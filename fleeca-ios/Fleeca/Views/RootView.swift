import SwiftUI

struct RootView: View {
    @EnvironmentObject private var store: FleecaStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack(alignment: .top) {
            Group {
                if store.showSplash {
                    SplashView()
                        .transition(.opacity)
                } else if store.hasCompletedOnboarding {
                    MainTabs()
                        .transition(.opacity.combined(with: .scale(scale: 0.98)))
                } else {
                    OnboardingView()
                        .transition(.opacity)
                }
            }

            if let banner = store.inAppBanner, !store.showSplash {
                InAppBannerView(banner: banner)
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .zIndex(2)
            }
        }
        .animation(reduceMotion ? nil : .spring(response: 0.45, dampingFraction: 0.86), value: store.showSplash)
        .animation(reduceMotion ? nil : .spring(response: 0.4, dampingFraction: 0.84), value: store.inAppBanner?.id)
        .sheet(item: $store.presentedSheet) { sheet in
            sheetView(sheet)
        }
        .alert("Unfreeze card?", isPresented: $store.unfreezeConfirmVisible) {
            Button("Unfreeze · $2.50") {
                store.confirmUnfreeze()
            }
            Button("Keep frozen", role: .cancel) {
                store.cancelUnfreeze()
            }
        } message: {
            Text("The freeze was $1.50. The thaw is $2.50. Your card comes back on immediately.")
        }
        .onAppear {
            guard store.showSplash else { return }
            let delay = reduceMotion ? 0.4 : 1.35
            if ProcessInfo.processInfo.arguments.contains("-FleecaHoldSplash") {
                return
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                store.showSplash = false
            }
        }
    }

    @ViewBuilder
    private func sheetView(_ sheet: FleecaStore.AppSheet) -> some View {
        switch sheet {
        case .pay:
            PayFlowView(mode: .pay)
        case .send:
            PayFlowView(mode: .send)
        case .request:
            PayFlowView(mode: .request)
        case .notifications:
            NotificationsView()
        case .settings:
            SettingsView()
        case .advisor:
            AdvisorView()
        case .boxes:
            SafeDepositView()
        case .credit:
            CreditCardView()
        case .welcome:
            OnboardingView(asSheet: true)
        case .editBalance:
            EditBalanceView()
        case .fees:
            FeesView(asSheet: true)
        case .services:
            ServicesView()
        case .spendingLimit:
            SpendingLimitView()
        }
    }
}

struct MainTabs: View {
    @EnvironmentObject private var store: FleecaStore

    var body: some View {
        VStack(spacing: 0) {
            Group {
                switch store.selectedTab {
                case .home: HomeView()
                case .cards: CardsView()
                case .fees: FeesView()
                case .branches: BranchesView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            HStack {
                ForEach(AppTab.allCases) { tab in
                    Button {
                        FleecaHaptics.select()
                        store.selectedTab = tab
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: tab.symbol)
                                .font(.system(size: 18, weight: .semibold))
                            Text(tab.title)
                                .font(.system(size: 11, weight: .medium))
                        }
                        .foregroundColor(store.selectedTab == tab ? FleecaTheme.fleeca : FleecaTheme.ink.opacity(0.4))
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(PressScaleStyle())
                }
            }
            .padding(.top, 10)
            .padding(.bottom, 8)
            .background(.ultraThinMaterial)
            .overlay(alignment: .top) {
                Rectangle()
                    .fill(FleecaTheme.hairline)
                    .frame(height: 1)
            }
        }
        .background(FleecaTheme.paper.ignoresSafeArea())
        .ignoresSafeArea(.keyboard)
    }
}
