import SwiftUI

// MARK: - The tab bar: Home, Protect, Circle and You (kit "5.0 / Tab bar" 918:20632)

/// The four tabs. The walk itself lives on Home: the tab bar slides away while she walks.
enum MainTab: Hashable { case home, protect, circle, you }

extension Router {
    /// The tab that shows a root screen, if it's one of the tabs.
    var tab: MainTab {
        switch screen {
        case .circle: return .circle
        case .you: return .you
        case .protect: return .protect
        default: return .home
        }
    }

    func select(_ tab: MainTab) {
        switch tab {
        case .home: screen = .home
        case .protect: screen = .protect
        case .circle: screen = .circle
        case .you: screen = .you
        }
    }
}

/// The app's tabs, in real iOS 26 chrome: a Liquid Glass tab bar that minimizes as she scrolls,
/// with the start-walk button as its bottom accessory ("5.0 / Tab bar accessory" 918:20687).
struct MainTabs<P: View, C: View, Y: View>: View {
    @Bindable var router: Router
    var walk: WalkModel
    var midnight: Bool
    @ViewBuilder var protect: P
    @ViewBuilder var circle: C
    @ViewBuilder var you: Y

    /// While she walks (from the tap on Start to Done on Home safe) only the walk is on screen; so
    /// too while 2.1, Choose tonight or New mode is up over Home.
    private var walking: Bool {
        router.tab == .home && (walk.screen != .pick || walk.pickOpen || walk.chooseOpen || walk.newModeShown)
    }

    var body: some View {
        TabView(selection: Binding(get: { router.tab }, set: { router.select($0) })) {
            Tab("Home", systemImage: "house", value: MainTab.home) {
                // The walk lays itself out on the whole screen, under the status bar and the tab bar.
                // The start accessory takes layout room the safe area doesn't cover, so the screen
                // is pinned to the window's top rather than centered in what the tab view offers.
                GeometryReader { geo in
                    WalkerScreen(model: walk)
                        .frame(width: 402, height: 874)
                        .position(x: geo.size.width / 2, y: 437 - geo.frame(in: .global).minY)
                }
                .ignoresSafeArea()
                .simultaneousGesture(TapGesture().onEnded { walk.takeOver() })
                .toolbarVisibility(walking ? .hidden : .visible, for: .tabBar)
            }
            // Each tab page lays itself out on the whole screen, as its frame does.
            Tab("Protect", systemImage: "shield", value: MainTab.protect) { protect.ignoresSafeArea() }
            Tab("Circle", systemImage: "person.2", value: MainTab.circle) { circle.ignoresSafeArea() }
            Tab("You", systemImage: "person", value: MainTab.you) { you.ignoresSafeArea() }
        }
        .tint(midnight ? Color.white : Color(0x4558BF))
        .tabBarMinimizeBehavior(.onScrollDown)
        // The start rides above the tab bar on Home only; Protect, Circle and You have the bar alone.
        .modifier(StartAccessory(walk: walk, shown: router.tab == .home && !walking))
        // The bar's glass follows the theme, whatever the status bar needs over Home's sky.
        .environment(\.colorScheme, midnight ? .dark : .light)
    }
}

/// The start-walk button rides in the tab bar's accessory slot. It hides while she walks.
private struct StartAccessory: ViewModifier {
    var walk: WalkModel
    var shown: Bool

    @ViewBuilder func body(content: Content) -> some View {
        if #available(iOS 26.1, *) {
            content.tabViewBottomAccessory(isEnabled: shown) { StartWalkAccessory(model: walk) }
        } else {
            content.tabViewBottomAccessory { StartWalkAccessory(model: walk).opacity(shown ? 1 : 0) }
        }
    }
}

private extension TextStyle {
    static let accessory = TextStyle(manrope: true, size: 17, lineHeight: 22, tracking: 0, relativeTo: .headline)
    static let accessoryInline = TextStyle(manrope: true, semibold: true, size: 15, lineHeight: 20, tracking: 0, relativeTo: .subheadline)
}

/// "Walk home with Mom & Lia" with their faces, in the mode's colour. Inline, when the tab bar
/// minimizes, it shortens to "Walk with Mom & Lia".
struct StartWalkAccessory: View {
    var model: WalkModel
    @Environment(\.tabViewBottomAccessoryPlacement) private var placement

    var body: some View {
        let inline = placement == .inline
        let kit = Kit.primary(model.soraMode, midnight: model.theme.midnight)
        let names = model.circleNames(for: model.tonightCircle)
        let label: String = {
            if inline || model.b1Back { return "Walk with \(names)" }
            return model.tonight == .traveling ? "Walk to hotel with \(names)" : "Walk home with \(names)"
        }()
        Button {
            if model.b1Back {
                // Back on Home, the prototype starts tonight's walk again from its start.
                model.restartTonight()
                PrototypeNote.show("Starting tonight's walk again from \(model.tonightStart)")
            } else {
                model.startFromHome()
            }
        } label: {
            HStack(spacing: 12) {
                HStack(spacing: 4) {
                    ForEach(model.tonightCircle, id: \.self) { who in
                        Face(name: who, size: inline ? 28 : 32, ring: 2, shadow: false)
                    }
                }
                Text(label).textStyle(inline ? .accessoryInline : .accessory, kit.ink)
                    .lineLimit(1).minimumScaleFactor(0.8)
            }
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(kit.fill)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityHint("Starts sharing now, until you're home.")
    }
}

extension WalkModel {
    /// Where tonight's walk starts, for "From 72 St" and the restart toast.
    var tonightStart: String {
        switch tonight {
        case .nightwalk: return "72 St"
        case .nightOut: return "Broadway"
        case .commute: return "W 74 St stop"
        case .traveling: return "the station"
        }
    }
}
