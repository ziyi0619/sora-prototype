import SwiftUI

// MARK: - 19 Protect (the second tab)

/// Protect: the tools she sets up before a walk and uses during one. Each card opens its own
/// screen: 19.3, 19.4, 19.5, 17.3, 18.3, 17.4, 14.2 and 14.5.
@MainActor
@Observable
final class ProtectModel {
    /// Screens pushed inside the tab, which keep the tab bar.
    enum Route: Hashable { case missedCheckIn, callMeAway, streetLight }
    /// Screens over the whole phone, tab bar included.
    enum Cover: String, Identifiable {
        case explainer, duress, preview, reset, report, practice, quickExit, fakeCall
        var id: String { rawValue }
        /// A sheet over the dimmed page: the cover appears at once and the sheet rises inside it.
        var isSheet: Bool { self == .explainer || self == .duress || self == .reset || self == .report }
    }
    enum Hold: Equatable { case rest, holding, full }

    var path: [Route] = []
    var cover: Cover?
    /// The dim and the sheet inside a sheet cover.
    var sheetUp = false
    var resetPartly = false
    var reopening = false
    var scroll = ScrollPosition(edge: .top)

    /// Hold for help on the card, and the practice run (19.3).
    var cardHold: Hold = .rest
    var cardFraction: Double = 0
    var practice: Hold = .rest
    var practiceFraction: Double = 0

    /// Call me away (19.5): when the pretend call rings, and whether her phone rings or vibrates.
    var ringsAfter = 5
    var phoneRings = true

    let director = Director()
    /// The report sheet (14.2) runs on its own walk model, so it can open from Protect.
    @ObservationIgnored private(set) var reportWalk: WalkModel?
    /// Hold for help on the card, when the app routes it to the real help flow. Without it, a toast.
    @ObservationIgnored var onHelp: (() -> Void)?
    /// Report what happened, when the app opens its own report sheet. Without it, 14.2 opens here.
    @ObservationIgnored var onReport: (() -> Void)?
    @ObservationIgnored private var holdTimer: Timer?
    @ObservationIgnored private var holdStart: Double = 0
    @ObservationIgnored private var holdingPractice = false
    @ObservationIgnored private var lastStep = -1

    func takeOver() { director.stop() }

    // MARK: Navigation

    func push(_ r: Route, fromUser: Bool = true) {
        if fromUser { takeOver() }
        path.append(r)
    }

    func pop(fromUser: Bool = true) {
        if fromUser { takeOver() }
        if !path.isEmpty { path.removeLast() }
    }

    func open(_ c: Cover, fromUser: Bool = true) {
        if fromUser { takeOver() }
        if c == .report {
            if let onReport { onReport(); return }
            let walk = reportWalk ?? WalkModel()
            reportWalk = walk
            walk.report = .reasons
        }
        sheetUp = false
        if c.isSheet || c == .quickExit || cover != nil {
            instantly { cover = c }
        } else {
            cover = c
        }
        if c.isSheet {
            DispatchQueue.main.async { [weak self] in
                withAnimation(.easeOut(duration: 0.35)) { self?.sheetUp = true }
            }
        }
    }

