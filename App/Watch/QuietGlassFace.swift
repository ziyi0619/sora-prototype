import SwiftUI

/// The watch in direction C, "Quiet glass". One screen built from layers that stay put while the
/// walk changes state: the ground, the numeral with its light, the faces pill, the I'm OK lens,
/// the line under it, the frost while she holds for help, and the bottom slot.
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

    private var tint: QuietTint {
        switch screen {
        case .home: return .home
        case .missed, .alert: return .coral
        default:
            if model.theme.midnight { return .night }
            if model.watchMode == .commute { return .commute }
            switch stage.walk {
            case .nightwalk: return .nightwalk
            case .commute: return .commute
            case .nightOut: return .nightOut
            case .tokyo: return .tokyo
            }
        }
    }

    /// Wrist down (Always On), or the board's D24 and D25 stills.
    private var alwaysOn: Bool { luminanceReduced || stage.forceAlwaysOn }
    /// Reduce Transparency, or the board's opaque card for watchOS 10 and 11 (D26).
    private var opaque: Bool { reduceTransparency || stage.forceOpaque }
    /// The turn card takes the numeral's place: a turn within one block, or directions paused.
    private var cardShown: Bool { (screen == .walking || screen == .checked) && stage.cardUp }
    private var modeGlyph: IconName { model.watchMode == .commute ? .train : stage.walk.icon }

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
                QuietGround(tint: tint, g: grid)
                    .id(tint)
                    .transition(.opacity)
            }
            if screen == .alert {
                // C4: a faint blush frost over the ground.
                Color(0xF2A9BC, 0.12).accessibilityHidden(true)
            }
            frostable(grid)
                .blur(radius: reduceTransparency ? 0 : CGFloat(15 * frost))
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
                facesPill(g)
            }
            turnCard(g)
            lens(g)
            missedTitle(g)
            lineUnderLens(g)
            pages(g)
            homeSafe(g)
        }
        .frame(width: g.w, height: g.h, alignment: .topLeading)
    }

    // MARK: The numeral

    private func outline(_ g: QGrid) -> NumeralOutline {
        let digits = model.watchMinutes
        let first = NumeralOutline(digits, size: g.numeralSize, tracking: g.numeralTracking)
        // Two digits: the numeral shrinks to keep "min" and the arrival beside it.
        let widest = 92 * g.k
        guard first.ink.width > widest else { return first }
        let size = g.numeralSize * widest / first.ink.width
        return NumeralOutline(digits, size: size, tracking: -0.04 * size)
    }

    private func inkRect(_ g: QGrid, _ o: NumeralOutline) -> CGRect {
        // Two digits (13 at 104 pt, D16) sit centred on the single digit's ink box.
        let box = 0.75 * g.numeralSize
        let y = model.watchMinutes.count > 1 ? g.inkTop + max(0, box - o.ink.height) / 2 : g.inkTop
        return CGRect(x: g.inkLeft, y: y, width: o.ink.width, height: o.ink.height)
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
        // "min" and the arrival hang from the numeral's baseline; two digits keep the single digit's.
        let baseline = model.watchMinutes.count > 1 ? g.inkTop + 0.735 * g.numeralSize : ink.minY + o.baseline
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
                .monospacedDigit()
                .offset(x: g.ax ? g.inkLeft - 0.43 : unitX + 0.5 * g.k, y: baseline - g.homeAboveBaseline)
                .accessibilityHidden(true)
        }
        .opacity(numeralOpacity)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: numeralOpacity)
        .allowsHitTesting(numeralOpacity > 0.5)
        .accessibilityHidden(numeralOpacity < 0.5)
    }

    // MARK: The faces pill

    private var pillShown: Bool {
        guard !holding else { return false }
        switch screen {
        case .walking, .checked, .home: return true
        default: return false
        }
    }

    private func facesPill(_ g: QGrid) -> some View {
        let compact = cardShown
        let box = FacesPill.size(model.circle.count, g, compact: compact)
        let origin = compact ? CGPoint(x: g.small ? 34 : 38, y: g.small ? 12 : 13)
                             : CGPoint(x: g.pill.maxX - box.width, y: g.pill.minY)
        return FacesPill(faces: model.circle, tint: tint, g: g, solid: opaque,
                         lifted: screen == .home && stage.homeStep >= 2, reduceMotion: reduceMotion, compact: compact)
            .offset(x: origin.x, y: origin.y)
            .opacity(pillShown ? (alwaysOn ? 0.7 : 1) : 0)
            .animation(.easeOut(duration: 0.25), value: pillShown)
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: compact)
            .accessibilityHidden(!pillShown)
    }

    // MARK: The turn card (D2 to D7, D10 to D15, D17 to D19, D21 to D23, D25 to D28)

    private func cardSpec(_ g: QGrid) -> CardSpec {
        CardSpec.pick(small: g.small, ax: g.ax, longName: (stage.turn?.street.count ?? 0) > 14)
    }

    @ViewBuilder private func turnCard(_ g: QGrid) -> some View {
        let spec = cardSpec(g)
        let shown = cardShown
        // The numeral's glass becomes the card in 200 ms and folds back the same way; Reduce Motion
        // swaps it at once. Hold for help never moves.
        TurnCard(turn: stage.directionsPaused ? nil : stage.turn, lastShared: stage.lastShared, spec: spec, k: g.k,
                 glow: tint.glow, opaque: opaque, opaqueFill: tint.opaqueCard, dimmed: alwaysOn)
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

    // MARK: The I'm OK lens

    private var lensRect: CGRect {
        switch screen {
        case .missed: return g.missedLens
        case .alert: return g.alertLens
        default: return g.dueLens
        }
    }

    @ViewBuilder private func lens(_ g: QGrid) -> some View {
        let shown = model.watchShowsLens
        let rect = lensRect
        let r = g.lensRadius(rect)
        // The glass: one object that stretches out of the numeral and drops back into it.
        LensGlass(radius: r, edge: screen != .alert, solid: reduceTransparency)
            .modifier(LensMorph(p: shown ? 1 : 0, from: inkRect(g, outline(g)), mid: g.morphMid, to: rect))
            .animation(shown ? .easeInOut(duration: 0.5) : .easeOut(duration: 0.6), value: shown)
            .animation(.easeInOut(duration: 0.3), value: rect)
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
                .accessibilityHint("Touch and hold for 2 seconds to tell Mom and Lia you're OK.")
                .accessibilityAddTraits(.isButton)
        default:
            Button {
                if screen == .missed { model.imOK() } else { model.tapRing() }
            } label: {
                lensContent(g, rect: rect)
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
            case .sound, .call: return "A sound is playing on your phone"
            case .sending: return "Sending an alert to \(model.circleNames)"
            default: return "Alert sent. \(stage.walk == .nightOut ? "Vibration" : "Sound") on your phone in \(model.watchSoundTime)"
            }
        }
        return "Check-in due, \(model.watchDueTime) left"
    }

    @ViewBuilder private func lensContent(_ g: QGrid, rect: CGRect) -> some View {
        ZStack(alignment: .top) {
            if screen == .missed {
                if model.missed == .sound || model.missed == .call {
                    okText(g.missedOK)
                        .frame(height: rect.height)
                } else {
                    okText(g.missedOK).offset(y: g.missedOKTop)
                    Text("\(stage.walk == .nightOut ? "Vibration" : "Sound") \(model.watchSoundTime)")
                        .font(QType.dm(g.lineSize, .semibold))
                        .foregroundStyle(.white.opacity(0.92))
                        .monospacedDigit()
                        .fixedSize()
                        .offset(y: g.missedSubTop)
                }
            } else {
                okText(g.dueOK).offset(y: g.dueOKTop)
                HStack(spacing: 0) {
                    if g.dueRowFaces {
                        rowFaces(ring: .white)
                            .padding(.trailing, 7.3)
                    }
                    Text(model.watchDueTime)
                        .font(QType.dm(g.lineSize, .semibold))
                        .foregroundStyle(.white.opacity(0.92))
                        .monospacedDigit()
                        .contentTransition(.numericText(countsDown: true))
                        .fixedSize()
                }
                .offset(y: g.dueRowTop)
            }
        }
        .frame(width: rect.width, height: rect.height, alignment: .top)
    }

    private func okText(_ size: CGFloat) -> some View {
        Text("I'm OK")
            .font(QType.manrope(size))
            .tracking(-0.6)
            .foregroundStyle(.white)
            .lineLimit(1)
            .fixedSize()
    }

    private func alertLensContent(_ g: QGrid, rect: CGRect, radius: CGFloat) -> some View {
        let lit = max(okPress, stage.okHold)
        return ZStack(alignment: .top) {
            LensTrack(radius: radius)
                .stroke(Color.white.opacity(0.3), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
            // The light runs round the lens clockwise from 12 o'clock over 2 s.
            LensTrack(radius: radius)
                .trim(from: 0, to: CGFloat(min(1, max(0, lit))))
                .stroke(Color.white, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
            Text("Hold for")
                .font(QType.dm(g.lineSize, .semibold))
                .foregroundStyle(.white.opacity(0.92))
                .fixedSize()
                .offset(y: g.alertHoldForTop)
            okText(g.alertOK).offset(y: g.alertOKTop)
        }
        .frame(width: rect.width, height: rect.height, alignment: .top)
    }

    /// Mom and Lia, small, in a row: white rings in the lens, blush rings on the coral ground.
    private func rowFaces(ring: Color) -> some View {
        HStack(spacing: 3) {
            ForEach(Array(model.circle.enumerated()), id: \.offset) { _, name in
                Face(name: name, size: g.rowFace, ring: 2, ringColor: ring, shadow: false)
            }
        }
    }

    // MARK: Lines around the lens

    @ViewBuilder private func missedTitle(_ g: QGrid) -> some View {
        if screen == .missed {
            // Its own line from 10:36, so 10:38 only adds 911.
            Text("Are you okay?")
                .font(QType.rounded(g.titleSize, .semibold))
                .foregroundStyle(Color(0xFFD3DB))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: g.w - 2 * g.title.x - 30, alignment: .leading)
                .offset(x: g.title.x, y: g.title.y)
                .accessibilityAddTraits(.isHeader)
                .transition(.opacity)
        }
    }

    @ViewBuilder private func lineUnderLens(_ g: QGrid) -> some View {
        switch screen {
        case .missed:
            switch model.missed {
            case .alertSent:
                statusRow(g, text: "Alert sent", top: g.missedRowTop)
            case .sound, .call:
                centredLine(g, "Sound on your phone", top: g.soundLineTop)
            default:
                EmptyView()
            }
        case .alert:
            statusRow(g, text: "Alert sent · \(model.helpAt)", top: g.alertRowTop)
        default:
            EmptyView()
        }
    }

    private func statusRow(_ g: QGrid, text: String, top: CGFloat) -> some View {
        HStack(spacing: 0) {
            if g.rowFaces {
                rowFaces(ring: Color(0xFFB3C1)).padding(.trailing, 7.62)
            }
            Text(text)
                .font(QType.dm(g.lineSize, .semibold))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .monospacedDigit()
        }
        .frame(width: g.w - 16)
        .offset(x: 8, y: top)
        .accessibilityElement(children: .combine)
        .transition(.opacity)
    }

    private func centredLine(_ g: QGrid, _ text: String, top: CGFloat) -> some View {
        Text(text)
            .font(QType.dm(g.lineSize, .semibold))
            .foregroundStyle(.white)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(width: g.w - 24)
            .offset(x: 12, y: top)
            .transition(.opacity)
    }

    // MARK: Holding for help: the screen frosts evenly and only the slot fills (C5, C11)

    @ViewBuilder private func frostLayer(_ g: QGrid) -> some View {
        if holding {
            ZStack(alignment: .topLeading) {
                // Reduce Transparency: a solid tinted panel instead of the frost.
                tint.frost.opacity(reduceTransparency ? 0.96 * min(1, frost * 1.4) : 0.34 * frost)
                    .frame(width: g.w, height: g.h)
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

    // MARK: Above the frost: the mode glyph

    @ViewBuilder private func chrome(_ g: QGrid) -> some View {
        if !scrollsWalking {
            modeIcon(g)
        }
    }

    private var iconShown: Bool {
        switch screen {
        case .walking, .checked, .due, .turn, .words: return true
        default: return false
        }
    }

    private func modeIcon(_ g: QGrid) -> some View {
        Icon(name: modeGlyph, size: g.icon.width, color: .white,
             cut: tint.ground, filled: true, lineWidth: 1.17 * g.icon.width / 16)
            .offset(x: g.icon.minX, y: g.icon.minY)
            .opacity(iconShown ? 1 : 0)
            .accessibilityHidden(true)
    }

    // MARK: The bottom slot

    @ViewBuilder private func bottomSlot(_ g: QGrid) -> some View {
        if screen == .home {
            Button { model.done() } label: {
                Text("Done")
                    .font(QType.rounded(g.slotLabel, .semibold))
                    .foregroundStyle(Color(0x1B2A5E))
                    .frame(width: g.slot.width, height: g.slot.height)
                    .background(Capsule().fill(Color.white.opacity(0.94)))
                    .figmaShadow(Color(0x10183F, 0.12), y: 2, blur: 8)
            }
            .buttonStyle(.plain)
            .offset(x: g.slot.minX, y: g.slot.minY)
            .opacity(stage.homeStep >= 3 ? 1 : 0)
        } else {
            HoldSlot(g: g, holding: holding, fraction: frost, dimmed: alwaysOn)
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

    // MARK: Home safe (C6, C18)

    @ViewBuilder private func homeSafe(_ g: QGrid) -> some View {
        if screen == .home {
            let settled = stage.homeStep >= 3
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: -0.391 * g.homeTitleSize) {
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
                VStack(alignment: .leading, spacing: -2) {
                    Text(model.circleNames)
                    Text("can't see you now")
                }
                .font(QType.dm(g.proofSize, .medium))
                .foregroundStyle(.white.opacity(0.92))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .frame(width: g.w - 2 * g.homeTitle.x, alignment: .leading)
                .padding(.top, max(0, g.proofTop - g.homeTitle.y - 2.341 * g.homeTitleSize))
                .accessibilityElement(children: .combine)
            }
            .offset(x: g.homeTitle.x, y: g.homeTitle.y + (settled || reduceMotion ? 0 : 6))
            .opacity(settled ? 1 : 0)
        }
    }

    // MARK: The turn, Mom's words and replies (not on board C: drawn in its materials)

    @ViewBuilder private func pages(_ g: QGrid) -> some View {
        switch screen {
        case .turn: turnPage(g).transition(.opacity)
        case .words: wordsPage(g).transition(.opacity)
        case .replies: repliesPage(g).transition(.opacity)
        default: EmptyView()
        }
    }

    private func turnPage(_ g: QGrid) -> some View {
        ZStack(alignment: .topLeading) {
            // A left turn is the right-turn glyph mirrored, so the arrow matches its words.
            Icon(name: .turn, size: 44 * g.k, color: .white, lineWidth: 3)
                .scaleEffect(x: model.turnStreet.hasPrefix("Left") ? -1 : 1, y: 1)
                .offset(x: g.inkLeft - 4, y: 56 * g.k)
            Text(model.turnDistance.replacingOccurrences(of: " mi", with: ""))
                .font(QType.manrope(56 * g.k))
                .tracking(-1.2)
                .foregroundStyle(.white)
                .fixedSize()
                .offset(x: 66 * g.k, y: 44 * g.k)
            Text("mi")
                .font(QType.manrope(g.unitSize, extraBold: false))
                .foregroundStyle(.white)
                .fixedSize()
                .offset(x: 150 * g.k, y: 74 * g.k)
            Text(model.turnStreet)
                .font(QType.dm(g.homeSize, .medium))
                .foregroundStyle(.white.opacity(0.9))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(width: g.w - 2 * g.inkLeft, alignment: .leading)
                .offset(x: g.inkLeft, y: 124 * g.k)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("In \(model.turnDistance.replacingOccurrences(of: "mi", with: "miles")), \(model.turnStreet)")
    }

    private func wordsPage(_ g: QGrid) -> some View {
        ZStack(alignment: .topLeading) {
            Face(name: "mom", size: 26 * g.k, ring: 2, shadow: false)
                .offset(x: g.inkLeft, y: 50 * g.k)
            Text("I'm with you 💜")
                .font(QType.dm(g.homeSize, .medium))
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
                .frame(width: g.w - g.inkLeft - 52 * g.k, alignment: .leading)
                .offset(x: g.inkLeft + 38 * g.k, y: 48 * g.k)
                .accessibilityLabel("Mom: I'm with you.")
            Button { model.sendReply() } label: {
                Text(model.replySent ? "Sent" : "Almost home")
                    .font(QType.rounded(g.slotLabel, .semibold))
                    .foregroundStyle(Color(0x1B2A5E))
                    .frame(width: g.slot.width, height: g.slot.height - 4)
                    .background(Capsule().fill(Color.white.opacity(0.94)))
            }
            .buttonStyle(.plain)
            .offset(x: g.slot.minX, y: g.slot.minY - g.slot.height - 6 * g.k)
            .accessibilityLabel("Reply Almost home")
        }
    }

    private func repliesPage(_ g: QGrid) -> some View {
        let rows = ["💜", "👋", "Almost home"]
        return ZStack(alignment: .topLeading) {
            HStack(spacing: 5) {
                Face(name: "mom", size: 16, ring: 1.5, shadow: false)
                Text("Mom").font(QType.rounded(g.titleSize, .semibold)).foregroundStyle(.white)
            }
            .offset(x: g.inkLeft, y: 16)
            ForEach(Array(rows.enumerated()), id: \.offset) { i, label in
                Button { model.sendReply(label) } label: {
                    Text(label)
                        .font(i < 2 ? .system(size: 18) : QType.dm(g.homeSize + 2, .medium))
                        .foregroundStyle(.white)
                        .frame(width: g.slot.width, height: 40 * g.k, alignment: .leading)
                        .padding(.leading, 6)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .offset(x: g.slot.minX, y: (44 + CGFloat(i) * 41) * g.k)
                if i < 2 {
                    Rectangle().fill(Color.white.opacity(0.12))
                        .frame(width: g.slot.width, height: 1)
                        .offset(x: g.slot.minX, y: (44 + CGFloat(i) * 41 + 40) * g.k)
                }
            }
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
