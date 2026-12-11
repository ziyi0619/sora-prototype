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
    var noSignal: Bool { false }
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

            // A live card while Ana shares her walk with Mei.
            Button(action: onAna) {
                HStack(spacing: 12) {
                    Face(name: "ana-close", size: 44, ring: 2.5, shadow: false)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Ana is walking home").textStyle(.personName, Ink.navy)
                        StatusLine(kind: .walking, text: "6 min")
                        Text("You can see her until she's home").textStyle(.statusLine, Ink.body)
                    }
                    Spacer(minLength: 0)
                    Icon(name: .chevron, size: 16, color: Ink.meta, lineWidth: 1.5)
                }
                .padding(.leading, 15).padding(.trailing, 17)
                .frame(width: 354, height: 92)
                .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color.white.opacity(0.78)))
                .floatShadow()
            }
            .buttonStyle(Pressable())
            .offset(x: 24, y: 124)
            .accessibilityHint("Opens Ana's walk.")

            // The 240 pt map card: her pin at home, the Idle pill and two open places.
            ZStack(alignment: .topLeading) {
                MapStage(model: map, signature: map.mapSignature)
                    .frame(width: 354, height: 240)
                StatusPill(kind: .idle).offset(x: 12, y: 12)
                // Two open places, clear of her pin, the pill and the locate button (board 9.1).
                PlaceChipKit(name: "Hi Life").offset(x: 20, y: 98)
                    .accessibilityLabel("Hi Life, open now")
                PlaceChipKit(name: "The Gin Mill").offset(x: 44, y: 142)
                    .accessibilityLabel("The Gin Mill, open now")
                LocateButton().offset(x: 294, y: 180)
            }
            .frame(width: 354, height: 240, alignment: .topLeading)
            .background(Color(0xE0E4F0))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .floatShadow()
            .offset(x: 24, y: 230)

            PrimaryButton(title: "Walk me home", hint: "Starts a walk home with Mom and Lia.") {}
                .frame(width: 354).offset(x: 24, y: 486)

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
            .frame(width: 354).offset(x: 24, y: 550)

            HStack {
                Text("Your circle").textStyle(.section, Ink.navy)
                Spacer()
                Text("See all").textStyle(TextStyle(manrope: false, weight: .semibold, size: 16, lineHeight: 22, tracking: 0, relativeTo: .body), link)
            }
            .frame(width: 354).offset(x: 24, y: 610)

            // Her circle, three across, with glyph statuses.
            HStack(spacing: 6) {
                Button(action: onAna) { tile("ana-close", "Ana", .walking, "Walking") }
                    .buttonStyle(Pressable())
                    .accessibilityHint("Opens Ana's walk.")
                tile("lia", "Lia", .homeSafe, "Home safe")
                tile("mom", "Mom", .standingBy, "Standing by")
            }
            .offset(x: 24, y: 652)
        }
        .frame(width: 402, height: 874, alignment: .topLeading)
        .ignoresSafeArea()
    }

    private func tile(_ photo: String, _ name: String, _ kind: StatusLine.Kind, _ status: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Face(name: photo, size: 44, ring: 2.5, shadow: false)
            Text(name).textStyle(.personName, Ink.navy).padding(.top, 8)
            StatusLine(kind: kind, text: status).padding(.top, 2)
        }
        .padding(.leading, 10).padding(.top, 12).padding(.trailing, 6).padding(.bottom, 12)
        .frame(width: 114, alignment: .topLeading)
        .frame(minHeight: 125, alignment: .topLeading)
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
    var addMenu = false
    var card = false
    var liaRemoved = false
    var confirm = false
    var explainer = false
    var liaDefault = true
    let director = Director()

    func takeOver() { director.stop() }

    func showAdd(_ on: Bool, fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(Motion.text) { addMenu = on }
    }
    func openLia(fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(Motion.sheet) { card = true }
    }
    func closeCard(fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(Motion.sheet) { card = false }
    }
    func askRemove(fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(Motion.sheet) { card = false; confirm = true }
    }
    func keepLia(fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(Motion.sheet) { confirm = false }
    }
    func remove(fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(Motion.sheet) { confirm = false }
        withAnimation(Motion.sheet.delay(0.3)) { liaRemoved = true }
    }
    func showExplainer(_ on: Bool, fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(Motion.sheet) { explainer = on }
    }
}

