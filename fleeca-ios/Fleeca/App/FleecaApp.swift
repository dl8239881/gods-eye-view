import SwiftUI

@main
struct FleecaApp: App {
    @StateObject private var store = FleecaStore()

    init() {
        FeeNotifier.shared.configure()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .preferredColorScheme(.light)
                .onAppear {
                    if !ProcessInfo.processInfo.arguments.contains("-FleecaScreen") {
                        FeeNotifier.shared.requestPermission()
                    }
                }
        }
    }
}
