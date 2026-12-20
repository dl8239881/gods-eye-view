import SwiftUI

@main
struct BuckMeApp: App {
    @StateObject private var store = BuckStore()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .preferredColorScheme(.light)
                .onAppear {
                    BuckNotifier.shared.attach(store: store)
                    store.applyDueSimulatedAlerts()
                    let args = ProcessInfo.processInfo.arguments
                    if !args.contains("-BuckMeScreen") {
                        BuckNotifier.shared.requestPermissionIfNeeded(store: store)
                    }
                    BuckNotifier.shared.sync(with: store)
                }
        }
        .onChange(of: scenePhase) { phase in
            switch phase {
            case .active:
                store.applyDueSimulatedAlerts()
                BuckNotifier.shared.sync(with: store)
                BuckNotifier.shared.updateBadge(store.unreadAlertCount)
            case .background:
                BuckNotifier.shared.sync(with: store)
            default:
                break
            }
        }
    }
}
