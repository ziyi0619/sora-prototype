import SwiftUI
import CoreLocation

/// Mom's phone: the invite on her Lock Screen, Mei's walk, the alerts, and Mei is home.
@MainActor
@Observable
final class MomModel: MapDriving {
    enum Screen: Equatable { case lockInvite, watching, home }
    /// The alert under the Viewer pill: help she raised (M4.1), a missed check-in (M6.1), and two
    /// minutes with no answer (M6.1b).
    enum Card: Equatable { case none, help, missed, missedLong, duress, offWay }

    var screen: Screen = .watching
    var mapPreset: MapPreset = .start
    var progress: Double = Route.atStart
    var theme: Theme = .day
    var routeDrawn: Double = 0
    var arriving = false
    var card: Card = .none
    /// Once an alert has reached Mom, her sheet holds only the calls for the rest of the walk.
    var alertSeen = false
    /// Mei's location stopped updating (M4.1c): the pill says when it was last shared, her pin
    /// keeps 60 % of its colour with a clock badge, and the route ahead dashes.
    var locationStale = false
    var lastShared = "10:34"
    /// M10.3: with no live minutes, the sheet says when she's expected home ("Expected home 11:53"),
    /// and the pill keeps "Mei is walking home" with the stale spot in its subtitle.
    var expectedHome: String?
    /// 18.4: Home privacy is on. Mom sees an approximate arrival area, never the door, and the sheet
    /// says roughly when Mei will be near home: "Near home around 11:53".
    var homePrivacy = false
    var nearHome: String?
    var homeArea: Bool { homePrivacy }
    /// MC1b: Mei left her usual way, so her pin is where she is.
    var walkerOverride: CLLocationCoordinate2D? { card == .offWay ? Route.offWay : nil }
    var pillTitle = "Mei, 13 min, home 10:42 PM"
    /// The ETA sheet, set to each frame's clock.
    var eta = "12 min"
    var homeAt = "Home at 10:42"
    var miles = "0.6 mi"
    var toast: WalkModel.Toast?
    var clock = "10:29"
    /// On a viewer's map, events change the Viewer pill's subtitle in place for 3 s ("Mei checked in").
    var pillNote: String?
    /// The Send love button she tapped says Sent for 1.5 s once the heart arrives.
    var loveSent = false
    let director = Director()

    var mapFolded: Bool { false }
    var isMomView: Bool { true }
    var showsCompanions: Bool { false }
    var companionsLeft: Bool { false }
    var facesLanded: Bool { true }
    var wordsOnMap: Bool { false }
    var homeLabel: String? { "\(watchedName)'s home" }
    var pickRoutes: Bool { false }
    var lastStretch: Bool { arriving }
    var haloMint: Bool { false }
    var showsBusStop: Bool { false }
    var circle: [String] { [] }
    var liaLeaving: Bool { false }
    /// Whose walk this phone is watching: Mei on Mom's phone, Ana on Mei's (flow 9).
    var walkerPhoto: String { watched }
    var showsRoute: Bool { card != .offWay }
    var offWayLine: Bool { card == .offWay }
    var stretchFrom: Double = 0.849
    func face(_ who: String) -> FaceStage { .landed }
    var noSignal: Bool { locationStale }
    @ObservationIgnored private let glider = Glide()
    /// Mei's pin glides home and the route ahead retracts into it.
    func glide(to target: Double, duration: Double) {
        glider.run(from: progress, to: target, duration: duration, easeOut: true) { [weak self] v in self?.progress = v }
    }
    var watched = "mei"
    var watchedName = "Mei"
    var homeTime = "10:42 PM"
    var heartTravel = false

    func takeOver() { director.stop() }