struct CircleScreen: View {
    @Bindable var model: CircleModel
    @Environment(\.dynamicTypeSize) private var typeSize

    private var sheetUp: Bool { model.card || model.confirm || model.explainer }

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
                        Button { model.showAdd(!model.addMenu) } label: {
                            Icon(name: .plus, size: 24, color: link, lineWidth: 1.75).frame(width: 44, height: 44)
                        }
                        .buttonStyle(Pressable())
                        .accessibilityLabel("Add someone")
                    }
                    .padding(.horizontal, -12)
                    Text("Your circle").textStyle(.display, Ink.navy).padding(.top, 4)
                    Text("Only you can start sharing.").textStyle(.body, Ink.body).padding(.top, 4)
                    Text("Walk with you by default").textStyle(.section, Ink.navy).padding(.top, 28)
                    VStack(spacing: 0) {
                        row("ana-close", "Ana", .walking, "Walking home · 6 min", live: true)
                        if !model.liaRemoved {
                            hairline
                            Button { model.openLia() } label: {
                                row("lia", "Lia", .homeSafe, "Home safe · 9:58 PM", live: false)
                            }
                            .buttonStyle(.plain)
                            .accessibilityHint("Opens Lia's card.")
                            .transition(.opacity)
                        }
                        hairline
                        row("mom", "Mom", .standingBy, "Standing by · since 10:29", live: false)
                    }
                    .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color.white.opacity(0.9)))
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .floatShadow()
                    .padding(.top, 10)
                    Text("Others").textStyle(.section, Ink.navy).padding(.top, 28)
                    row("dad", "Dad", .takingBreak, "Taking a break · until 8 AM", live: false)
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
                    .padding(.top, 16)
                }
                .padding(.horizontal, 24)
                .padding(.top, 56)
            }
            .scrollDisabled(!typeSize.isAccessibilitySize)
            .ignoresSafeArea()
            .accessibilityHidden(sheetUp)
            .animation(Motion.sheet, value: model.liaRemoved)

            // The + menu: From contacts, In person.
            if model.addMenu {
                Color(0x1B2A5E, 0.12).ignoresSafeArea().transition(.opacity)
                    .onTapGesture { model.showAdd(false) }
                VStack(spacing: 0) {
                    menuRow("From contacts")
                    Rectangle().fill(Color(0x1B2A5E, 0.08)).frame(height: 1)
                    menuRow("In person")
                }
                .frame(width: 220)
                .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color.white.opacity(0.97)))
                .floatShadow()
                .position(x: 158 + 110, y: 104 + 48.5)
                .ignoresSafeArea()
                .transition(.opacity.combined(with: .scale(scale: 0.96, anchor: .topTrailing)))
            }

            if sheetUp {
                Color(0x1B2A5E, 0.3).ignoresSafeArea().transition(.opacity)
                    .onTapGesture {
                        if model.card { model.closeCard() } else if model.confirm { model.keepLia() } else { model.showExplainer(false) }
                    }
            }
            if model.card { VStack { Spacer(); personCard }.ignoresSafeArea().transition(.move(edge: .bottom)) }
            if model.confirm { VStack { Spacer(); confirmSheet }.ignoresSafeArea().transition(.move(edge: .bottom)) }
            if model.explainer { VStack { Spacer(); explainerSheet }.ignoresSafeArea().transition(.move(edge: .bottom)) }
        }
    }

    private var hairline: some View {
        Rectangle().fill(Color(0x1B2A5E, 0.08)).frame(height: 1).padding(.leading, 77)
    }

    private func menuRow(_ title: String) -> some View {
        Button { model.showAdd(false) } label: {
            Text(title).textStyle(.bodyMedium, Ink.navy)
                .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                .padding(.leading, 18)
        }
        .buttonStyle(.plain)
    }

    private func row(_ photo: String, _ name: String, _ kind: StatusLine.Kind, _ status: String, live: Bool) -> some View {
        HStack(spacing: 13) {
            ZStack {
                if live { Circle().strokeBorder(Color(0x5A73C3), lineWidth: 2).frame(width: 57, height: 57) }
                Face(name: photo, size: 44, ring: 2.5, shadow: false)
                if live { HeartBadge().offset(x: 18 + 2, y: 18 + 2) }
            }
            .frame(width: 49, height: 49)
            VStack(alignment: .leading, spacing: 2) {
                Text(name).textStyle(.personName, Ink.navy)
                StatusLine(kind: kind, text: status)
            }
            Spacer()
            Icon(name: .chevron, size: 16, color: Ink.meta, lineWidth: 1.5)
        }
        .padding(.leading, 15).padding(.trailing, 16).padding(.vertical, 10)
        .frame(minHeight: 72)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private func sheet<C: View>(@ViewBuilder _ content: () -> C) -> some View {
        VStack(spacing: 0) {
            Capsule().fill(Color(0x1B2A5E, 0.2)).frame(width: 36, height: 5).padding(.top, 10)
            content()
        }
        .padding(.horizontal, 24)
        .frame(width: 402)
        .background(Corners(tl: 32, tr: 32, br: 0, bl: 0).fill(Color.white))
        .figmaShadow(Color(0x1B2A5E, 0.1), y: -8, blur: 32)
    }

    /// Lia's card: her default, and Remove from circle.
    private var personCard: some View {
        sheet {
            ZStack(alignment: .topTrailing) {
                VStack(spacing: 0) {
                    Face(name: "lia", size: 72, ring: 2.5, shadow: false).padding(.top, 18)
                    Text("Lia").textStyle(.title, Ink.navy).padding(.top, 12)
                    StatusLine(kind: .homeSafe, text: "Home safe · 9:58 PM").padding(.top, 2)
                    VStack(spacing: 0) {
                        Toggle(isOn: $model.liaDefault) {
                            Text("Walks with you by default").textStyle(.bodyMedium, Ink.navy)
                        }
                        .tint(Ink.periwinkle)
                        .padding(.horizontal, 16)
                        .frame(minHeight: 56)
                        Rectangle().fill(Color(0x1B2A5E, 0.08)).frame(height: 1).padding(.leading, 16)
                        Button { model.askRemove() } label: {
                            Text("Remove from circle").textStyle(.bodyMedium, Ink.coralInk)
                                .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
                                .padding(.leading, 16)
                        }
                        .buttonStyle(.plain)
                    }
                    .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color(0x112E63, 0.05)))
                    .padding(.top, 24)
                    .padding(.bottom, 34)
                }
                .frame(maxWidth: .infinity)
                Button { model.closeCard() } label: {
                    Circle().fill(Color(0x112E63, 0.06)).frame(width: 30, height: 30)
                        .overlay(Icon(name: .xmark, size: 16, color: Ink.navy, lineWidth: 1.6))
                }
                .buttonStyle(Pressable())
                .padding(.top, 3)
                .accessibilityLabel("Close")
            }
        }
    }

    private var confirmSheet: some View {
        sheet {
            Face(name: "lia", size: 52, ring: 2, shadow: false).padding(.top, 22)
            Text("Remove Lia from your circle?").textStyle(.title, Ink.navy).multilineTextAlignment(.center).padding(.top, 14)
            Text("SORA won't notify Lia.").textStyle(.body, Ink.body).padding(.top, 6)
            Button { model.remove() } label: {
                Text("Remove").textStyle(.button, Ink.coralInk).frame(maxWidth: .infinity, minHeight: 48)
            }
            .buttonStyle(Pressable())
            .padding(.top, 22)
            .accessibilityHint("Takes Lia out of your circle. SORA won't tell her.")
            PrimaryButton(title: "Keep Lia") { model.keepLia() }
                .padding(.top, 8)
                .padding(.bottom, 34)
        }
    }

    private var explainerSheet: some View {
        sheet {
            VStack(alignment: .leading, spacing: 0) {
                Text("How sharing works").textStyle(.title, Ink.navy).padding(.top, 22)
                VStack(alignment: .leading, spacing: 16) {
                    line(.lock, "Only you can start sharing.")
                    line(.shield, "No one can request your location in SORA.")
                    line(.eyeoff, "Between walks, SORA doesn't share your location.")
                }
                .padding(.top, 18)
                PrimaryButton(title: "Done") { model.showExplainer(false) }
                    .padding(.top, 28)
                    .padding(.bottom, 34)
            }
        }
    }

    private func line(_ icon: IconName, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Icon(name: icon, size: 24, color: Ink.body, lineWidth: 1.6)
            Text(text).textStyle(.body, Ink.body).fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}
