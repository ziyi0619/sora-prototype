import SwiftUI

/// The watch in direction C, "Quiet glass", on one grid (675:2445, 805:11083). One screen built from
/// layers that stay put while the walk changes state: the mode's ground, the top row (mode glyph,
/// Mom and Lia's pill, the system time), the main area (the numeral with its light, the turn card, or
/// a headline over the I'm OK lens), the line under the lens, the frost while she holds for help,
/// and the bottom slot.
struct QuietGlassFace: View {
    var model: WalkModel
    var stage: WatchStage
    var size: CGSize

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.isLuminanceReduced) private var luminanceReduced
    /// Holding I'm OK on an alert she raised, by hand.
    @State private var okPress: Double = 0

    init(model: WalkModel, stage: WatchStage, size: CGSize) {
        self.model = model
        self.stage = stage
        self.size = size
    }

    private var g: QGrid { QGrid(size: size, ax: typeSize.isAccessibilitySize) }
    private var screen: WatchScreen { model.watchScreen }
    private var holding: Bool { model.watchHolding }
    private var reduceMotion: Bool { model.reduceMotion || systemReduceMotion }
    /// How far the frost has risen: with her hold, then full while the alert goes out.
    private var frost: Double {
        guard holding else { return 0 }
        return model.hold == .holding ? model.holdFraction : 1
    }

    /// One tint per mode, on every screen of the walk: alerts and Home safe add their light on top.
    private var tint: QuietTint {
        if model.theme.midnight { return .night }
        if model.watchMode == .commute { return .commute }
        switch stage.walk {
        case .nightwalk: return .nightwalk
        case .commute: return .commute
        case .nightOut: return .nightOut
        case .tokyo: return .tokyo
        }
    }

    /// Wrist down (Always On), or the board's D24 and D25 stills.
    private var alwaysOn: Bool { luminanceReduced || stage.forceAlwaysOn }
    /// Reduce Transparency, or the board's opaque card for watchOS 10 and 11 (D26).
    private var opaque: Bool { reduceTransparency || stage.forceOpaque }
    /// The turn card takes the numeral's place: a turn within one block, or directions paused.
    private var cardShown: Bool { (screen == .walking || screen == .checked) && stage.cardUp }
    private var modeGlyph: IconName { model.watchMode == .commute ? .train : stage.walk.icon }
    private var alertLight: Bool { screen == .missed || screen == .alert }

    /// Larger Text, walking: one scroll view with Hold for help pinned (C14).
    private var scrollsWalking: Bool { g.ax && (screen == .walking || screen == .checked) && !stage.cardUp }

    var body: some View {
        let grid = g
        ZStack(alignment: .topLeading) {
            if alwaysOn {
                (tint == .nightwalk || tint == .night ? Color(0x15153D) : tint.ground)
                    .frame(width: grid.w, height: grid.h)
                    .accessibilityHidden(true)
            } else {
                QuietGround(tint: tint, g: grid, home: screen == .home, alert: alertLight)
                    .id(tint)
                    .transition(.opacity)
            }
            frostable(grid)
                .blur(radius: reduceTransparency ? 0 : CGFloat(15 * frost))
                .opacity(max(0, 1 - 2 * frost))
            frostLayer(grid)
            chrome(grid)
            bottomSlot(grid)
        }
        .frame(width: grid.w, height: grid.h, alignment: .topLeading)
        .animation(.easeInOut(duration: 0.3), value: tint)
        .animation(.easeInOut(duration: 0.3), value: screen)
        .animation(.easeOut(duration: 0.25), value: holding)
        .onChange(of: screen == .home, initial: true) { _, home in
            if home { stage.runHome(reduceMotion: reduceMotion) } else { stage.leaveHome() }
        }
        .onChange(of: screen) { old, new in
            // One tap on the wrist when an alert she raised is sent (demos play their own).
            if new == .alert && old != .alert && !model.director.isRunning { Haptic.tick() }
            // After I'm OK the current turn comes back, and taps only if she is still inside 20 s.
            if new == .walking || new == .checked { stage.considerTap(model) }
        }
    }

    // MARK: Everything the frost covers

    @ViewBuilder private func frostable(_ g: QGrid) -> some View {
        ZStack(alignment: .topLeading) {
            if scrollsWalking {
                largerTextWalking(g)
            } else {
                numeralBlock(g, outline: outline(g))
            }
            turnCard(g)
            headline(g)
            lens(g)
            lineUnderLens(g)
            pages(g)
            homeSafe(g)
        }
        .frame(width: g.w, height: g.h, alignment: .topLeading)
    }

    // MARK: The numeral (D1, W5.2)

    private func outline(_ g: QGrid) -> NumeralOutline {
        let digits = model.watchMinutes
        let first = NumeralOutline(digits, size: g.numeralSize, tracking: g.numeralTracking)
        // Two digits keep the full size (13 at 140 pt, D16) while "min" still fits inside the margin.
        let widest = g.w - 2 * g.margin - g.unitGap - 40 * g.k
        guard first.ink.width > widest else { return first }
        let size = g.numeralSize * widest / first.ink.width
        return NumeralOutline(digits, size: size, tracking: -0.04 * size)
    }

    /// Every digit sits on the grid's baseline, its ink starting at the left margin.
    private func inkRect(_ g: QGrid, _ o: NumeralOutline) -> CGRect {
        CGRect(x: g.inkLeft, y: g.numeralBaseline - o.baseline, width: o.ink.width, height: o.ink.height)
    }

    private var numeralOpacity: Double {
        switch screen {
        case .walking, .checked: return stage.cardUp ? 0 : 1
        case .home: return stage.homeStep >= 1 ? 0 : 1
        default: return 0
        }
    }

    private var minutesLabel: String { "\(model.watchMinutes) minutes home" }

    /// "next check-in in 1 minute" (VoiceOver, D28).
    private var checkInValue: String {
        let left = Int((model.countdown).rounded(.up))
        if left >= 60 {
            let minutes = left / 60
            return "next check-in in \(minutes) minute\(minutes == 1 ? "" : "s")"
        }
        return "next check-in in \(left) seconds"
    }

    @ViewBuilder private func numeralBlock(_ g: QGrid, outline o: NumeralOutline) -> some View {
        let ink = inkRect(g, o)
        // "min" and "home" hang from the numeral's baseline, after a gap from its ink.
        let baseline = g.numeralBaseline
        let unitX = ink.maxX + g.unitGap
        ZStack(alignment: .topLeading) {
            // The 8 is a target (about 70 x 105): a tap is I'm OK, as the ring is on the phone.
            Button { model.tapRing() } label: {
                NumeralGlass(outline: o, level: model.watchLight, tint: tint,
                             lightOpacity: holding ? 0.3 : 1, flat: alwaysOn)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .frame(width: ink.width, height: ink.height)
            .offset(x: ink.minX, y: ink.minY)
            .animation(.easeInOut(duration: 0.6), value: model.watchLight)
            .disabled(!(screen == .walking || screen == .checked) || holding)
            .accessibilityLabel(minutesLabel)
            .accessibilityValue(checkInValue)
            .accessibilityHint("Double-tap to check in now.")
            Text(model.watchMinutesUnit)
                .font(QType.manrope(g.unitSize, extraBold: false))
                .foregroundStyle(.white)
                .opacity(alwaysOn ? 0.85 : 1)
                .fixedSize()
                .offset(x: unitX, y: baseline - g.unitAboveBaseline)
                .accessibilityHidden(true)
            Text(model.watchHomeLine)
                .font(QType.dm(g.homeSize, .medium))
                .foregroundStyle(.white.opacity(alwaysOn ? 0.77 : 0.9))
                .fixedSize()
                .offset(x: g.ax ? g.inkLeft - 0.43 : unitX + 0.5 * g.k, y: baseline - g.homeAboveBaseline)
                .accessibilityHidden(true)
        }
        .opacity(numeralOpacity)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: numeralOpacity)
        .allowsHitTesting(numeralOpacity > 0.5)
        .accessibilityHidden(numeralOpacity < 0.5)
    }

    // MARK: The top row: the mode glyph and Mom and Lia's pill, above the frost

    @ViewBuilder private func chrome(_ g: QGrid) -> some View {
        if !scrollsWalking {
            modeIcon(g)
            facesPill(g)
        }
    }

    private func modeIcon(_ g: QGrid) -> some View {
        Icon(name: modeGlyph, size: g.icon.width, color: .white,
             cut: tint.ground, filled: true, lineWidth: 1.17 * g.icon.width / 16)
            .offset(x: g.icon.minX, y: g.icon.minY)
            .accessibilityHidden(true)
    }

    /// The pill stays in the top row on every screen of the walk; at her door Mom and Lia let go.
    private func facesPill(_ g: QGrid) -> some View {
        FacesPill(faces: model.circle, tint: tint, g: g, solid: opaque, flat: alwaysOn,
                  lifted: screen == .home && stage.homeStep >= 2, reduceMotion: reduceMotion)
            .offset(x: g.pillOrigin.x, y: g.pillOrigin.y)
            .opacity(alwaysOn ? 0.7 : 1)
            .accessibilityHidden(screen == .home)
    }

    // MARK: The turn card (D2 to D7, D10 to D15, D17 to D19, D21 to D23, D25 to D28)

    private func cardSpec(_ g: QGrid, street: String) -> CardSpec {
        CardSpec.pick(small: g.small, ax: g.ax, longName: street.count > 14, mediumName: street.count > 10)
    }

    @ViewBuilder private func turnCard(_ g: QGrid) -> some View {
        let spec = cardSpec(g, street: stage.turn?.street ?? "")
        let shown = cardShown
        // The numeral's glass becomes the card in 200 ms and folds back the same way; Reduce Motion
        // swaps it at once. Hold for help never moves.
        TurnCard(turn: stage.directionsPaused ? nil : stage.turn, lastShared: stage.lastShared, spec: spec, k: g.k,
                 tint: tint, opaque: opaque, dimmed: alwaysOn)
            .modifier(CardMorph(p: shown ? 1 : 0, from: inkRect(g, outline(g)), to: spec.frame))
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: shown)
            .allowsHitTesting(false)
            .accessibilityHidden(!shown)
    }

    // MARK: Larger Text, walking (C14)

    private func largerTextWalking(_ g: QGrid) -> some View {
        let o = outline(g)
        let ink = inkRect(g, o)
        let contentHeight = max(g.h, ink.maxY + 60 * g.k + (g.h - g.slot.minY))
        return ZStack(alignment: .topLeading) {
            ScrollView {
                ZStack(alignment: .topLeading) {
                    modeIcon(g)
                    facesPill(g)
                    numeralBlock(g, outline: o)
                }
                .frame(width: g.w, height: contentHeight, alignment: .topLeading)
            }
            .ignoresSafeArea()
            // The slot stays put; the content fades out above it.
            LinearGradient(colors: [tint.ground.opacity(0), tint.ground], startPoint: .top, endPoint: .bottom)
                .frame(width: g.w, height: g.solidTop - g.fadeTop)
                .offset(y: g.fadeTop)
                .allowsHitTesting(false)
            tint.ground
                .frame(width: g.w, height: max(0, g.h - g.solidTop))
                .offset(y: g.solidTop)
                .allowsHitTesting(false)
        }
        .frame(width: g.w, height: g.h, alignment: .topLeading)
    }

    // MARK: The headline over the lens (W4.2, W5.1, W6.1, D5, D20)

    /// "Check-in 0:58" when it falls due, "Alert sent" through the missed ladder (blush), and
    /// "Hold 2 seconds" after an alert she raised.
    private var headlineText: (String, Color)? {
        switch screen {
        case .due: return ("Check-in \(model.watchDueTime)", .white)
        case .missed: return (model.missed == .sending ? "Sending alert" : "Alert sent", Color(0xFFD3DB))
        case .alert: return ("Hold 2 seconds", .white)
        default: return nil
        }
    }

    @ViewBuilder private func headline(_ g: QGrid) -> some View {
        if let line = headlineText {
            let text = line.0, color = line.1
            Text(text)
                .font(QType.rounded(g.headlineSize, .semibold))
                .foregroundStyle(color)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: g.w - 2 * g.margin, alignment: .leading)
                .offset(x: g.headline.x, y: g.headline.y)
                .accessibilityLabel(headlineSpoken(text))
                .accessibilityAddTraits(.isHeader)
                .transition(.opacity)
        }
    }

    private func headlineSpoken(_ text: String) -> String {
        if screen == .missed && model.missed != .sending { return "Alert sent to \(model.circleNames)" }
        return text
    }

    // MARK: The I'm OK lens (178 x 64, one line)

    @ViewBuilder private func lens(_ g: QGrid) -> some View {
        let shown = model.watchShowsLens
        let rect = g.lens
        let r = g.lensRadius
        // The glass: one object that stretches out of the numeral and drops back into it.
        LensGlass(radius: r, tint: tint, solid: opaque)
            .modifier(LensMorph(p: shown ? 1 : 0, from: inkRect(g, outline(g)), mid: g.morphMid, to: rect))
            .animation(shown ? .easeInOut(duration: 0.5) : .easeOut(duration: 0.6), value: shown)
            .allowsHitTesting(false)
        if shown {
            lensControl(g, rect: rect, radius: r)
                .frame(width: rect.width, height: rect.height)
                .offset(x: rect.minX, y: rect.minY)
                .transition(.asymmetric(insertion: .opacity.animation(.easeOut(duration: 0.2).delay(0.3)),
                                        removal: .opacity.animation(.easeOut(duration: 0.15))))
        }
    }

    @ViewBuilder private func lensControl(_ g: QGrid, rect: CGRect, radius: CGFloat) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .circular)
        switch screen {
        case .alert:
            // After an alert she raised, I'm OK is held for 2 s, with a light running round the
            // lens; Double Tap is off.
            alertLensContent(g, rect: rect, radius: radius)
                .contentShape(shape)
                .onLongPressGesture(minimumDuration: 2, maximumDistance: 20) {
                    model.takeOver()
                    model.faceIDResult(true)
                } onPressingChanged: { pressing in
                    if pressing {
                        Haptic.tick()
                        withAnimation(.linear(duration: 2)) { okPress = 1 }
                    } else {
                        withAnimation(.easeOut(duration: 0.25)) { okPress = 0 }
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Hold for I'm OK")
                .accessibilityHint("Touch and hold for 2 seconds to tell \(model.circleNames) you're OK.")
                .accessibilityAddTraits(.isButton)
        default:
            Button {
                if screen == .missed { model.imOK() } else { model.tapRing() }
            } label: {
                okText(g)
                    .frame(width: rect.width, height: rect.height)
                    .contentShape(shape)
            }
            .buttonStyle(.plain)
            // Double Tap is I'm OK when a check-in is due and through the missed ladder.
            .modifier(DoubleTap(on: !holding))
            .accessibilityLabel("I'm OK")
            .accessibilityValue(lensValue)
        }
    }

    private var lensValue: String {
        if screen == .missed {
            switch model.missed {
            case .sound, .call: return "\(alertKind) on your phone"
            case .sending: return "Sending an alert to \(model.circleNames)"
            default: return "Alert sent. \(alertKind) on your phone in \(model.watchSoundTime)"
            }
        }
        return "Check-in due, \(model.watchDueTime) left"
    }

    /// Night out rings her phone with a vibration, not a sound (D20).
    private var alertKind: String { stage.walk == .nightOut ? "Vibration" : "Sound" }

    private func okText(_ g: QGrid) -> some View {
        Text("I'm OK")
            .font(QType.manrope(g.okSize))
            .tracking(-0.6)
            .foregroundStyle(.white)
            .lineLimit(1)
            .fixedSize()
    }

    private func alertLensContent(_ g: QGrid, rect: CGRect, radius: CGFloat) -> some View {
        let lit = max(okPress, stage.okHold)
        return ZStack {
            LensTrack(radius: radius)
                .stroke(Color.white.opacity(0.3), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
            // The light runs round the lens clockwise from 12 o'clock over 2 s (W4.3).
            LensTrack(radius: radius)
                .trim(from: 0, to: CGFloat(min(1, max(0, lit))))
                .stroke(Color.white, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
            okText(g)
        }
        .frame(width: rect.width, height: rect.height)
    }

    // MARK: The line under the lens

    @ViewBuilder private func lineUnderLens(_ g: QGrid) -> some View {
        switch screen {
        case .missed:
            switch model.missed {
            case .alertSent:
                centredLine(g, "\(alertKind) \(model.watchSoundTime)", color: .white)
            case .sound, .call:
                centredLine(g, "\(alertKind) on your phone", color: .white)
            default:
                EmptyView()
            }
        case .alert:
            centredLine(g, "Alert sent at \(model.helpAt)", color: Color(0xFFD3DB))
                .accessibilityLabel("Alert sent to \(model.circleNames) at \(model.helpAt)")
        default:
            EmptyView()
        }
    }

    private func centredLine(_ g: QGrid, _ text: String, color: Color) -> some View {
        Text(text)
            .font(QType.dm(g.lineSize, .semibold))
            .foregroundStyle(color)
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(width: g.w - 2 * g.margin)
            .offset(x: g.margin, y: g.underLensTop)
            .transition(.opacity)
    }

    // MARK: Holding for help: the screen frosts, the frost card takes the main area, the slot fills (W4.1)

    @ViewBuilder private func frostLayer(_ g: QGrid) -> some View {
        if holding {
            let card = RoundedRectangle(cornerRadius: g.mainRadius, style: .circular)
            ZStack(alignment: .topLeading) {
                // Reduce Transparency: a solid tinted panel instead of the frost.
                tint.frost.opacity(reduceTransparency ? 0.96 * min(1, frost * 1.4) : 0.34 * frost)
                    .frame(width: g.w, height: g.h)
                Group {
                    if opaque {
                        card.fill(tint.opaqueCard)
                            .overlay(card.strokeBorder(Color.white.opacity(0.22), lineWidth: 1))
                    } else {
                        GlassShape(shape: card, tint: Color.white.opacity(0.08), clear: true)
                    }
                }
                .frame(width: g.main.width, height: g.main.height)
                .offset(x: g.main.minX, y: g.main.minY)
                .opacity(min(1, frost * 4))
                VStack(spacing: 0) {
                    Icon(name: .hand, size: g.hand.width, color: .white, lineWidth: 2)
                    Text(model.hold == .full || model.help == .sending ? "Sending alert" : "Keep holding")
                        .font(QType.dm(g.lineSize, .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .padding(.top, g.keepHoldingTop - g.hand.maxY)
                }
                .frame(width: g.w)
                .offset(y: g.hand.minY)
                .accessibilityElement(children: .combine)
            }
            .allowsHitTesting(false)
            .transition(.opacity)
        }
    }

    // MARK: The bottom slot

    @ViewBuilder private func bottomSlot(_ g: QGrid) -> some View {
        if screen == .home {
            // Done, in the kit primary as tinted Liquid Glass, so the ground shows through (D8).
            Button { model.done() } label: {
                Text("Done")
                    .font(QType.rounded(g.slotLabel, .semibold))
                    .foregroundStyle(Color(0x1B2A5E))
                    .frame(width: g.slot.width, height: g.slot.height)
                    .background {
                        if opaque {
                            Capsule().fill(Color(0xD3DAFF)).figmaShadow(Color(0x10183F, 0.18), y: 2, blur: 6)
                        } else {
                            GlassShape(shape: Capsule(), tint: Color(0xD3DAFF, 0.7), interactive: true)
                        }
                    }
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .offset(x: g.slot.minX, y: g.slot.minY)
            .opacity(stage.homeStep >= 3 ? 1 : 0)
        } else {
            HoldSlot(g: g, holding: holding, fraction: frost, dimmed: alwaysOn, solid: opaque)
                .contentShape(Capsule())
                .onLongPressGesture(minimumDuration: WalkModel.holdDuration + 0.3, maximumDistance: 12) {
                } onPressingChanged: { pressing in
                    if pressing { model.beginHold() } else { model.endHold() }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Hold for help")
                .accessibilityHint("Touch and hold for 2 seconds to alert \(model.circleNames).")
                .accessibilityAddTraits(.isButton)
                // A named action too, so VoiceOver can send help without a hold.
                .accessibilityAction(named: Text("Send help alert")) {
                    model.beginHold()
                    model.settle()
                }
                .offset(x: g.slot.minX, y: g.slot.minY)
                .animation(.easeOut(duration: 0.2), value: holding)
        }
    }

    // MARK: Home safe (D8, C18)

    @ViewBuilder private func homeSafe(_ g: QGrid) -> some View {
        if screen == .home {
            let settled = stage.homeStep >= 3
            let line = 1.366 * g.homeTitleSize
            ZStack(alignment: .topLeading) {
                VStack(alignment: .leading, spacing: -0.4 * g.homeTitleSize) {
                    Text("Home")
                    Text("safe!").padding(.leading, 1.2 * g.k)
                }
                .font(QType.manrope(g.homeTitleSize))
                .tracking(-0.03 * g.homeTitleSize)
                .foregroundStyle(.white)
                .fixedSize()
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Home safe!")
                .accessibilityAddTraits(.isHeader)
                VStack(alignment: .leading, spacing: -2.5 * g.k) {
                    Text(FacesPill.shortNames(model.circle))
                    Text("can't see you now")
                }
                .font(QType.dm(g.proofSize, .medium))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .frame(width: g.w - 2 * g.homeTitle.x, alignment: .leading)
                .offset(x: 2.7 * g.k, y: max(2 * line - 0.4 * g.homeTitleSize, g.proofTop - g.homeTitle.y))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(model.circleNames) can't see you now")
            }
            .offset(x: g.homeTitle.x, y: g.homeTitle.y + (settled || reduceMotion ? 0 : 6))
            .opacity(settled ? 1 : 0)
        }
    }

    // MARK: The turn, Mom's words and replies (the walking demo), on the same grid

    @ViewBuilder private func pages(_ g: QGrid) -> some View {
        switch screen {
        case .turn: turnPage(g).transition(.opacity)
        case .words: wordsPage(g).transition(.opacity)
        case .replies: repliesPage(g).transition(.opacity)
        default: EmptyView()
        }
    }

    /// The phone's next turn, as the turn card in the main area.
    private func turnPage(_ g: QGrid) -> some View {
        let turn = WatchTurn.page(model.turnStreet, model.turnDistance)
        let spec = cardSpec(g, street: turn.street)
        return TurnCard(turn: turn, lastShared: stage.lastShared, spec: spec, k: g.k,
                        tint: tint, opaque: opaque, dimmed: alwaysOn)
            .offset(x: spec.frame.minX, y: spec.frame.minY)
    }

    /// Mom's words beside her face, and one reply in the kit primary at the foot of the main area
    /// (8.3, in C's materials: her 20 pt face at 15, 52; the words at 45, 50; the reply at 15, 118).
    private func wordsPage(_ g: QGrid) -> some View {
        let reply = CGRect(x: g.main.minX, y: g.main.maxY - g.slot.height, width: g.main.width, height: g.slot.height)
        return ZStack(alignment: .topLeading) {
            Face(name: "mom", size: 20 * g.k, ring: 1.5 * g.k, shadow: false)
                .offset(x: g.margin, y: 52 * g.k)
                .accessibilityHidden(true)
            Text("I'm with you 💜")
                .font(QType.dm(g.ax ? g.lineSize : 15, .medium))
                .foregroundStyle(.white)
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)
                .frame(width: g.w - 45 * g.k - g.margin, alignment: .leading)
                .offset(x: 45 * g.k, y: 50 * g.k)
                .accessibilityLabel("Mom: I'm with you.")
            Button { model.sendReply() } label: {
                Text(model.replySent ? "Sent" : "Almost home")
                    .font(QType.rounded(g.slotLabel, .semibold))
                    .foregroundStyle(Color(0x1B2A5E))
                    .frame(width: reply.width, height: reply.height)
                    .background { replyGlass(Capsule(), primary: true) }
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .offset(x: reply.minX, y: reply.minY)
            .accessibilityLabel(model.replySent ? "Sent" : "Reply Almost home")
        }
    }

    /// Today's three replies to Mom (8.3b, in C's materials): three 40 pt rows from y 44 filling the
    /// main area, 6 pt in from the margin, with hairlines between them.
    private func repliesPage(_ g: QGrid) -> some View {
        let rows = ["💜", "👋", "Almost home"]
        let rowH = 40 * g.k
        return ZStack(alignment: .topLeading) {
            ForEach(Array(rows.enumerated()), id: \.offset) { i, label in
                let top = (44 + CGFloat(i) * 41) * g.k
                Button { model.sendReply(label) } label: {
                    Text(label)
                        .font(i < 2 ? QType.dm(20, .medium) : QType.dm(g.ax ? g.lineSize : 16, .medium))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .padding(.leading, 6 * g.k)
                        .frame(width: g.main.width, height: rowH, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .offset(x: g.main.minX, y: top)
                .accessibilityLabel("Reply to Mom: \(i == 0 ? "heart" : (i == 1 ? "wave" : label))")
                if i < 2 {
                    Rectangle().fill(Color.white.opacity(0.12))
                        .frame(width: g.main.width, height: 1)
                        .offset(x: g.main.minX, y: top + rowH)
                        .accessibilityHidden(true)
                }
            }
        }
    }

    @ViewBuilder private func replyGlass(_ shape: Capsule, primary: Bool) -> some View {
        if opaque {
            shape.fill(primary ? Color(0xD3DAFF) : tint.opaqueCard)
        } else {
            GlassShape(shape: shape, tint: primary ? Color(0xD3DAFF, 0.7) : Color.white.opacity(0.12), interactive: true)
        }
    }
}

/// Double Tap answers I'm OK when a check-in is due and through the missed ladder.
struct DoubleTap: ViewModifier {
    var on: Bool
    func body(content: Content) -> some View {
        if on { content.handGestureShortcut(.primaryAction) } else { content }
    }
}
