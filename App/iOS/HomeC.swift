import SwiftUI

// MARK: - Home C · Quiet glass (board 713:9289)

/// Home: Only you can see you, before she walks. Ana's walk is a row under the headline while she
/// shares it. Back on Home keeps no trace of the walk.
@MainActor
@Observable
final class HomeModel {
    var mode: GlassMode = Launch.midnight ? .midnight : .nightwalk
    /// Ana is walking home and shares her walk with Mei (flow 9).
    var anaWalking = false
    var anaMinutes = "6 min"
    let director = Director()

    func takeOver() { director.stop() }
}

/// The dark map window on Home: only her and the places still open. Her face, its halo and the two
/// chips are drawn over the map where the board puts them.
@MainActor
@Observable
final class HomeCMapModel: MapDriving {
    var mapPreset: MapPreset { .homeC }
    var progress: Double { Route.atStart }
    var theme: Theme { .night }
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

struct HomeCScreen: View {
    var model: HomeModel
    var onWalk: () -> Void
    var onAna: () -> Void
    /// Her face opens You (board 17).
    var onYou: () -> Void = {}
    @State private var map = HomeCMapModel()
    @Environment(\.dynamicTypeSize) private var typeSize

    private var mode: GlassMode { model.mode }
    private var dating: Bool { model.mode == .dating }
    private var ana: Bool { model.anaWalking }