    func show(_ t: WalkModel.Toast) {
        withAnimation(.easeOut(duration: 0.25)) { toast = t }
        Haptic.tick()
        let id = t.id
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
            guard let self, self.toast?.id == id, !self.director.isRunning else { return }
            withAnimation(.easeIn(duration: 0.25)) { self.toast = nil }
        }
    }

    /// On Ana's walk (flow 9) a drawn heart travels from the button to her face, and the button she
    /// tapped says Sent for 1.5 s. No toast on the map.
    func sendLove(fromUser: Bool = true) {
        if fromUser { takeOver() }
        Haptic.tick()
        guard watchedName == "Ana", screen == .watching else { return }
        withAnimation(.spring(duration: 0.6)) { heartTravel = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
            withAnimation(.easeOut(duration: 0.2)) { self?.loveSent = true }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.1) { [weak self] in
            guard let self, !self.director.isRunning else { return }
            self.endLove()
        }
    }

    func endLove() {
        withAnimation(.easeIn(duration: 0.25)) { heartTravel = false; loveSent = false }
    }

    @ObservationIgnored private var noteToken = UUID()

    /// The Viewer pill's subtitle changes in place: a 200 ms crossfade, 3 s, then back.
    func flashPillNote(_ s: String) {
        withAnimation(.easeOut(duration: 0.2)) { pillNote = s }
        Haptic.tick()
        let token = UUID()
        noteToken = token
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
            guard let self, self.noteToken == token, !self.director.isRunning else { return }
            self.clearPillNote()
        }
    }

    func clearPillNote() { withAnimation(.easeOut(duration: 0.2)) { pillNote = nil } }

    func hideToast() { withAnimation(.easeIn(duration: 0.25)) { toast = nil } }

    /// 10:38, two minutes and no answer: Call 911 joins Call Mei.
    func escalateCard() {
        Haptic.warning()
        withAnimation(.easeOut(duration: 0.3)) { card = .missedLong }
    }

    /// She's OK: the coral card fades out over 300 ms, ease-in, and the pill carries the moment.
    /// Call Mei and Send love stay below.
    func resolveCard() {
        alertSeen = true
        withAnimation(.easeIn(duration: 0.3)) { card = .none }
    }

    /// M4.5d: Mei "canceled" with her duress PIN. The card updates in place: she may not be safe,
    /// don't call her, and Call 911 alone.
    func duressAlert() {
        Haptic.warning()
        withAnimation(Motion.text) { card = .duress }
    }

    /// M4.1c to M4.1: her location updates again, and the alert reaches Mom.
    func locationBack(withAlert alert: Card) {
        Haptic.warning()
        withAnimation(.easeOut(duration: 0.3)) { locationStale = false; card = alert }
    }

    func openWalk(fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(.easeOut(duration: 0.35)) { screen = .watching }
    }
}

struct MomScreen: View {
    @Bindable var model: MomModel
    /// Call 911 asks first, as iOS does, then simulates the call. The prototype never dials.
    @State private var confirm911 = false
    @State private var calling: String?

    var body: some View {
        ZStack(alignment: .top) {
            switch model.screen {
            case .lockInvite:
                MomLockScreen(model: model).transition(.opacity)
            case .watching:
                watching.transition(.opacity)
            case .home:
                MeiIsHome(model: model).transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.45), value: model.screen)
    }

