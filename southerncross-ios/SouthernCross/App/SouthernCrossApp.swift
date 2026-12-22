import SwiftUI
import UIKit

@main
struct SouthernCrossApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var store = BankStore.shared
    @StateObject private var market = MarketStore.shared
    @StateObject private var lock = LockController()
    @StateObject private var wallet = WalletPassController.shared
    @Environment(\.scenePhase) private var scenePhase

    init() {
        SCBNotifier.shared.configure()
        MarketStore.shared.attach(bank: BankStore.shared)
        MarketRefreshScheduler.register()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(market)
                .environmentObject(lock)
                .environmentObject(wallet)
                .onAppear {
                    store.refreshNotificationStatus()
                    store.handleBecameActive()
                    market.startAlertTimer()
                    WidgetBridge.publish(bank: store, market: market)
                }
        }
        .onChange(of: scenePhase) { phase in
            lock.handleScenePhase(phase)
            if phase == .active {
                store.handleBecameActive()
                market.startAlertTimer()
            } else if phase == .background {
                store.handleEnteredBackground()
                market.stopAlertTimer()
            }
        }
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate {}
