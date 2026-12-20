import SwiftUI

@main
struct FleecaApp: App {
    @StateObject private var store = FleecaStore()
    @Environment(\.scenePhase) private var scenePhase

    init() {
        FeeNotifier.shared.configure()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .onAppear {
                    let args = ProcessInfo.processInfo.arguments
                    let screenshotLaunch = args.contains("-FleecaScreen") || args.contains("-FleecaHoldSplash")
                    if !screenshotLaunch || args.contains("-FleecaNotifyDemo") {
                        store.requestNotificationPermission()
                    }
                    store.refreshNotificationStatus()
                }
        }
        .onChange(of: scenePhase) { phase in
            if phase == .active {
                store.handleAppBecameActive()
            }
        }
    }
}