    private var watching: some View {
        ZStack(alignment: .top) {
            Ink.ground.ignoresSafeArea()
            MapStage(model: model, signature: model.mapSignature).ignoresSafeArea()
                .accessibilityLabel("Map of Mei's walk home")

            VStack(alignment: .leading, spacing: 20) {
                // A stopped location says so first, with when it was last shared (M4.1c, C4).
                StatusPill(kind: .viewer(photo: model.watched, name: model.watchedName),
                           note: model.locationStale ? "Last shared at \(model.lastShared)"
                               : (model.homePrivacy ? "Home privacy is on" : model.pillNote),
                           titleOverride: model.locationStale ? "Location not updating"
                               : (model.card == .offWay ? "\(model.watchedName) is on her way home" : nil))
                if model.card == .offWay {
                    offWayCard.transition(.opacity)
                } else if model.card != .none {
                    alertCard.transition(.opacity)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 56)
            .ignoresSafeArea()

            // The heart Mei sends Ana: from the Send love button to beside Ana's face.
            Icon(name: .heart, size: model.heartTravel ? 22 : 14, color: Ink.love, cut: .white, filled: true, lineWidth: 1.3)
                .padding(5)
                .background(Circle().fill(.white).markerShadow())
                .position(x: model.heartTravel ? 98.9 : 273, y: model.heartTravel ? 447.6 : 810)
                .opacity(model.heartTravel ? 1 : 0)
                .ignoresSafeArea()
                .accessibilityHidden(true)

            // The ETA sheet: her minutes and arrival time, then Call (quiet) and Send love, last.
            // An alert shows one coral Call in their place.
            VStack {
                Spacer()
                // Once an alert has reached her, or while her location isn't updating, the sheet holds
                // only the calls: no minutes that could look live.
                FloatingSheet(grabber: false, topPadding: 21,
                              height: model.expectedHome != nil || model.nearHome != nil ? 134 : (quietSheet ? 96 : 182)) {
                    VStack(alignment: .leading, spacing: 0) {
                        if let expected = model.expectedHome {
                            // M10.3: no live minutes or distance, just when she's expected, and nothing animated.
                            Text("Expected home \(expected)").textStyle(.expectedHome, Ink.body)
                                .padding(.bottom, 16)
                        } else if let near = model.nearHome {
                            // 18.4: with Home privacy on, roughly when she'll be near home, never her door.
                            Text("Near home around \(near)").textStyle(.expectedHome, Ink.body)
                                .padding(.bottom, 16)
                        } else if !quietSheet {
                            ETABlock(eta: model.eta, sub: "\(model.homeAt), \(model.miles)")
                                .transition(.opacity)
                        }
                        Spacer(minLength: 0)
                        // Her circle can call for her: Call 911 leads from the start of a help alert and
                        // after two minutes with no answer; a missed check-in starts with Call Mei. Each
                        // button keeps its identity, so when an alert arrives Call Mei slides left as
                        // Call 911 slides in on the right, on the sheet's spring.
                        HStack(spacing: 12) {
                            ForEach(row, id: \.self) { b in
                                momButton(b)
                                    .transition(b == .call911 ? .move(edge: .trailing).combined(with: .opacity) : .opacity)
                            }
                        }
                        .animation(Motion.sheet, value: actions)
                    }
                }
                .animation(Motion.sheet, value: quietSheet)
                .padding(.horizontal, 16).padding(.bottom, 16)
            }
            .ignoresSafeArea()
        }
        .animation(.easeOut(duration: 0.3), value: model.card)
        .alert("911", isPresented: $confirm911) {
            Button("Cancel", role: .cancel) {}
            Button("Call") { simulateCall("911") }
        } message: {
            Text("Calls your local emergency number. In this prototype, nothing is dialed.")
        }
    }

    private enum Actions: Equatable { case callBoth, callWatched, love, stale, call911Only }
    private enum MomButton: Hashable { case callWatched, call911, love }

    /// Each state's row, left to right, as the boards draw it. During an alert the right-hand slot
    /// holds Call 911; before one reaches her (M4.1c) it holds Call Mei.
    private var row: [MomButton] {
        switch actions {
        case .callBoth: return [.callWatched, .call911]
        case .call911Only: return [.call911]
        case .callWatched: return [.callWatched]
        case .stale: return [.love, .callWatched]
        case .love: return [.callWatched, .love]
        }
    }

    @ViewBuilder private func momButton(_ b: MomButton) -> some View {
        switch b {
        case .callWatched:
            if actions == .callWatched {
                PrimaryButton(title: callLabel(model.watchedName), fill: Ink.coral, hint: "Calls \(model.watchedName) now.") {
                    simulateCall(model.watchedName)
                }
            } else if actions == .stale {
                // Her location isn't updating (M4.1c, C4): Call Mei is the primary, on the right.
                PrimaryButton(title: callLabel(model.watchedName), hint: "Calls \(model.watchedName) now.") {
                    simulateCall(model.watchedName)
                }
            } else {
                QuietButton(title: callLabel(model.watchedName), height: 54) { simulateCall(model.watchedName) }
                    .frame(width: 132)
            }
        case .call911:
            PrimaryButton(title: callLabel("911"), fill: Ink.coral,
                          hint: "Asks first, then calls your local emergency number.") { confirm911 = true }
        case .love:
            if actions == .stale {
                // Send love steps back to secondary, on the left.
                QuietButton(title: model.loveSent ? "Sent" : "Send love", height: 54, hint: model.loveSent ? "" : "Sends a heart.") {
                    model.sendLove()
                }
                .frame(width: 132)
            } else {
                PrimaryButton(title: model.loveSent ? "Sent" : "Send love", icon: model.loveSent ? IconName.check : nil,
                              hint: model.loveSent ? "" : "Sends a heart.") { model.sendLove() }
                    .animation(.easeOut(duration: 0.2), value: model.loveSent)
            }
        }
    }

    private var quietSheet: Bool { model.card != .none || model.alertSeen || model.locationStale }

    private var actions: Actions {
        if model.locationStale && model.card == .none && model.expectedHome == nil { return .stale }
        switch model.card {
        case .help, .missedLong: return .callBoth
        // She may not be able to talk: Call 911 is the only button (M4.5d).
        case .duress: return .call911Only
        case .missed: return .callWatched
        case .none, .offWay: return .love
        }
    }

    private func callLabel(_ who: String) -> String { calling == who ? "Calling…" : "Call \(who)" }

    /// A simulated call: the button says Calling… for a moment. Nothing is dialled.
    private func simulateCall(_ who: String) {
        model.takeOver()
        Haptic.tick()
        withAnimation(.easeOut(duration: 0.2)) { calling = who }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
            withAnimation(.easeOut(duration: 0.2)) { if calling == who { calling = nil } }
        }
    }