    var body: some View {
        ZStack(alignment: .topLeading) {
            DeepGlassGround(mode: mode)
            if typeSize.isAccessibilitySize {
                ScrollView { content.padding(.bottom, 24) }
                    .frame(width: 402, height: 874)
            } else {
                content.frame(width: 402, height: 874, alignment: .topLeading)
            }
        }
        .frame(width: 402, height: 874, alignment: .topLeading)
        .ignoresSafeArea()
        .animation(.easeOut(duration: 0.3), value: model.anaWalking)
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 0) {
            ModeHeader(mode: mode).padding(.top, 67)
            // The words are the state: the headline says who can see her.
            LitHeadline(lines: ["Only you", "can see you"], style: ana ? .glassHeroSmall : .glassHero, mode: mode)
                .padding(.top, ana ? 15 : 19)
            Text("Sharing starts when you walk")
                .textStyle(ana ? .glassLine16 : .glassLine17, Color.white.opacity(0.82))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, ana ? 6 : 14)
            if ana {
                anaRow
                    .padding(.top, 16)
                    .transition(.opacity.combined(with: .offset(y: 6)))
            }
            circleRow.padding(.top, ana ? 12 : 22)
            mapWindow.padding(.top, 12)
            Spacer(minLength: 16)
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(dating ? "Lia walks with you" : "Mom & Lia walk with you")
                    .textStyle(.glassLine15, Color.white.opacity(0.82))
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                Button {} label: { Text("Change").textStyle(.glassName, mode.link) }
                    .buttonStyle(Pressable())
                    .accessibilityHint("Choose who walks with you.")
            }
            GlassPrimaryButton(title: "Walk me home", mode: mode,
                               hint: dating ? "Starts a walk home with Lia." : "Starts a walk home with Mom and Lia.") { onWalk() }
                .padding(.top, 18)
            Color.clear.frame(height: 86)
        }
        .padding(.horizontal, 24)
    }

    // Ana's walk: her face in a ring that fills as she goes, her minutes, and who can see whom.
    private var anaRow: some View {
        Button(action: onAna) {
            HStack(spacing: 14) {
                ZStack {
                    Circle().stroke(Color.white.opacity(0.22), lineWidth: 3)
                    Circle().trim(from: 0, to: 0.62)
                        .stroke(Color(0xC9D2FF), style: StrokeStyle(lineWidth: 3, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Face(name: "ana-close", size: 48, ring: 2.5, shadow: false)
                }
                .padding(1.5)
                .frame(width: 62, height: 62)
                VStack(alignment: .leading, spacing: 7) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text("Ana is walking home").textStyle(.glassRowTitle, .white)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                        Text(model.anaMinutes).textStyle(.glassMinutes, .white).monospacedDigit()
                    }
                    Text("You can see her until she's home").textStyle(.glassStatus, Color.white.opacity(0.82))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.leading, 14).padding(.trailing, 24).padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 96)
            .quietGlass(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(Pressable())
        .accessibilityElement(children: .combine)
        .accessibilityHint("Opens Ana's walk.")
    }

    // Her circle: tonight's two marked with a ring (in Dating & Nights Out, Lia only).
    private var circleRow: some View {
        HStack(spacing: 0) {
            cell("lia", "Lia", status: dating ? "Standing by" : "Home safe", selected: true)
                .frame(width: 172, alignment: .leading)
            cell("mom", "Mom", status: dating ? nil : "Standing by", selected: !dating)
            Spacer(minLength: 0)
        }
        .padding(.leading, 10)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
        .quietGlass(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func cell(_ photo: String, _ name: String, status: String?, selected: Bool) -> some View {
        HStack(spacing: 7) {
            ZStack {
                if selected {
                    Circle().stroke(mode.selection, lineWidth: 2.5).frame(width: 47, height: 47)
                }
                Face(name: photo, size: 34, ring: 2.5)
            }
            .frame(width: 47, height: 47)
            VStack(alignment: .leading, spacing: 1) {
                Text(name).textStyle(.glassName, .white)
                if let status {
                    Text(status).textStyle(.glassStatus, Color.white.opacity(0.8))
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([name, selected ? "walks with you" : nil, status].compactMap { $0 }.joined(separator: ", "))
    }

    // The map window: deep, only her and the places still open (no route, no home pin).
    private var mapWindow: some View {
        let height: CGFloat = ana ? 236 : 210
        return ZStack(alignment: .topLeading) {
            // One 354 x 236 map for both heights, centred on her, so her spot stays mid-window.
            MapStage(model: map, signature: map.mapSignature, axHidden: true)
                .frame(width: 354, height: 236)
                .offset(y: (height - 236) / 2)
                .allowsHitTesting(false)
            Rectangle().fill(Color(0x1C2063, 0.12))
                .frame(width: 354, height: height)
                .allowsHitTesting(false)
            Circle()
                .fill(RadialGradient(colors: [Color(0x8FA2FF, 0.34), Color(0x8FA2FF, 0)], center: .center, startRadius: 0, endRadius: 75))
                .frame(width: 150, height: 150)
                .position(x: 177, y: height / 2)
            Button(action: onYou) {
                Face(name: "mei", size: 46, ring: 2.5)
                    .frame(width: 56, height: 56)
                    .contentShape(Circle())
            }
            .buttonStyle(Pressable())
            .accessibilityLabel("You")
            .accessibilityHint("Opens your settings.")
            .position(x: 177, y: height / 2)
            HomeChip(name: "Hi Life · open").offset(x: 28, y: ana ? 48 : 35)
            HomeChip(name: "The Gin Mill · open").offset(x: 166, y: ana ? 148 : 135)
        }
        .frame(width: 354, height: height, alignment: .topLeading)
        .background(Color(0x0D1220))
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous)
            .strokeBorder(LinearGradient(colors: [Color.white.opacity(0.22), Color.white.opacity(0.04)], startPoint: .top, endPoint: .bottom), lineWidth: 1))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Map: you, and two places still open, Hi Life and The Gin Mill")
    }
}

/// A place still open, on the dark map window.
private struct HomeChip: View {
    var name: String

    var body: some View {
        HStack(spacing: 6) {
            Circle().fill(Color(0xFFC98A)).frame(width: 20, height: 20)
                .overlay(Icon(name: .fork, size: 12, color: Color(0x5A3410), lineWidth: 1.3))
            Text(name).textStyle(.glassChip, Color(0xF2F4FF)).fixedSize()
        }
        .padding(.leading, 4).padding(.trailing, 12)
        .frame(height: 28)
        .background(Capsule().fill(Color(0x1A2238, 0.88)))
        .floatShadow()
    }
}