    func close(fromUser: Bool = true) {
        if fromUser { takeOver() }
        guard let c = cover else { return }
        resetHold(practice: true)
        if c.isSheet {
            withAnimation(.easeIn(duration: 0.3)) { sheetUp = false }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
                guard let self, self.cover == c else { return }
                instantly { self.cover = nil }
                self.resetPartly = false
                self.reportWalk?.report = .none
            }
        } else {
            cover = nil
        }
    }

    func resetPartlyNow(fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(.easeOut(duration: 0.2)) { resetPartly = true }
    }

    /// Quick exit: the plain screen, in one frame. Reopening asks for Face ID first.
    func reopen(fromUser: Bool = true) {
        if fromUser { takeOver() }
        guard cover == .quickExit, !reopening else { return }
        withAnimation(.easeOut(duration: 0.2)) { reopening = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { [weak self] in
            guard let self else { return }
            Haptic.success()
            instantly { self.cover = nil; self.reopening = false }
        }
    }

    /// Try a pretend call (19.5): Lia's call rings after the chosen wait. Lia isn't called.
    func tryPretendCall(fromUser: Bool = true) {
        if fromUser { takeOver() }
        let wait = ringsAfter
        PrototypeNote.show(wait < 60 ? "Lia calls in \(wait) seconds" : "Lia calls in 1 minute")
        DispatchQueue.main.asyncAfter(deadline: .now() + Double(wait)) { [weak self] in
            guard let self, self.cover == nil else { return }
            if self.phoneRings { Haptic.strong() } else { Haptic.rise(3) }
            self.open(.fakeCall, fromUser: false)
        }
    }

    // MARK: Hold for help and its practice

    static let holdDuration: Double = 2

    func beginHold(practice isPractice: Bool, fromUser: Bool = true) {
        if fromUser { takeOver() }
        guard (isPractice ? practice : cardHold) != .full else { return }
        holdTimer?.invalidate()
        holdingPractice = isPractice
        holdStart = uptime()
        lastStep = -1
        setHold(.holding, 0)
        Haptic.rise(0)
        let timer = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tickHold() }
        }
        RunLoop.main.add(timer, forMode: .common)
        holdTimer = timer
    }

    func endHold(fromUser: Bool = true) {
        if fromUser { takeOver() }
        guard (holdingPractice ? practice : cardHold) == .holding else { return }
        holdTimer?.invalidate()
        withAnimation(.easeOut(duration: 0.25)) { setHold(.rest, 0) }
    }

    /// For the demo: the practice ring part way round, as if she were holding.
    func showPractice(_ f: Double) {
        holdingPractice = true
        practice = f >= 1 ? .full : (f > 0 ? .holding : .rest)
        practiceFraction = f
    }

    private func tickHold() {
        let f = min(1, (uptime() - holdStart) / Self.holdDuration)
        setHold(.holding, f)
        // A light haptic as the ring fills, each half second.
        let step = Int(f * 4)
        if step != lastStep { lastStep = step; if step < 4 { Haptic.rise(step) } }
        guard f >= 1 else { return }
        holdTimer?.invalidate()
        setHold(.full, 1)
        Haptic.success()
        if !holdingPractice {
            if let onHelp { onHelp() } else { PrototypeNote.show() }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { [weak self] in
                withAnimation(.easeOut(duration: 0.25)) { self?.resetHold(practice: false) }
            }
        }
    }

    private func setHold(_ h: Hold, _ f: Double) {
        if holdingPractice { practice = h; practiceFraction = f } else { cardHold = h; cardFraction = f }
    }

    private func resetHold(practice isPractice: Bool) {
        if holdingPractice == isPractice { holdTimer?.invalidate() }
        if isPractice { practice = .rest; practiceFraction = 0 } else { cardHold = .rest; cardFraction = 0 }
    }
}

private extension TextStyle {
    /// Practice under the disc: DM Sans SemiBold 17/24 in the link color.
    static let practiceLink = TextStyle(manrope: false, weight: .semibold, size: 17, lineHeight: 24, tracking: 0, relativeTo: .body)
    /// 19.5's Caller row: DM Sans Medium 17/24, and Lia in Regular.
    static let callerRow = TextStyle(manrope: false, weight: .medium, size: 17, lineHeight: 24, tracking: 0, relativeTo: .body)
    static let callerValue = TextStyle(manrope: false, size: 17, lineHeight: 24, tracking: 0, relativeTo: .body)
}

// MARK: - The tab

struct ProtectTab: View {
    @Bindable var model: ProtectModel
    var midnight: Bool

    var body: some View {
        NavigationStack(path: $model.path) {
            ProtectPage(model: model, midnight: midnight)
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: ProtectModel.Route.self) { route in
                    Group {
                        switch route {
                        case .missedCheckIn: MissedCheckInScreen(model: model, midnight: midnight)
                        case .callMeAway: CallMeAwayScreen(model: model, midnight: midnight)
                        case .streetLight: ProtectStreetLight(model: model)
                        }
                    }
                    .toolbar(.hidden, for: .navigationBar)
                }
        }
        .fullScreenCover(item: $model.cover) { cover in
            ProtectCover(model: model, cover: cover, midnight: midnight)
        }
    }
}

/// 14.5 from Protect's Report a street light row.
private struct ProtectStreetLight: View {
    var model: ProtectModel
    var body: some View {
        StreetLightScreen(onBack: { model.pop() }, onDone: {
            model.pop(fromUser: false)
            StreetLightToast.show()
        })
        .toolbar(.hidden, for: .tabBar)
    }
}

/// What a cover shows: a sheet over the dimmed page, the duress preview, the practice run, the plain
/// screen, or the pretend call.
private struct ProtectCover: View {
    @Bindable var model: ProtectModel
    var cover: ProtectModel.Cover
    var midnight: Bool

