import SwiftUI

struct RootView: View {
    @EnvironmentObject private var store: FleecaStore

    var body: some View {
        Group {
            if store.hasCompletedOnboarding {
                MainTabs()
            } else {
                OnboardingView()
            }
        }
        .sheet(item: $store.presentedSheet) { sheet in
            sheetView(sheet)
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
                    .buttonStyle(.plain)
                }
            }
            .padding(.top, 10)
            .padding(.bottom, 8)
            .background(FleecaTheme.bone.opacity(0.96))
            .overlay(alignment: .top) {
                Rectangle()
                    .fill(FleecaTheme.ink.opacity(0.06))
                    .frame(height: 1)
            }
        }
        .background(FleecaTheme.paper.ignoresSafeArea())
        .ignoresSafeArea(.keyboard)
    }
}