    private var cardTitle: String {
        switch model.card {
        case .help: return "\(model.watchedName) asked for help at 10:34."
        case .missedLong: return "\(model.watchedName) hasn't checked in for 2 minutes."
        case .duress: return "\(model.watchedName) may not be safe"
        default: return "\(model.watchedName) missed her 10:36 check-in."
        }
    }

    private var updatedAt: String {
        switch model.card {
        case .help: return "10:34"
        case .missedLong: return "10:38"
        case .duress: return "10:35"
        default: return "10:36"
        }
    }

    /// MC1b: a calm card, not an alert. Mei left her usual way, when, and where she is now; Call Mei
    /// and Send love stay as they are, with no Call 911.
    private var offWayCard: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("\(model.watchedName) left her usual way").textStyle(.button, Ink.navy)
                .fixedSize(horizontal: false, vertical: true)
            Text("Updated 11:33").textStyle(.alertSpotLabel, Color(0x5A6180))
                .fixedSize(horizontal: false, vertical: true)
            Text("Columbus Ave at W 70th St").textStyle(.alertSpot, Ink.navy)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity, minHeight: 110, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color.white.opacity(0.92)))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(Color(0x1B2A5E, 0.08), lineWidth: 1))
        .floatShadow()
        .accessibilityElement(children: .combine)
    }

    /// The alert card (M4.1, M6.1, M6.1b): what happened, when her spot last updated, and the spot in 24 pt bold.
    private var alertCard: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(cardTitle)
                .textStyle(.button, Ink.coralDeep)
                .fixedSize(horizontal: false, vertical: true)
            if model.card == .duress {
                Text("She canceled with her duress PIN. The alert is still on.")
                    .textStyle(.duressLine, Ink.coralDeep)
                    .fixedSize(horizontal: false, vertical: true)
                Text("Don't call her. She may not be able to talk.")
                    .textStyle(.duressWarn, Ink.coralDeep)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.bottom, 10)
            }
            // Live: when her spot last updated. "Last shared at …" is only for a location that stopped.
            Text("Updated \(updatedAt)")
                .textStyle(.alertSpotLabel, Ink.coralDeep)
                .fixedSize(horizontal: false, vertical: true)
            Text("Amsterdam Ave at W 80th St")
                .textStyle(.alertSpot, Ink.coralDeep)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity, minHeight: 110, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color(0xFBE9EC, 0.96)))
        .floatShadow()
        .accessibilityElement(children: .combine)
    }
}

struct PersonPill: View {
    var photo = "mei"
    var title: String

    var body: some View {
        HStack(spacing: 10) {
            Face(name: photo, size: 32, ring: 2, shadow: false)
            Text(title).textStyle(.momPillTitle, Ink.navy).monospacedDigit()
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.leading, 13).padding(.trailing, 21).padding(.vertical, 12)
        .frame(minHeight: 56)
        .glass(Capsule(), fill: Color.white.opacity(0.78))
        .accessibilityElement(children: .combine)
    }
}

