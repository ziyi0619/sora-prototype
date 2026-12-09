import SwiftUI

@main
struct SORAApp: App {
    @State private var walk = WalkStore(mode: DemoMode.current, surface: "phone")
    @State private var mom = MomStore(mode: DemoMode.current)
    @State private var friend = FriendStore(mode: DemoMode.current)

    var body: some Scene {
        WindowGroup {
            Group {
                switch DemoMode.current {
                case .mom: MomView(store: mom)
                case .friend: FriendView(store: friend)
                default: WalkerView(store: walk)
                }
            }
            .preferredColorScheme(.light)
        }
    }
}
