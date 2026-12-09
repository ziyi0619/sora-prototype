import SwiftUI

@main
struct SORAApp: App {
    @State private var walk = WalkStore(mode: DemoMode.current, surface: "phone")
    @State private var mom = MomStore(mode: DemoMode.current)

    var body: some Scene {
        WindowGroup {
            Group {
                if DemoMode.current == .mom {
                    MomView(store: mom)
                } else {
                    WalkerView(store: walk)
                }
            }
            .preferredColorScheme(.light)
        }
    }
}
