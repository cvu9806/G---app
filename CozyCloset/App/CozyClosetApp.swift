import SwiftUI

@main
struct CozyClosetApp: App {
    @StateObject private var store = GameStore()
    @StateObject private var router = Router()
    @StateObject private var ads = AdService()
    @StateObject private var purchases = PurchaseService()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(router)
                .environmentObject(ads)
                .environmentObject(purchases)
                .preferredColorScheme(.light)
                .task {
                    purchases.start(store: store)
                    router.applyLaunchArguments()
                }
        }
    }
}