    var body: some View {
        switch cover {
        case .explainer:
            SheetCover(up: model.sheetUp, onDim: { model.close() }) {
                HowSharingWorksSheet { model.close() }
            }
        case .duress:
            SheetCover(up: model.sheetUp, onDim: { model.close() }) {
                DuressPINSheet(onSeeWhatHappens: { model.open(.preview) }, onClose: { model.close() })
            }
        case .reset:
            SheetCover(up: model.sheetUp, onDim: { model.close() }) {
                SafetyResetSheet(partlyDone: model.resetPartly,
                                 onCancel: { model.close() },
                                 onReset: { model.resetPartlyNow() },
                                 onDone: { model.close() })
            }
        case .report:
            if let walk = model.reportWalk {
                ReportCover(walk: walk, up: model.sheetUp) { model.close(fromUser: false) }
            }
        case .preview:
            DuressPreview { model.open(.duress) }
        case .practice:
            PracticeHoldScreen(model: model, midnight: midnight)
        case .quickExit:
            QuickExitScreen(reopening: model.reopening) { model.reopen() }
        case .fakeCall:
            CallMeAwayScreens { model.close() }
        }
    }
}

/// The report sheet (14.2) over the dimmed page. It closes itself through its walk model.
private struct ReportCover: View {
    var walk: WalkModel
    var up: Bool
    var onClosed: () -> Void

    var body: some View {
        ReportSheet(model: walk)
            .opacity(up ? 1 : 0)
            .offset(y: up ? 0 : 60)
            .presentationBackground(.clear)
            .onChange(of: walk.report) { _, step in
                if step == .none { onClosed() }
            }
    }
}

// MARK: - 19.1 the page (19.1a is its first screen, 19.2 the same page at Midnight)

private struct ProtectPage: View {
    @Bindable var model: ProtectModel
    var midnight: Bool
    @Bindable private var safety = SafetySettings.shared

    private var p: TabPalette { TabPalette(midnight: midnight) }

