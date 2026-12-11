import SwiftUI

/// Which phone screen is up. Most demos stay on one; the film moves between them.
enum RootScreen: Equatable { case walker, watcher, stage, home, circle }

@MainActor
@Observable
final class Router {
    var screen: RootScreen = .walker
}

// MARK: - 9.1 Mei's Home

/// The map on Home: her face at her door, no route between walks.
@MainActor
@Observable
final class HomeMapModel: MapDriving {
    var mapPreset: MapPreset { .homeCard }
    var progress: Double { 1 }
    var theme: Theme { .day }
    var routeDrawn: Double { 0 }
    var mapFolded: Bool { false }
    var isMomView: Bool { false }
    var showsCompanions: Bool { false }
    var companionsLeft: Bool { false }
    var facesLanded: Bool { true }
    var wordsOnMap: Bool { false }
    var homeLabel: String? { nil }
    var pickRoutes: Bool { false }
    var lastStretch: Bool { false }
    var haloMint: Bool { false }
    var showsBusStop: Bool { false }
    var circle: [String] { [] }
    var liaLeaving: Bool { false }
    var walkerPhoto: String { "mei" }
    var showsRoute: Bool { false }
    var stretchFrom: Double { 0 }
    func face(_ who: String) -> FaceStage { .landed }
}

private let link = Color(0x4558BF)

struct HomeGround: View {
    var body: some View {
        ZStack(alignment: .topLeading) {
            LinearGradient(stops: [.init(color: Color(0xE6DEFC), location: 0), .init(color: Color(0xE2E3FD), location: 0.45),
                                   .init(color: Color(0xDFE7FF), location: 1)], startPoint: .top, endPoint: .bottom)
            Ellipse()
                .fill(RadialGradient(colors: [Color(0xF1D9F6, 0.75), Color(0xF1D9F6, 0)], center: .center, startRadius: 0, endRadius: 210))
                .frame(width: 420, height: 300)
                .offset(x: 120, y: -150)
        }
        .frame(width: 402, height: 874, alignment: .topLeading)
        .ignoresSafeArea()
    }
}

struct HomeScreen: View {
    var onAna: () -> Void
    @State private var map = HomeMapModel()

