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
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(market)
                .environmentObject(lock)
                .environmentObject(wallet)
                .onAppear {
                    let args = ProcessInfo.processInfo.arguments
                    let screenshot = args.contains("-SCBScreen") || args.contains("-SCBHoldSplash")
                    if !screenshot {
                        store.requestNotificationPermission()
                    }
                    store.refreshNotificationStatus()
                    store.handleBecameActive()
                }
        }
        .onChange(of: scenePhase) { phase in
            lock.handleScenePhase(phase)
            if phase == .active {
                store.handleBecameActive()
            }
        }
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate {}