    var body: some View {
        ZStack(alignment: .top) {
            TabGround(midnight: midnight)
            ScrollView {
                content
                    .padding(.horizontal, 24)
                    .padding(.top, 100)
                    .padding(.bottom, 126)
            }
            .scrollPosition($model.scroll)
            .scrollIndicators(.hidden)
            .ignoresSafeArea()
            // The page fades out above the floating tab bar.
            VStack(spacing: 0) {
                Spacer(minLength: 0)
                LinearGradient(stops: [.init(color: p.scrollEdge.opacity(0), location: 0), .init(color: p.scrollEdge, location: 0.19),
                                       .init(color: p.scrollEdge, location: 1)], startPoint: .top, endPoint: .bottom)
                    .frame(height: 124)
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            // The status bar stays on a fixed band; the page scrolls under it.
            p.topBar.frame(height: 54).frame(maxWidth: .infinity)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .ignoresSafeArea()
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Protect").textStyle(.tabTitle, p.text)
                .accessibilityAddTraits(.isHeader)
                .frame(maxWidth: .infinity, alignment: .leading)
            walksWithYou
            holdCard
            checkInsCard
            missedCard
            tools
            numbers
            reports.id("reports")
        }
    }

    // Who walks with her tonight.
    private var walksWithYou: some View {
        Button { model.open(.explainer) } label: {
            HStack(spacing: 12) {
                ZStack(alignment: .leading) {
                    Face(name: "mom", size: 36, ring: 2)
                    Face(name: "lia", size: 36, ring: 2).offset(x: 28)
                }
                .frame(width: 68, height: 40, alignment: .leading)
                VStack(alignment: .leading, spacing: 0) {
                    Text("Mom & Lia").textStyle(.cardTitle, p.text)
                    Text("Walk with you on Nightwalk").textStyle(.cardLine, p.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Icon(name: .chevron, size: 16, color: p.chevron, lineWidth: 1.17)
            }
            .padding(16)
            .frame(minHeight: 76)
            .tabCard(midnight)
        }
        .buttonStyle(Pressable())
        .accessibilityElement(children: .combine)
        .accessibilityHint("Shows how sharing works.")
    }

    // The big hold-to-help visual is the one target: she holds the disc. Practice sits under it.
    private var holdCard: some View {
        VStack(spacing: 16) {
            HoldRings(fraction: model.cardHold == .rest ? 0.675 : model.cardFraction, midnight: midnight, size: .card)
                .contentShape(Circle())
                .onLongPressGesture(minimumDuration: ProtectModel.holdDuration, maximumDistance: 12) {
                } onPressingChanged: { pressing in
                    pressing ? model.beginHold(practice: false) : model.endHold()
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement()
                .accessibilityLabel("Hold for help")
                .accessibilityHint("Touch and hold for 2 seconds to alert Mom & Lia.")
                .accessibilityAddTraits(.isButton)
                .accessibilityAction(named: "Send help") { model.beginHold(practice: false) }
            VStack(spacing: 4) {
                Text("Hold for help").textStyle(.title.sized(22, 28), p.text)
                Text("Hold 2 seconds to alert Mom & Lia").textStyle(.cardLine, p.secondary)
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .accessibilityHidden(true)
            Button { model.open(.practice) } label: {
                Text("Practice").textStyle(.practiceLink, p.link)
                    .padding(.horizontal, 16)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(Pressable())
            .accessibilityHint("A practice run. Nothing is sent.")
        }
        .padding(.horizontal, 20)
        .padding(.top, 20)
        .padding(.bottom, 12)
        .tabCard(midnight, radius: 28)
    }

    // Check-ins: the ring, how often, and the three choices.
    private var checkInsCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Button { model.push(.missedCheckIn) } label: {
                HStack(spacing: 16) {
                    ProtectCheckInRing(minutes: safety.checkInMinutes, midnight: midnight)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Check-ins").textStyle(.section, p.text)
                        Text("Every \(safety.checkInMinutes) minutes on a walk").textStyle(.cardLine, p.secondary)
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityHint("Shows what happens if you miss a check-in.")
            BoardSegments(options: [(5, "5 min"), (10, "10 min"), (20, "20 min")], selection: $safety.checkInMinutes,
                          midnight: midnight) { model.takeOver() }
        }
        .padding(20)
        .tabCard(midnight)
    }

    // What follows a missed one, on its own card. It opens 19.4.
    private var missedCard: some View {
        Button { model.push(.missedCheckIn) } label: {
            VStack(alignment: .leading, spacing: 12) {
                Text("If you miss one").textStyle(.smallHeading, p.text)
                HStack(spacing: 0) {
                    ladderStep(.bell, p.discBlue, p.link, "Alert", "At once")
                    ladderStep(.sound, p.discBlue, p.link, "Sound", "1 min")
                    ladderStep(.phone, p.discCoral, p.coralGlyph, "Call button", "2 min")
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .tabCard(midnight)
        }
        .buttonStyle(Pressable())
        .accessibilityHint("Shows what happens if you miss a check-in.")
    }

    private func ladderStep(_ icon: IconName, _ fill: Color, _ ink: Color, _ title: String, _ when: String) -> some View {
        VStack(spacing: 8) {
            GlyphDisc(icon: icon, fill: fill, ink: ink)
            VStack(spacing: 8) {
                Text(title).textStyle(.cardLineStrong, p.text)
                Text(when).textStyle(.cardSmall, p.secondary)
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    private var tools: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Tools").textStyle(.section, p.text).accessibilityAddTraits(.isHeader)
            VStack(spacing: 12) {
                HStack(spacing: 12) {
                    tile(title: "Call me away", status: "Pretend call", action: { model.push(.callMeAway) }) {
                        ZStack(alignment: .topLeading) {
                            Face(name: "lia", size: 39.5, ring: 2.2)
                            Circle().fill(Color(0x4558BF)).frame(width: 22, height: 22)
                                .overlay(Icon(name: .phone, size: 12, color: .white, lineWidth: 1.4))
                                .overlay(Circle().strokeBorder(midnight ? Color(0x1B2040) : .white, lineWidth: 2))
                                .offset(x: 28, y: 28)
                        }
                        .frame(width: 48, height: 48, alignment: .topLeading)
                    }
                    tile(title: "Duress PIN", status: safety.duressPIN ? "On" : "Off", action: { model.open(.duress) }) {
                        GlyphDisc(icon: .lock, fill: p.discBlue, ink: p.link, size: 44, glyph: 22)
                    }
                }
                HStack(spacing: 12) {
                    tile(title: "Quick exit", status: "Plain screen", action: { model.open(.quickExit) }) {
                        GlyphDisc(icon: .eyeoff, fill: p.discBlue, ink: p.link, size: 44, glyph: 22)
                    }
                    tile(title: "Safety reset", status: "Remove everyone", action: { model.open(.reset) }) {
                        GlyphDisc(icon: .people, fill: p.discCoral, ink: p.coralGlyph, size: 44, glyph: 22)
                    }
                }
            }
        }
    }

    private func tile<Art: View>(title: String, status: String, action: @escaping () -> Void,
                                 @ViewBuilder art: () -> Art) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 12) {
                art()
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).textStyle(.tileTitle, p.text)
                    Text(status).textStyle(.cardSmall, p.secondary)
                }
                Spacer(minLength: 0)
            }
            .padding(16)
            .frame(maxWidth: .infinity, minHeight: 136, alignment: .topLeading)
            .tabCard(midnight)
        }
        .buttonStyle(Pressable())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }

    // The numbers follow where she is. Calling uses the iPhone's call screen, so the prototype only says so.
    private var numbers: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Text("Emergency numbers").textStyle(.section, p.text).accessibilityAddTraits(.isHeader)
                    .frame(maxWidth: .infinity, alignment: .leading)
                HStack(spacing: 4) {
                    Icon(name: .locate, size: 14, color: p.secondary, lineWidth: 1.2)
                    Text("New York").textStyle(.cardLine, p.secondary)
                }
                .accessibilityElement(children: .combine)
            }
            HStack(spacing: 12) {
                number("911", "Emergency")
                number("311", "City line")
                number("988", "Crisis line")
            }
        }
    }

    private func number(_ digits: String, _ label: String) -> some View {
        Button {
            model.takeOver()
            PrototypeNote.show("In the app, this calls \(digits)")
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(digits).textStyle(.bigNumber, p.text)
                Text(label).textStyle(.cardSmall, p.secondary)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .tabCard(midnight, radius: 22)
        }
        .buttonStyle(Pressable())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Call \(digits), \(label)")
    }

    private var reports: some View {
        VStack(spacing: 0) {
            reportRow("Report what happened", glyph: AnyView(Icon(name: .sent, size: 20, color: p.link, lineWidth: 1.5))) {
                model.open(.report)
            }
            Rectangle().fill(p.rule).frame(height: 1).padding(.leading, 68).accessibilityHidden(true)
            reportRow("Report a street light", glyph: AnyView(StreetLampGlyph(color: p.link))) {
                model.push(.streetLight)
            }
        }
        .tabCard(midnight)
    }

    private func reportRow(_ title: String, glyph: AnyView, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Circle().fill(p.discBlue).frame(width: 40, height: 40).overlay(glyph).accessibilityHidden(true)
                Text(title).textStyle(.rowTitle, p.text).frame(maxWidth: .infinity, alignment: .leading)
                Icon(name: .chevron, size: 16, color: p.chevron, lineWidth: 1.17)
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 64)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }

}

