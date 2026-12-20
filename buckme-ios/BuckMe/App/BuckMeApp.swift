import SwiftUI

@main
struct BuckMeApp: App {
    @StateObject private var store = BuckStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .preferredColorScheme(.dark)
        }
    }
}