    var body: some View {
        ZStack(alignment: .topLeading) {
            HomeGround()
            Image("wordmark").resizable().scaledToFit().frame(width: 78, height: 40).offset(x: 24, y: 66)
                .accessibilityLabel("SORA")
            Face(name: "mei", size: 44, ring: 2.5, shadow: false).offset(x: 329, y: 62)
                .accessibilityLabel("Your profile")

            ZStack(alignment: .topLeading) {
                MapStage(model: map, signature: map.mapSignature)
                    .frame(width: 354, height: 320)
                HStack(spacing: 10) {
                    Circle().fill(Color(0xE9EDFF)).frame(width: 36, height: 36)
                        .overlay(Icon(name: .shield, size: 20, color: link, lineWidth: 1.5))
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Only you can see you").textStyle(.pillTitle, Ink.navy)
                        Text("Sharing starts when you walk").textStyle(.meta, Ink.body)
                    }
                    .fixedSize()
                }
                .padding(.leading, 9).padding(.trailing, 17)
                .frame(height: 48)
                .glass(RoundedRectangle(cornerRadius: 12, style: .continuous), fill: Color.white.opacity(0.78))
                .offset(x: 12, y: 12)
                .accessibilityElement(children: .combine)
                LocateButton().offset(x: 294, y: 260)
            }
            .frame(width: 354, height: 320, alignment: .topLeading)
            .background(Color(0xE0E4F0))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .floatShadow()
            .offset(x: 24, y: 124)

            PrimaryButton(title: "Walk me home", hint: "Starts a walk home with Mom and Lia.") {}
                .frame(width: 354).offset(x: 24, y: 460)

            HStack(spacing: 10) {
                ZStack(alignment: .leading) {
                    Face(name: "mom", size: 26, ring: 2, shadow: false)
                    Face(name: "lia", size: 26, ring: 2, shadow: false).padding(2).background(Circle().fill(Color(0xE1E4FE))).offset(x: 16)
                }
                .frame(width: 54, height: 34, alignment: .leading)
                Text("Mom & Lia walk with you").textStyle(.bodyMedium, Ink.body)
                Spacer()
                Text("Change").textStyle(TextStyle(manrope: false, weight: .semibold, size: 16, lineHeight: 22, tracking: 0, relativeTo: .body), link)
            }
            .frame(width: 354).offset(x: 24, y: 524)

            HStack {
                Text("Your circle").textStyle(.section, Ink.navy)
                Spacer()
                Text("See all").textStyle(TextStyle(manrope: false, weight: .semibold, size: 16, lineHeight: 22, tracking: 0, relativeTo: .body), link)
            }
            .frame(width: 354).offset(x: 24, y: 584)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    Button(action: onAna) {
                        personCard("ana-close", "Ana", icon: .locate, status: "Walking home", sub: "You can see her", color: link, live: true)
                    }
                    .buttonStyle(Pressable())
                    .accessibilityHint("Opens Ana's walk.")
                    personCard("lia", "Lia", icon: .check, status: "Home safe", sub: "9:58 PM", color: Color(0x12663A), live: false)
                    personCard("mom", "Mom", icon: .moon, status: "Standing by", sub: "Since 10:29", color: link, live: false)
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 20)
            }
            .frame(width: 402)
            .offset(y: 606)
        }
        .frame(width: 402, height: 874, alignment: .topLeading)
        .ignoresSafeArea()
    }

    private func personCard(_ photo: String, _ name: String, icon: IconName, status: String, sub: String, color: Color, live: Bool) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topLeading) {
                if live { Circle().strokeBorder(Color(0x5A73C3), lineWidth: 2).frame(width: 57, height: 57).offset(x: -4, y: -4) }
                Face(name: photo, size: 44, ring: 2.5, shadow: false)
                if live { HeartBadge().offset(x: 42, y: 42) }
            }
            .frame(width: 49, height: 49, alignment: .topLeading)
            Text(name).textStyle(.pillTitle, Ink.navy).padding(.top, 12)
            HStack(spacing: 4) {
                Icon(name: icon, size: 14, color: color, lineWidth: 1)
                Text(status).textStyle(TextStyle(manrope: false, weight: .semibold, size: 13, lineHeight: 18, tracking: 0.1, relativeTo: .footnote), color)
            }
            .padding(.top, 4)
            Text(sub).textStyle(.meta, Ink.body).padding(.top, 4)
        }
        .padding(.leading, 18).padding(.top, 18).padding(.trailing, 10).padding(.bottom, 14)
        .frame(width: 150, alignment: .topLeading)
        .frame(minHeight: 156, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color.white.opacity(0.9)))
        .floatShadow()
        .accessibilityElement(children: .combine)
    }
}

struct HeartBadge: View {
    var body: some View {
        Circle().fill(Ink.love).frame(width: 18, height: 18)
            .overlay(Icon(name: .heart, size: 12, color: .white, filled: true, lineWidth: 1.3))
            .overlay(Circle().strokeBorder(Ink.sheetSolid, lineWidth: 2).padding(-2))
    }
}

// MARK: - 11 Your circle

@MainActor
@Observable
final class CircleModel {
    var liaOpen = false
    var liaRemoved = false
    var confirm = false
    var explainer = false
    let director = Director()

    func takeOver() { director.stop() }

    func tapLia(fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(.easeOut(duration: 0.25)) { liaOpen.toggle() }
    }
    func askRemove(fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(.easeOut(duration: 0.35)) { confirm = true }
    }
    func keepLia(fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(.easeIn(duration: 0.3)) { confirm = false }
    }
    func remove(fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(.easeIn(duration: 0.3)) { confirm = false }
        withAnimation(.easeInOut(duration: 0.3).delay(0.3)) { liaRemoved = true; liaOpen = false }
    }
    func showExplainer(_ on: Bool, fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(on ? .easeOut(duration: 0.35) : .easeIn(duration: 0.3)) { explainer = on }
    }
}