// MARK: - The rings and the capsule

/// Hold for help's rings: two coral halos, the progress arc and the disc with the hand.
struct HoldRings: View {
    enum Size { case card, practice }
    var fraction: Double
    var midnight: Bool
    var size: Size

    var body: some View {
        let card = size == .card
        let outer: CGFloat = card ? 144 : 260
        let inner: CGFloat = card ? 109.7 : 200
        let arc: CGFloat = card ? 89.1 : 168
        let disc: CGFloat = card ? 72 : 140
        let width: CGFloat = card ? 3.43 : 6
        ZStack {
            Circle().fill(Ink.coral.opacity(midnight ? 0.14 : 0.06)).frame(width: outer, height: outer)
            Circle().fill(Ink.coral.opacity(midnight ? 0.24 : 0.10)).frame(width: inner, height: inner)
            Circle().trim(from: 0, to: fraction)
                .stroke(midnight ? Color(0xFF8FA3) : Ink.coral, style: StrokeStyle(lineWidth: width, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .frame(width: arc, height: arc)
            Circle().fill(midnight ? Ink.coral : Color(0xFBE0E5)).frame(width: disc, height: disc)
            Icon(name: .hand, size: card ? 29.1 : 52, color: midnight ? .white : Color(0xB3263F), lineWidth: card ? 2.1 : 3.79)
        }
        .frame(width: outer, height: outer)
        .accessibilityHidden(true)
    }
}

/// The check-in ring: a 64 pt track with the time in the middle.
private struct ProtectCheckInRing: View {
    var minutes: Int
    var midnight: Bool

    var body: some View {
        ZStack {
            Circle().stroke(midnight ? Color.white.opacity(0.16) : Color(0x5972C3, 0.18), lineWidth: 6)
            Circle().trim(from: 0, to: 0.8)
                .stroke(midnight ? Color(0xC9D2FF) : Color(0x4558BF), style: StrokeStyle(lineWidth: 6, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text("\(minutes):00").textStyle(.ringTime, midnight ? .white : Ink.navy).monospacedDigit()
        }
        .frame(width: 58, height: 58)
        .padding(3)
        .accessibilityHidden(true)
    }
}

/// Hold for help on Protect and in the practice run: the kit's 54 pt coral capsule. While she
/// holds, coral fills it from the left and the label turns white over the fill.
struct HoldCapsule: View {
    var state: ProtectModel.Hold
    var fraction: Double
    var midnight: Bool
    var restLabel = "Hold for help"
    var onPress: (Bool) -> Void

    var body: some View {
        let label = state == .rest ? restLabel : (state == .holding ? "Keep holding" : "Sending alert")
        let ink = midnight ? Color.white : Color(0xB3263F)
        let f = state == .full ? 1 : fraction
        content(label, ink)
            .frame(maxWidth: .infinity, minHeight: 50)
            .overlay {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Rectangle().fill(Ink.coral).frame(width: geo.size.width * f)
                        content(label, .white)
                            .frame(width: geo.size.width, height: geo.size.height)
                            .mask(alignment: .leading) { Rectangle().frame(width: geo.size.width * f) }
                    }
                }
                .clipShape(Capsule())
                .allowsHitTesting(false)
            }
            .inSheetGlass(Capsule(), fill: midnight ? Ink.coral.opacity(0.88) : Color(0xFBE0E5, 0.92))
            .padding(2)
            .overlay {
                if state == .rest {
                    Capsule().strokeBorder(Ink.coral.opacity(0.18), lineWidth: 2).padding(-2).allowsHitTesting(false)
                }
            }
            .contentShape(Capsule())
            .onLongPressGesture(minimumDuration: ProtectModel.holdDuration, maximumDistance: 12) {
            } onPressingChanged: { pressing in
                onPress(pressing)
            }
            .accessibilityElement()
            .accessibilityLabel(restLabel)
            .accessibilityHint("Touch and hold for 2 seconds.")
            .accessibilityAddTraits(.isButton)
    }

    private func content(_ label: String, _ ink: Color) -> some View {
        HStack(spacing: 6) {
            Icon(name: .hand, size: 20, color: ink, lineWidth: 1.6)
            Text(label).textStyle(.button, ink).lineLimit(1).minimumScaleFactor(0.8)
        }
        .padding(.horizontal, 12)
    }
}

// MARK: - 19.3 Practice Hold for help

/// Practice runs the real gesture: the ring fills over 2 s as she holds, and nothing is sent.
/// Done returns to Protect.
struct PracticeHoldScreen: View {
    var model: ProtectModel
    var midnight: Bool

    var body: some View {
        let p = TabPalette(midnight: midnight)
        let secondsLeft = max(1, Int((ProtectModel.holdDuration * (1 - model.practiceFraction)).rounded(.up)))
        ZStack(alignment: .top) {
            TabGround(midnight: midnight)
            HStack {
                QuietButton(title: "Done", height: 44, theme: p.theme) { model.close() }
                    .frame(width: 83)
                Spacer()
            }
            .padding(.leading, 16)
            .padding(.top, 56)
            VStack(spacing: 0) {
                Text("Practice, nothing is sent").textStyle(.cardLineStrong, p.secondary)
                    .padding(.top, 116)
                HoldRings(fraction: model.practiceFraction, midnight: midnight, size: .practice)
                    .padding(.top, 54)
                VStack(spacing: 0) {
                    switch model.practice {
                    case .rest:
                        Text("Hold for help").textStyle(.pushedTitle, p.text)
                        Text("Hold the button for 2 seconds").textStyle(.body.sized(17, 22), p.secondary).padding(.top, 8)
                    case .holding:
                        Text("Keep holding").textStyle(.pushedTitle, p.text)
                        Text(secondsLeft == 1 ? "1 second left" : "\(secondsLeft) seconds left").textStyle(.body.sized(17, 22), p.secondary)
                            .monospacedDigit()
                            .padding(.top, 8)
                    case .full:
                        Text("That's it").textStyle(.pushedTitle, p.text)
                        Text("On a walk, Mom & Lia would get your alert.").textStyle(.body.sized(17, 22), p.secondary).padding(.top, 8)
                    }
                }
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 24)
                .padding(.top, 34)
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity)
            VStack {
                Spacer()
                HoldCapsule(state: model.practice, fraction: model.practiceFraction, midnight: midnight,
                            onPress: { pressing in pressing ? model.beginHold(practice: true) : model.endHold() })
                    .frame(width: 161)
                    .padding(.bottom, 46)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .ignoresSafeArea()
    }
}

// MARK: - 19.4 If you miss a check-in

/// Three steps, one minute apart, and I'm OK stops what comes next. Pushed from Check-ins.
struct MissedCheckInScreen: View {
    var model: ProtectModel
    var midnight: Bool
    @Bindable private var safety = SafetySettings.shared

    init(model: ProtectModel, midnight: Bool) {
        self.model = model
        self.midnight = midnight
    }

    private var p: TabPalette { TabPalette(midnight: midnight) }

    var body: some View {
        PushedPage(midnight: midnight, onBack: { model.pop() }) {
            VStack(alignment: .leading, spacing: 20) {
                Text("If you miss a check-in").textStyle(.pushedTitle, p.text)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                VStack(alignment: .leading, spacing: 8) {
                    Text("Check in every").textStyle(.cardTitle, p.text)
                    BoardSegments(options: [(5, "5 min"), (10, "10 min"), (20, "20 min")], selection: $safety.checkInMinutes,
                                  midnight: midnight) { model.takeOver() }
                }
                VStack(alignment: .leading, spacing: 12) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Example check-in").textStyle(.cardTitle, p.text)
                        Text("Every \(safety.checkInMinutes) minutes on a walk").textStyle(.cardLine, p.secondary)
                    }
                    .accessibilityElement(children: .combine)
                    PrimaryButton(title: "I'm OK", icon: .check, height: 52) {
                        model.takeOver()
                        PrototypeNote.show("An example. Nothing is sent.")
                    }
                    .environment(\.kitSurface, .inSheet)
                    .frame(width: 160)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .tabCard(midnight)
                VStack(alignment: .leading, spacing: 0) {
                    Text("After you miss a check-in").textStyle(.cardLineStrong, p.secondary)
                        .padding(.bottom, 12)
                    step(.bell, Color(0x5972C3, midnight ? 0.24 : 0.14), p.link, "0:00", midnight ? Color(0xC9D2FF) : Color(0x4558BF),
                         "Silent alert", "Mom & Lia get your live location", faces: ["mom", "lia"], line: true)
                    step(.sound, Color(0xF2C46B, 0.28), midnight ? Color(0xF2C46B) : Color(0x8A5A00), "1:00",
                         midnight ? Color(0xF2C46B) : Color(0x8A5A00), "A sound", "On your phone. In Night out, it vibrates.",
                         faces: ["mei"], line: true)
                    step(.phone, Color(0xE0455F, midnight ? 0.24 : 0.14), p.coralGlyph, "2:00", midnight ? Color(0xFFB3C0) : Color(0xB22E44),
                         "Call 911 button", "You, Mom & Lia can tap it", faces: ["mei", "mom", "lia"], line: false)
                }
                .padding(.horizontal, 16).padding(.vertical, 20)
                .frame(maxWidth: .infinity, alignment: .leading)
                .tabCard(midnight)
                HStack(spacing: 12) {
                    GlyphDisc(icon: .check, fill: Color(0x6FD3BC, 0.30), ink: midnight ? Color(0x6FD3BC) : Ink.placeInk)
                    Text("I'm OK stops what comes next.").textStyle(.cardTitle, p.text)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
                .padding(16)
                .tabCard(midnight)
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func step(_ icon: IconName, _ fill: Color, _ ink: Color, _ time: String, _ timeInk: Color,
                      _ title: String, _ detail: String, faces: [String], line: Bool) -> some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(spacing: 0) {
                GlyphDisc(icon: icon, fill: fill, ink: ink)
                if line {
                    Rectangle().fill(midnight ? Color.white.opacity(0.14) : Color(0x1B2A5E, 0.12)).frame(width: 2, height: 28)
                }
            }
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 8) {
                    Text(time).textStyle(.ringTime.sized(17, 24), timeInk).monospacedDigit()
                    Text(title).textStyle(.cardTitle, p.text)
                }
                Text(detail).textStyle(.cardLine, p.secondary).fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            // Who gets this step: her own face for the sound, Mom & Lia for the alert, all three for 911.
            ZStack(alignment: .leading) {
                ForEach(Array(faces.enumerated()), id: \.offset) { i, who in
                    Face(name: who, size: 21.5, ring: 1.25).offset(x: CGFloat(i) * 14)
                }
            }
            .frame(width: CGFloat(24 + 14 * (faces.count - 1)), height: 24, alignment: .leading)
            .padding(.top, 2)
            .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
    }
}

/// A pushed screen inside a tab: the ground, the Back button at the top left, and the content from
/// 116 pt down, clear of the floating tab bar.
struct PushedPage<Content: View>: View {
    var midnight: Bool
    /// Where the content starts: 116 pt (19.4), 104 pt (19.5).
    var top: CGFloat = 116
    var onBack: () -> Void
    @ViewBuilder var content: Content

    var body: some View {
        ZStack(alignment: .topLeading) {
            TabGround(midnight: midnight)
            ScrollView {
                content
                    .padding(.horizontal, 24)
                    .padding(.top, top)
                    .padding(.bottom, 120)
            }
            .scrollIndicators(.hidden)
            .ignoresSafeArea()
            TabPalette(midnight: midnight).topBar.frame(height: 54).frame(maxWidth: .infinity)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            GlassBackButton(midnight: midnight, action: onBack)
                .padding(.leading, 16)
                .padding(.top, 56)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .ignoresSafeArea()
    }
}

// MARK: - 19.5 Call me away

/// The call as it will ring: she picks when it rings and how, then tries it. Lia isn't called.
struct CallMeAwayScreen: View {
    @Bindable var model: ProtectModel
    var midnight: Bool

    private var p: TabPalette { TabPalette(midnight: midnight) }

    var body: some View {
        PushedPage(midnight: midnight, top: 104, onBack: { model.pop() }) {
            VStack(alignment: .leading, spacing: 12) {
                Text("Call me away").textStyle(.pushedTitle, p.text).accessibilityAddTraits(.isHeader)
                Text("Pretend call preview").textStyle(.cardLineStrong, p.secondary)
                callerPreview
                Text("Lia isn't called.").textStyle(.cardLine, p.secondary)
                    .frame(maxWidth: .infinity)
                Button { model.takeOver(); PrototypeNote.show() } label: {
                    HStack(spacing: 12) {
                        Text("Caller").textStyle(.callerRow, p.text)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text("Lia").textStyle(.callerValue, p.secondary)
                        Icon(name: .chevron, size: 16, color: p.chevron, lineWidth: 1.17)
                    }
                    .padding(.leading, 16).padding(.trailing, 12)
                    .frame(minHeight: 56)
                    .tabCard(midnight)
                }
                .buttonStyle(Pressable())
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isButton)
                VStack(alignment: .leading, spacing: 8) {
                    Text("Rings after").textStyle(.cardTitle, p.text)
                    BoardSegments(options: [(5, "5 s"), (30, "30 s"), (60, "1 min")], selection: $model.ringsAfter,
                                  midnight: midnight) { model.takeOver() }
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text("Your phone").textStyle(.cardTitle, p.text)
                    BoardSegments(options: [(true, "Rings"), (false, "Vibrates")], selection: $model.phoneRings,
                                  midnight: midnight) { model.takeOver() }
                }
                PrimaryButton(title: "Try a pretend call", height: 54, hint: "Lia isn't called.") {
                    model.tryPretendCall()
                }
                .environment(\.kitSurface, .inSheet)
            }
        }
    }

    private var callerPreview: some View {
        VStack(spacing: 8) {
            Face(name: "lia", size: 50.5, ring: 2.75)
            Text("Lia").font(.system(size: 28)).foregroundStyle(.white)
                .frame(height: 34)
            Text("mobile").font(.system(size: 17)).foregroundStyle(Color.white.opacity(0.72))
                .frame(height: 22)
            HStack(spacing: 96) {
                Circle().fill(Color(0xEB4E3D)).frame(width: 56, height: 56)
                    .overlay(Icon(name: .phone, size: 28, color: .white, lineWidth: 2).rotationEffect(.degrees(135)))
                Circle().fill(Color(0x34C759)).frame(width: 56, height: 56)
                    .overlay(Icon(name: .phone, size: 28, color: .white, lineWidth: 2))
            }
        }
        .padding(.horizontal, 24).padding(.vertical, 16)
        .frame(maxWidth: .infinity, minHeight: 224)
        .background(RoundedRectangle(cornerRadius: 28, style: .continuous)
            .fill(LinearGradient(colors: [Color(0x2B2F4A), Color(0x121422)], startPoint: .top, endPoint: .bottom)))
        .accessibilityElement()
        .accessibilityLabel("Preview: Lia calling, mobile")
    }
}

// MARK: - Demo

extension PhoneDemos {
    /// 19.1a, a scroll to the rest of 19.1, the practice run (19.3), then 19.4 and 19.5.
    static func protect(_ m: ProtectModel) -> [Cue] {
        let d = m.director
        var cues: [Cue] = []
        func at(_ t: Double, _ a: @escaping () -> Void) { cues.append(Cue(t: t, action: a)) }
        func shot(_ t: Double, _ name: String) { at(t) { d.shot(name) } }
        at(0) { d.time("10:45") }
        shot(1.2, "19.1a")
        at(2.0) { withAnimation(.easeInOut(duration: 1.4)) { m.scroll.scrollTo(edge: .bottom) } }
        shot(4.0, "19.1")
        at(4.6) { withAnimation(.easeInOut(duration: 0.8)) { m.scroll.scrollTo(edge: .top) } }
        // 19.3: Practice, then she holds; the ring is halfway round, 1 second left.
        at(5.6) { d.time("10:46"); m.open(.practice, fromUser: false) }
        for i in 0...30 {
            let f = Double(i) / 30 * 0.5
            at(6.6 + Double(i) / 30) { m.showPractice(f) }
        }
        shot(7.8, "19.3")
        at(8.6) { m.close(fromUser: false) }
        // 19.4 from Check-ins, then back; 19.5 from Call me away.
        at(9.2) { d.time("10:45"); m.push(.missedCheckIn, fromUser: false) }
        shot(10.4, "19.4")
        at(11.2) { m.pop(fromUser: false) }
        at(12.0) { m.push(.callMeAway, fromUser: false) }
        shot(13.2, "19.5")
        at(14.0) { m.pop(fromUser: false) }
        at(14.8) { d.end() }
        return cues
    }
}