/// M1.2: the map dissolves and a note rises. Sharing has ended.
struct MeiIsHome: View {
    var model: MomModel

    var body: some View {
        ZStack(alignment: .topLeading) {
            LinearGradient(stops: [.init(color: Color(0xF7E3F1), location: 0), .init(color: Color(0xECE6FA), location: 0.45),
                                   .init(color: Color(0xE4EAFC), location: 1)], startPoint: .top, endPoint: .bottom)
            Circle()
                .fill(RadialGradient(colors: [Ink.periwinkle.opacity(0.16), .clear], center: .center, startRadius: 0, endRadius: 140))
                .frame(width: 280, height: 280)
                .offset(x: 61, y: 168)
            let ana = model.watchedName == "Ana"
            Face(name: model.watched, size: ana ? 67 : 96, ring: ana ? 2.5 : 3).offset(x: ana ? 165 : 150, y: ana ? 287 : 257)
            VStack(spacing: 8) {
                Text("\(model.watchedName) is home").textStyle(.display, Ink.navy)
                Text("Sharing ended at \(model.homeTime)").textStyle(.body, Ink.body)
            }
            .frame(width: 402)
            .offset(y: ana ? 382 : 396)
            .accessibilityElement(children: .combine)
            PrimaryButton(title: "Send love", hint: "Sends a heart.") { model.sendLove() }
                .frame(width: 354)
                .offset(x: 24, y: 516)
            Button {} label: {
                Text("Done").textStyle(.button, Ink.navy).frame(width: 120, height: 44)
            }
            .buttonStyle(Pressable())
            .offset(x: 141, y: 575)
            if let toast = model.toast {
                ToastView(toast: toast).frame(width: 402).offset(y: 132).transition(.opacity)
            }
        }
        .frame(width: 402, height: 874, alignment: .topLeading)
        .ignoresSafeArea()
    }
}

/// M2.1: the invite on Mom's Lock Screen.
struct MomLockScreen: View {
    var model: MomModel
    @ScaledMetric(relativeTo: .subheadline) private var s15: CGFloat = 15
    @ScaledMetric(relativeTo: .footnote) private var s13: CGFloat = 13

    var body: some View {
        LockScreenFrame(time: model.clock) {
            VStack(spacing: 0) {
                HStack(alignment: .top, spacing: 12) {
                    Image("mei").resizable().scaledToFill().frame(width: 40, height: 40).clipShape(Circle())
                    VStack(alignment: .leading, spacing: 1) {
                        HStack {
                            Text("Mei").font(.system(size: s15, weight: .semibold)).foregroundStyle(Color(0x1A1A1F))
                            Spacer()
                            Text("now").font(.system(size: s13)).foregroundStyle(Color(0x1A1A1F, 0.72))
                        }
                        Text("Walking home. Home about 10:42 PM.").font(.system(size: s15)).foregroundStyle(Color(0x1A1A1F))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Button { model.openWalk() } label: {
                    Text("View Mei's walk").font(.system(size: s15, weight: .semibold)).foregroundStyle(Color(0x1A1A1F))
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(Capsule().fill(Color.white.opacity(0.92)))
                }
                .buttonStyle(Pressable())
                .padding(.top, 13)
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(Color.white.opacity(0.82)))
            .padding(.horizontal, 16)
            .padding(.bottom, 18)
        }
    }
}

extension TextStyle {
    /// M10.3's "Expected home 11:53".
    static let expectedHome = TextStyle(manrope: false, weight: .medium, size: 17, lineHeight: 22, tracking: 0, relativeTo: .body)
    /// "Updated 10:34", 16 pt semibold, above the spot itself on Mom's alert card.
    static let alertSpotLabel = TextStyle(manrope: true, semibold: true, size: 16, lineHeight: 22, tracking: 0, relativeTo: .callout)
    static let alertSpot = TextStyle(manrope: true, size: 24, lineHeight: 30, tracking: 0, relativeTo: .title)
}

private extension TextStyle {
    /// Mom's status pill: "Mei is walking home", DM Sans SemiBold 15/20.
    static let momPillTitle = TextStyle(manrope: false, weight: .semibold, size: 15, lineHeight: 20, tracking: 0, relativeTo: .subheadline)
}