struct CircleScreen: View {
    @Bindable var model: CircleModel
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ZStack(alignment: .top) {
            HomeGround()
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        Icon(name: .chevron, size: 24, color: Ink.navy, lineWidth: 1.75).rotationEffect(.degrees(180))
                            .frame(width: 44, height: 44)
                            .accessibilityLabel("Back")
                            .accessibilityAddTraits(.isButton)
                        Spacer()
                        HStack(spacing: 6) {
                            Icon(name: .plus, size: 18, color: link, lineWidth: 1.5)
                            Text("Add in person").textStyle(TextStyle(manrope: false, weight: .semibold, size: 16, lineHeight: 22, tracking: 0, relativeTo: .body), link)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityAddTraits(.isButton)
                    }
                    .padding(.leading, -12)
                    Text("Your circle").textStyle(.display, Ink.navy).padding(.top, 4)
                    Text("Only you can start sharing.").textStyle(.body, Ink.body).padding(.top, 4)
                    Text("Walk with you by default").textStyle(.section, Ink.navy).padding(.top, 28)
                    VStack(spacing: 0) {
                        row("ana-close", "Ana", icon: .locate, status: "Walking home · 6 min", color: link, live: true)
                        if !model.liaRemoved {
                            hairline
                            VStack(spacing: 0) {
                                Button { model.tapLia() } label: {
                                    row("lia", "Lia", icon: .check, status: "Home safe · 9:58 PM", color: Color(0x12663A), live: false, open: model.liaOpen)
                                }
                                .buttonStyle(.plain)
                                .accessibilityHint(model.liaOpen ? "Closes Lia's options." : "Shows Lia's options.")
                                if model.liaOpen {
                                    hairline
                                    Button { model.askRemove() } label: {
                                        Text("Remove from circle").textStyle(.bodyMedium, Ink.body)
                                            .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                                            .padding(.leading, 80)
                                    }
                                    .buttonStyle(.plain)
                                    .transition(.opacity)
                                }
                            }
                            .background(model.liaOpen ? Ink.periwinkle.opacity(0.06) : .clear)
                            .transition(.opacity.combined(with: .move(edge: .top)))
                        }
                        hairline
                        row("mom", "Mom", icon: .moon, status: "Standing by · since 10:29", color: link, live: false)
                    }
                    .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color.white.opacity(0.9)))
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .floatShadow()
                    .padding(.top, 10)
                    Text("Others").textStyle(.section, Ink.navy).padding(.top, 28)
                    row("dad", "Dad", icon: .clock, status: "Taking a break · until 8 AM", color: Ink.body, live: false)
                        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color.white.opacity(0.9)))
                        .floatShadow()
                        .padding(.top, 10)
                    Button { model.showExplainer(true) } label: {
                        HStack(spacing: 2) {
                            Text("How sharing works").textStyle(TextStyle(manrope: false, weight: .semibold, size: 15, lineHeight: 20, tracking: 0, relativeTo: .subheadline), link)
                            Icon(name: .chevron, size: 16, color: link, lineWidth: 1.5)
                        }
                        .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(Pressable())
                    .padding(.top, 18)
                }
                .padding(.horizontal, 24)
                .padding(.top, 56)
            }
            .scrollDisabled(!typeSize.isAccessibilitySize)
            .ignoresSafeArea()
            // With a sheet up, only the sheet is there for VoiceOver.
            .accessibilityHidden(model.confirm || model.explainer)

            if model.confirm || model.explainer {
                Color(0x1B2A5E, 0.3).ignoresSafeArea().transition(.opacity)
                    .onTapGesture { model.confirm ? model.keepLia() : model.showExplainer(false) }
            }
            if model.confirm {
                VStack { Spacer(); confirmSheet }.ignoresSafeArea().transition(.move(edge: .bottom))
            }
            if model.explainer {
                VStack { Spacer(); explainerSheet }.ignoresSafeArea().transition(.move(edge: .bottom))
            }
        }
        .animation(.easeOut(duration: 0.3), value: model.liaRemoved)
    }

    private var hairline: some View {
        Rectangle().fill(Color(0x1B2A5E, 0.08)).frame(height: 1).padding(.leading, 80)
    }

    private func row(_ photo: String, _ name: String, icon: IconName, status: String, color: Color, live: Bool, open: Bool = false) -> some View {
        HStack(spacing: 15) {
            ZStack {
                if live { Circle().strokeBorder(Color(0x5A73C3), lineWidth: 2).frame(width: 57, height: 57) }
                Face(name: photo, size: 44, ring: 2.5, shadow: false)
                if live { HeartBadge().offset(x: 18 + 2, y: 18 + 2) }
            }
            .frame(width: 49, height: 49)
            VStack(alignment: .leading, spacing: 2) {
                Text(name).textStyle(.pillTitle, Ink.navy)
                HStack(spacing: 4) {
                    Icon(name: icon, size: 14, color: color, lineWidth: 1)
                    Text(status).textStyle(TextStyle(manrope: false, weight: .semibold, size: 13, lineHeight: 18, tracking: 0.1, relativeTo: .footnote), color)
                }
            }
            Spacer()
            Icon(name: .chevron, size: 16, color: Ink.meta, lineWidth: 1.5)
                .rotationEffect(.degrees(open ? 90 : 0))
                .animation(.easeOut(duration: 0.25), value: open)
        }
        .padding(.leading, 16).padding(.trailing, 16).padding(.vertical, 10)
        .frame(minHeight: 72)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private var confirmSheet: some View {
        VStack(spacing: 0) {
            Capsule().fill(Color(0x1B2A5E, 0.2)).frame(width: 36, height: 5).padding(.top, 10)
            Face(name: "lia", size: 52, ring: 2, shadow: false).padding(.top, 22)
            Text("Remove Lia from your circle?").textStyle(.title, Ink.navy).padding(.top, 14)
            Text("SORA won't notify Lia.").textStyle(.body, Ink.body).padding(.top, 6)
            Button { model.remove() } label: {
                Text("Remove").textStyle(.button, Ink.navy).frame(maxWidth: .infinity, minHeight: 48)
            }
            .buttonStyle(Pressable())
            .padding(.top, 22)
            .accessibilityHint("Takes Lia out of your circle. SORA won't tell her.")
            PrimaryButton(title: "Keep Lia") { model.keepLia() }
                .padding(.top, 8)
                .padding(.bottom, 34)
        }
        .padding(.horizontal, 24)
        .frame(width: 402)
        .background(Corners(tl: 32, tr: 32, br: 0, bl: 0).fill(Color.white))
        .figmaShadow(Color(0x1B2A5E, 0.1), y: -8, blur: 32)
    }

    private var explainerSheet: some View {
        VStack(alignment: .leading, spacing: 0) {
            Capsule().fill(Color(0x1B2A5E, 0.2)).frame(width: 36, height: 5).frame(maxWidth: .infinity).padding(.top, 10)
            Text("How sharing works").textStyle(.title, Ink.navy).padding(.top, 22)
            VStack(alignment: .leading, spacing: 16) {
                line(.lock, "Only you can start sharing.")
                line(.shield, "No one can request your location in SORA.")
                line(.eyeoff, "Between walks, SORA doesn't track you or keep a history.")
            }
            .padding(.top, 18)
            PrimaryButton(title: "Done") { model.showExplainer(false) }
                .padding(.top, 28)
                .padding(.bottom, 34)
        }
        .padding(.horizontal, 24)
        .frame(width: 402)
        .background(Corners(tl: 32, tr: 32, br: 0, bl: 0).fill(Color.white))
        .figmaShadow(Color(0x1B2A5E, 0.1), y: -8, blur: 32)
    }

    private func line(_ icon: IconName, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Icon(name: icon, size: 24, color: Ink.body, lineWidth: 1.6)
            Text(text).textStyle(.body, Ink.body).fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}
