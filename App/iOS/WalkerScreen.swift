import SwiftUI
import CoreLocation

extension WalkModel: MapDriving {
    var mapPreset: MapPreset {
        switch screen {
        case .pick:
            guard homeB1 && !pickOpen else { return .pick }
            if anaStrip == .walking { return .homeB1Low }
            return b1Back ? .homeB1Back : .homeB1
        // At her door, home comes to rest mid-screen as the glass rises (1.2).
        case .homeSafe: return .door
        case .walking:
            if arrival == .oneMinute { return .arrival }
            if arrival != .none { return .door }
            if b1Drawing { return .homeB1 }
            if startPreset { return .start }
            // Dating & Nights Out reframes once she's on Broadway (16.3).
            return Route.walk == .dating && progress >= 0.3 ? .walkingLate : .walking
        }
    }
    var mapFolded: Bool { false }
    var isMomView: Bool { false }
    var showsCompanions: Bool { screen != .pick }
    var companionsLeft: Bool { arrival != .none && arrival != .oneMinute }
    var wordsOnMap: Bool { words == .onMap }
    var homeLabel: String? {
        if homeB1 && !pickOpen && (screen == .pick || b1Drawing) {
            if b1Back { return "Home" }
            return Route.walk == .tokyo || tonight == .traveling ? "Hotel\n13 min" : "Home\n13 min"
        }
        return (screen == .pick || startPreset || arrival == .oneMinute) ? "Home" : nil
    }
    var pickRoutes: Bool { screen == .pick && (!homeB1 || pickOpen) }
    var lastStretch: Bool { arrival != .none }
    var haloMint: Bool { commute }
    var haloRose: Bool { dating }
    /// The bus-stop pin marks where the walk begins; once she's walking on, the signal leads.
    /// On the commute's own screens the stop is the chip with its bus badge, so the separate pin goes.
    var showsBusStop: Bool { commute && tools == .none && ((screen == .pick && !homeB1) || startPreset) }

    /// C1, C1b and C2 (D4 at Midnight), read off the final frames: the stop or her pin, and home.
    var commuteFraming: MapPreset.Anchors? {
        guard commute else { return nil }
        switch tools {
        case .commuteBus: return (Route.start, CGPoint(x: 214.7, y: 404.1), Route.home, CGPoint(x: 242.6, y: 167))
        case .commuteOff: return (Route.offWay, CGPoint(x: 134, y: 442), Route.home, CGPoint(x: 269, y: 167))
        case .commuteStop: return (Route.start, CGPoint(x: 188.7, y: 422), Route.home, CGPoint(x: 214.3, y: 214))
        default: return nil
        }
    }
    var walkerPhoto: String { "mei" }
    var venueShown: Bool { tools == .nightBar }
    var walkerOverride: CLLocationCoordinate2D? {
        // Back on Home she's home: her dot sits beside the house (B1 · 7).
        if screen == .pick && homeB1 && b1Back { return Route.home }
        switch tools {
        case .commuteBus: return Route.onBus
        case .commuteOff: return Route.offWay
        default: return nil
        }
    }
    var offWayLine: Bool { tools == .commuteOff }
    var busPinOffset: CGPoint? {
        switch tools {
        case .commuteBus, .commuteOff: return .zero
        case .commuteStop: return CGPoint(x: 51, y: -33)
        default: return nil
        }
    }
    /// The stop's name: left of the bus pin on the bus and off her way, above it at the stop (C2).
    var stopLabel: CGPoint? {
        switch tools {
        case .commuteBus, .commuteOff: return CGPoint(x: -56, y: 1)
        case .commuteStop: return CGPoint(x: 0, y: -36)
        default: return nil
        }
    }
    /// Her usual way stays faint on the bus, and when she leaves it (C1, C1b).
    var routeQuiet: Bool { tools == .commuteBus || tools == .commuteOff }
    /// C1 on the bus (the stop up the screen, her pin below it), C1b off her way, C2 at the stop.
    var startShift: CGPoint {
        switch tools {
        case .commuteBus: return CGPoint(x: 0, y: -290.7)
        case .commuteOff: return CGPoint(x: 22.9, y: -236.6)
        case .commuteStop: return CGPoint(x: 0, y: -150)
        default: return .zero
        }
    }
    /// Home (B1) shows no route until she starts; then it draws from her dot.
    /// At the bar there's no route yet: live location starts when she heads home (N1).
    var showsRoute: Bool { !(screen == .pick && homeB1 && !pickOpen) && tools != .nightBar }
    func face(_ who: String) -> FaceStage { who == "mom" ? momFace : liaFace }
    var noSignal: Bool { signalLost }
    /// While walking, chips stay clear of the docked card (y 56 to 173).
    var chipKeepOut: [CGRect] {
        guard chromeShown, arrival == .none || arrival == .oneMinute else { return [] }
        return [CGRect(x: 16, y: 52, width: 370, height: 125)]
    }
    /// Mom, then Lia 80 ms later, a light tap each, timed from the camera's start.
    func faceLands(_ index: Int) {
        // Both land on Mom's beat; Lia's spring starts 80 ms later (WalkerMarker).
        guard walkStarted, index == 0 else { return }
        landFaces()
    }
}

/// Mei's phone: the map, the floating chrome and the sheet, in every flow.
struct WalkerScreen: View {
    @Bindable var model: WalkModel
    @Environment(\.dynamicTypeSize) private var typeSize
    /// Her message shows 120 ms after the sheet starts growing for it.
    @State private var messageVisible = false
    /// The door's views are drawn once at launch, then let go (see the body).
    @State private var warmDoor = true
    /// The sheet's drawn height. It follows `sheetHeight` with its own spring (0.35, 0.9), so a
    /// change springs whatever transaction it arrives in.
    @State private var shownHeight: CGFloat = 188
    /// The docked card's bottom edge and, at accessibility sizes, the sheet's top edge, as laid out.
    @State private var cardBottom: CGFloat = 173
    @State private var measuredSheetTop: CGFloat = 670
    /// Home's header bottom (with Ana's strip) and sheet top, as laid out.
    @State private var b1HeaderBottom: CGFloat = 208
    @State private var b1SheetTop: CGFloat = 492

    /// From her door on, deep glass over the light map: only she can see herself now (1.2).
    private var glassUp: Bool { model.screen == .homeSafe || (model.arrival != .none && model.arrival != .oneMinute) }
    /// Home safe! has settled (1.3).
    private var settled: Bool { model.homeTextShown }

    private var theme: Theme { model.theme }

    var body: some View {
        // The kit's tints follow tonight's mode and the theme, down to every control.
        stage
            .environment(\.soraMode, model.soraMode)
            .environment(\.soraTheme, model.theme)
    }

    @ViewBuilder private var stage: some View {
        ZStack(alignment: .top) {
            (theme.midnight ? Ink.midGround : Ink.ground).ignoresSafeArea()

            // The live map, light while her circle walks with her.
            MapStage(model: model, signature: model.mapSignature, clearSpace: clearSpace)
                .frame(width: 402, height: 874)
                .position(x: 201, y: 437)
                .ignoresSafeArea()
                .allowsHitTesting(!glassUp)
                .accessibilityHidden(glassUp)
                .accessibilityLabel("Map of your walk home")

            // Home's sky band stays while the route draws and the faces land (M2, M3), under the
            // walk's own card, and fades as the map eases into the walking zoom (M4).
            if model.homeB1 && !model.pickOpen && (model.screen == .pick || model.b1Drawing) {
                HomeB1Overlay(model: model, part: .sky)
                    .transition(.opacity)
            }

            // At her door the status swaps first, the light map gives way to deep glass (0 to 600 ms)
            // as Mom and Lia lift off, and Home safe! settles last. Nothing of the walk stays.
            if glassUp {
                RisingGlass()
                    .transition(.opacity.animation(.easeOut(duration: 0.6)))
                if settled {
                    DeepGlassGround(mode: model.glassMode).transition(.opacity)
                    HomeLight(mode: model.glassMode).transition(.opacity)
                } else {
                    // Her face and the faces beside it take over from the map's marker at once.
                    DoorFace(model: model)
                        .transition(.asymmetric(insertion: .opacity.animation(.easeOut(duration: 0.25)),
                                                removal: .opacity.animation(.easeOut(duration: 0.2))))
                }
                HomeSafeGlass(model: model, settled: settled)
                    .transition(.opacity)
                    .accessibilityHidden(model.report != .none)
                if let note = model.homeToast {
                    ToastView(toast: .init(text: note))
                        .position(x: 201, y: 636)
                        .ignoresSafeArea()
                        .transition(.opacity)
                        .id(note)
                }
            }

            // Today's chrome stays built behind the pick sheet, so Start only has to move it.
            if model.screen != .homeSafe { walkingChrome }

            // Emoji, photos and the message drawn once at launch, out of sight: their first draw
            // during a walk would otherwise stall the animation that shows them.
            // The warm-up stays mounted: taking it away brought back the first-draw stall that ate the
            // sheet's spring when Mom's words move in. VoiceOver and the audit get nothing from it.
            WarmUp(theme: theme)
                .opacity(0.001)
                .allowsHitTesting(false)
                .accessibilityRepresentation { EmptyView() }
                .accessibilityHidden(true)

            // The door's glass, faces and Home safe! drawn for a few seconds at launch, out of sight:
            // their first draw at her door otherwise stalls the moment they should arrive.
            if warmDoor {
                ZStack {
                    RisingGlass()
                    DeepGlassGround(mode: model.glassMode)
                    HomeLight(mode: model.glassMode)
                    DoorFace(model: model)
                    HomeSafeGlass(model: model, settled: true)
                }
                .opacity(0.001)
                .allowsHitTesting(false)
                .accessibilityRepresentation { EmptyView() }
                .accessibilityHidden(true)
                .task {
                    try? await Task.sleep(for: .seconds(4))
                    warmDoor = false
                }
            }

            if model.screen == .pick {
                if model.homeB1 && !model.pickOpen {
                    // M2: the offer fades, and the sheet goes down as the walk sheet comes up.
                    HomeB1Overlay(model: model, part: .header, onHeaderBottom: { b1HeaderBottom = $0 })
                        .transition(.opacity)
                        .zIndex(3)
                    HomeB1Overlay(model: model, part: .sheet, onSheetTop: { b1SheetTop = $0 })
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                        .zIndex(3)
                } else {
                    PickSheet(model: model)
                        .accessibilityAddTraits(.isModal)
                        .transition(.move(edge: .bottom))
                        .zIndex(3)
                        // From Home, a swipe down puts it away.
                        .gesture(DragGesture(minimumDistance: 16).onEnded { g in
                            if model.homeB1 && g.translation.height > 60 { model.closePick() }
                        })
                }
            }
            // P1 Choose tonight, at full height.
            if model.screen == .pick && model.homeB1 && model.chooseOpen {
                Color(0x1B2A5E, 0.12).ignoresSafeArea()
                    .onTapGesture { model.closeChooseTonight() }
                    .transition(.opacity)
                    .zIndex(4)
                ChooseTonightSheet(model: model)
                    .position(x: 201, y: 58 + 400)
                    .ignoresSafeArea()
                    .transition(.move(edge: .bottom))
                    .zIndex(4)
            }

            if model.confirmEnd {
                Color(0x1B2A5E, 0.28).ignoresSafeArea().transition(.opacity)
                    .onTapGesture { model.keepWalking() }
                    .zIndex(4)
                VStack { Spacer(); ConfirmEndCard(model: model) }
                    .padding(.horizontal, 16).padding(.bottom, 16)
                    .ignoresSafeArea()
                    .transition(.move(edge: .bottom))
                    .zIndex(5)
            }

            if model.help == .faceID {
                FaceIDHUD().position(x: 201, y: 355).ignoresSafeArea().transition(.opacity).zIndex(6)
            }

            // 4.5: her SORA PIN.
            if model.pinEntry {
                PINPad(model: model)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
                    .zIndex(6)
            }

            // Call me away: Lia calls as iOS draws it (N2); answered, the call runs (P7). Decline or
            // End takes her back to the walk; so does the SORA pill, with the call still going.
            if model.fakeCallShown {
                Group {
                    if let started = model.callAnsweredAt {
                        InCallScreen(caller: "Lia", face: "lia", startedAt: started,
                                     onEnd: { model.endFakeCall() },
                                     onBack: { model.takeOver(); withAnimation(.easeOut(duration: 0.3)) { model.fakeCallShown = false } })
                    } else {
                        IncomingCallScreen(caller: "Lia", face: "lia",
                                           onDecline: { model.endFakeCall() },
                                           onAccept: { model.answerFakeCall() })
                    }
                }
                .transition(.opacity)
                .zIndex(7)
            }

            // 18.2 Who can see you, and the safety screens it opens (17.3, 17.4).
            if model.whoSheet {
                WhoCanSeeYouSheet(model: model)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .zIndex(8)
            }
            if model.safetyDetail != .none {
                safetyLayer.zIndex(9)
            }
            // New mode, from Home's + New mode.
            if model.newModeShown {
                NewModeSheet(onClose: { model.showNewMode(false) },
                             onSave: { PrototypeNote.show("Saved"); model.showNewMode(false, fromUser: false) })
                    .transition(.move(edge: .bottom))
                    .zIndex(15)
            }

            // 18.3 Quick exit: a plain screen, swapped in a single frame.
            if model.quickExit {
                QuickExitScreen(reopening: model.reopening) { model.reopenAfterQuickExit() }
                    .zIndex(20)
            }

            // Flow 14, over Home safe.
            if model.report != .none {
                ReportSheet(model: model)
                    .transition(.opacity)
                    .zIndex(8)
            }
        }
        .environment(\.soraTheme, theme)
        .animation(.easeOut(duration: 0.3), value: model.confirmEnd)
        .animation(Motion.text, value: model.help)
        .onAppear { messageVisible = showsMessage; shownHeight = sheetHeight }
        .onChange(of: sheetHeight) { _, h in
            withAnimation(Motion.sheet) { shownHeight = h }
        }
        .onChange(of: showsMessage) { _, on in
            guard on else { messageVisible = false; return }
            // The sheet springs from the moment her words move in; her message fades in 120 ms later.
            messageVisible = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                withAnimation(.easeOut(duration: 0.2)) { messageVisible = showsMessage }
            }
        }
    }

    @ViewBuilder private var safetyLayer: some View {
        switch model.safetyDetail {
        case .preview:
            DuressPreview { model.openSafety(.duress) }.transition(.opacity)
        case .duress, .reset, .resetPartly:
            ZStack(alignment: .bottom) {
                Color(0x1B2A5E, 0.30).ignoresSafeArea()
                    .onTapGesture { model.closeSafety() }
                    .accessibilityHidden(true)
                if model.safetyDetail == .duress {
                    DuressPINSheet(onSeeWhatHappens: { model.openSafety(.preview) }, onClose: { model.closeSafety() })
                } else {
                    SafetyResetSheet(partlyDone: model.safetyDetail == .resetPartly,
                                     onCancel: { model.closeSafety() },
                                     onReset: { model.safetyReset() },
                                     onDone: { model.closeSafety() })
                }
            }
            .ignoresSafeArea()
            .transition(.move(edge: .bottom).combined(with: .opacity))
        case .none:
            EmptyView()
        }
    }

    // MARK: Walking

    private var atDoor: Bool { model.companionsLeft }

    @ViewBuilder private var walkingChrome: some View {
        let sheetTop = 874 - 16 - shownHeight
        // One docked card: the turn, then who can see her. Events change its status row in place,
        // and at her door it slides away.
        TurnStatusCard(distance: model.turnDistance, street: model.turnStreet, home: model.turnIsHome,
                       circle: model.circle, leaving: model.liaLeaving ? "lia" : nil, row: model.statusRow, theme: theme,
                       sharingLine: model.dating ? "\(model.circleNames) walks with you" : nil,
                       onTapStatus: model.screen == .walking && !model.isHelp && !model.isMissed && model.dockedNote == nil
                           ? { model.openWho() } : nil,
                       stoppedFor: model.sharingStoppedFor,
                       note: model.isHelp || model.isMissed ? nil : model.dockedNote,
                       untilLine: model.untilLine, secondLine: model.statusSecondLine)
        .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).maxY } action: { cardBottom = $0 }
        .padding(.horizontal, 16)
        .padding(.top, 56)
        .offset(y: atDoor ? -12 : (model.chromeShown ? 0 : -12))
        .opacity(atDoor || !model.chromeShown ? 0 : 1)
        .ignoresSafeArea()
        .animation(.easeOut(duration: 0.3), value: atDoor)
        .animation(Motion.text, value: model.chromeShown)

        if let pill = model.modePill, !atDoor && model.chromeShown && cardBottom > 0 {
            ModePill(mode: model.soraMode, name: pill.name, timer: pill.timer, theme: theme)
                .padding(.leading, 16)
                .padding(.top, cardBottom + 8)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .ignoresSafeArea()
                .transition(.opacity)
                .animation(.easeOut(duration: 0.3), value: cardBottom)
        }

        if !atDoor && model.chromeShown && !model.startPreset && !typeSize.isAccessibilitySize {
            LocateButton(theme: theme)
                .position(x: 338 + 24, y: sheetTop - 16 - 24)
                .ignoresSafeArea()
                .transition(.opacity)
                .animation(Motion.sheet, value: sheetHeight)
        }

        VStack {
            Spacer()
            walkingSheet
                .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minY } action: { measuredSheetTop = $0 }
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
                // At her door the sheet goes with the turn card.
                .offset(y: model.chromeShown && !glassUp ? 0 : 300)
                .opacity(glassUp ? 0 : 1)
                .gesture(DragGesture(minimumDistance: 12).onEnded { g in
                    if g.translation.height > 40 { model.setSheet(.compact) }
                    if g.translation.height < -40 { model.setSheet(.full) }
                })
        }
        .ignoresSafeArea()
        .animation(Motion.sheet, value: sheetHeight)
        .animation(Motion.sheet, value: model.chromeShown)
        .animation(.easeOut(duration: 0.3), value: glassUp)
    }

    /// The walking map's clear band: from the docked card's bottom edge to the sheet's top edge. The
    /// map keeps the board's framing while her pin is clear of both, and moves her to the middle only
    /// when an edge would cover her. The sheet's edge is its target height, so a move starts once,
    /// with the sheet's spring; at accessibility sizes the sheet sizes itself, so its laid-out edge is used.
    private var clearSpace: ClosedRange<CGFloat>? {
        // Home: between the header (with Ana's strip) and the sheet.
        if model.screen == .pick && model.homeB1 {
            return b1SheetTop > b1HeaderBottom + 40 ? b1HeaderBottom...b1SheetTop : nil
        }
        guard model.chromeShown, model.screen == .walking else { return nil }
        let top = cardBottom
        let bottom = typeSize.isAccessibilitySize ? measuredSheetTop : 874 - 16 - sheetHeight
        return bottom > top + 40 ? top...bottom : nil
    }

    /// The sheet's height in each state, as on the boards (bottom 16 pt above the screen edge).
    private var sheetHeight: CGFloat {
        // "Cancel the alert?" adds the row of two equal choices (4.5).
        if model.helpSheetShown {
            if model.help == .cancelAsk || model.help == .faceID { return 352 }
            // In Tokyo the alert sheet says Safety Stations are on her map, and Police · Call 110 (T4).
            return model.traveling ? 289 : 288
        }
        if model.isMissed { return model.missed == .call ? 288 : 216 }
        // Each mode's tools sit in the middle of the sheet (5.5).
        switch model.tools {
        // The final frames' sheets (page 5.6): N1 426, N3 311, C1 and C3 329, C1b 277, C2 407, T1 401, T2 295.
        case .nightBar: return 426
        case .nightHome: return 311
        case .commuteBus, .commuteFoot: return 329
        case .commuteOff: return 277
        case .commuteStop: return 407
        case .travel: return 401
        case .travelPhrase: return 295
        case .none: break
        }
        // Dating & Nights Out adds the quiet Fake call row (16.1).
        return (showsMessage ? 357 : 188) + (model.dating ? 64 : 0)
    }

    private var showsMessage: Bool { model.words == .inSheet && model.sheet == .full }

    /// Which content the sheet holds; a change crossfades over 150 ms while the height springs.
    private var contentKey: Int {
        if model.helpSheetShown { return 1 }
        if model.isMissed { return 2 }
        return 3
    }

    @ViewBuilder private var walkingSheet: some View {
        let ax = typeSize.isAccessibilitySize
        // Dating & Nights Out tints the walking sheet rose (#FFF0F5 at 95 %).
        FloatingSheet(theme: theme, coral: model.helpSheetShown || model.isMissed, height: ax ? nil : shownHeight,
                      tint: nil) {
            ZStack(alignment: .top) {
                switch contentKey {
                case 1: HelpContent(model: model).transition(.sheetSwap)
                case 2: MissedContent(model: model).transition(.sheetSwap)
                default: walkingContent.transition(.sheetSwap)
                }
            }
            .animation(Motion.content, value: contentKey)
        }
        .animation(Motion.sheet, value: sheetHeight)
    }

    @ViewBuilder private var walkingContent: some View {
        VStack(spacing: 0) {
            // At accessibility text sizes the middle scrolls; End walk and Hold for help stay at the bottom.
            if typeSize.isAccessibilitySize {
                ScrollView { middleWithTools }.frame(maxHeight: 400)
            } else {
                middleWithTools
            }
            if !typeSize.isAccessibilitySize { Spacer(minLength: 0) }
            if model.dating && model.tools == .none {
                fakeCallButton.padding(.top, 16)
            }
            // Same frame, different tools: End night, End trip or End walk on the left, Hold for help in its slot.
            SheetActions(model: model, theme: theme) { stacked in
                QuietButton(title: model.endLabel, height: stacked ? 64 : 52, theme: theme,
                            hint: "Asks first. Ending stops sharing with your circle.") { model.askEndWalk() }
            }
            .padding(.top, 16)
        }
    }

    /// The ETA row, then the mode's tools. At the bar the tools carry their own check-in header
    /// (N1), and the help phrase, shown large, fills the sheet (T2).
    @ViewBuilder private var middleWithTools: some View {
        switch model.tools {
        // At the bar, on the commute (Home by, the trip and her usual way) and with the phrase shown
        // large, the mode's tools fill the middle on their own (N1, C1 to C3, T2).
        case .nightBar, .travelPhrase, .commuteBus, .commuteOff, .commuteStop, .commuteFoot:
            ModeTools(model: model).transition(.opacity)
        case .none:
            sheetMiddle
        default:
            VStack(spacing: 0) {
                sheetMiddle
                ModeTools(model: model).padding(.top, 16)
            }
        }
    }

    /// 16.1: a quiet, full-width way out of a conversation, above End walk and Hold for help.
    private var fakeCallButton: some View {
        Button { model.showFakeCall() } label: {
            HStack(spacing: 8) {
                Icon(name: .phone, size: 18, color: theme.text, lineWidth: 1.5)
                Text("Fake call").textStyle(.button, theme.text)
            }
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(Capsule().fill(theme.tile))
            .overlay(Capsule().strokeBorder(theme.tileStroke, lineWidth: 1))
            .contrastEdge(Capsule())
        }
        .buttonStyle(Pressable())
        .accessibilityHint("Shows a pretend incoming call from Lia. Nothing is dialed.")
    }

    @ViewBuilder private var sheetMiddle: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top) {
                ETABlock(eta: model.eta, sub: model.etaNote ?? etaSub, theme: theme)
                Spacer(minLength: 8)
                // Quiet mode on the bus has no check-in ring (C1), and nor does leaving it (C1b).
                if !model.quietMode && model.tools != .commuteOff {
                    Button { model.tapRing() } label: {
                        CheckInRing(state: model.ring, palette: theme.midnight ? .night : .day)
                    }
                    .buttonStyle(Pressable())
                    .padding(.top, 3)
                    .accessibilityHint("Tap to check in now.")
                    .transition(.opacity)
                }
            }
            if showsMessage {
                // The sheet springs first; her message fades in 120 ms after it starts growing.
                Group {
                    Rectangle().fill(theme.hairline).frame(height: 1).padding(.top, 16)
                    MessageBlock(theme: theme, sent: model.sentReply) { model.sendReply($0) }
                        .padding(.top, 16)
                        .offset(y: messageVisible ? 0 : Motion.textRise)
                }
                .opacity(messageVisible ? 1 : 0)
                .transition(.identity)
            }
        }
    }

    private var etaSub: String {
        if model.sheet == .compact || model.miles == nil { return model.homeAt }
        return "\(model.homeAt), \(model.miles!)"
    }
}

/// Hold for help, quiet: the sheet she's on turns coral and says what was sent and to whom.
struct HelpContent: View {
    var model: WalkModel
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Group {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .center) {
                    let title = model.help == .cancelAsk || model.help == .faceID ? "Cancel the alert?"
                        : (model.help == .sending ? "Sending alert" : (model.helpUnconfirmed ? "Couldn't confirm delivery" : "Alert sent"))
                    ZStack(alignment: .leading) {
                        // "Couldn't confirm delivery" is smaller, so it fits on one line beside the ring (4.3c).
                        Text(title).textStyle(title == "Couldn't confirm delivery" ? .unconfirmedTitle : .title, Ink.coralDeep)
                            .fixedSize(horizontal: false, vertical: true)
                            .id(title)
                            .transition(.textBlock)
                    }
                    .animation(Motion.text, value: title)
                    Spacer()
                    CheckInRing(state: .help)
                }
                .frame(minHeight: 64)
                // If Face ID doesn't match, the alert stays on and this line says so (4.5b).
                let line = model.help == .faceIDFailed ? "Face ID didn't match"
                    : (model.helpUnconfirmed ? "Trying again" : "To \(model.circleNames) at \(model.helpAt)")
                ZStack(alignment: .leading) {
                    Text(line)
                        .textStyle(.metaTight, Ink.coralDeep)
                        .fixedSize(horizontal: false, vertical: true)
                        .id(line)
                        .transition(.opacity)
                }
                .animation(.easeOut(duration: 0.2), value: line)
                .padding(.top, 16)
                // The same bottom row as the walk: Hold for help stays bottom-right (holding it again
                // re-sends the alert), and I'm OK is quiet on the left; stopping needs Face ID.
                // 4.5: Use Face ID or Use PIN, equal, so no one watching can tell which she picks.
                if model.help == .cancelAsk || model.help == .faceID {
                    CancelChoices(model: model)
                        .padding(.top, 16)
                        .transition(.opacity)
                }
                // In Tokyo (T4): the police row, with Call 110 as its coral button.
                if model.traveling && model.help != .cancelAsk && model.help != .faceID {
                    TravelPoliceRow().padding(.top, 16)
                }
                if !typeSize.isAccessibilitySize { Spacer(minLength: 0) }
                VStack(spacing: 16) {
                    if !model.traveling { CallButton(title: "Call emergency services") }
                    SheetActions(model: model) { stacked in
                        ImOKButton(filled: false, height: stacked ? 64 : 52,
                                   hint: "Asks how to stop the alert: Face ID or your PIN.") { model.askToCancel() }
                    }
                }
                .padding(.top, 16)
            }
        }
        .accessibilityElement(children: .contain)
    }
}

/// Missed check-in, in place: Are you okay? and the ladder. I'm OK and Hold for help share the
/// walking sheet's bottom row.
struct MissedContent: View {
    var model: WalkModel
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Group {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Are you okay?").textStyle(.title, Ink.coralDeep).fixedSize(horizontal: false, vertical: true)
                        if model.dating {
                            Text("You missed your \(model.missedAt) check-in").textStyle(.body, Ink.coralDeep.opacity(0.85))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    Spacer()
                    CheckInRing(state: model.ring, label: "Sound", vibrates: model.dating)
                }
                .frame(minHeight: 64)
                ZStack(alignment: .leading) {
                    // N4: "Your phone vibrates" in Regular over "Lia got a quiet nudge" in Medium.
                    let parts = line.split(separator: "\n", maxSplits: 1).map(String.init)
                    VStack(alignment: .leading, spacing: 0) {
                        if parts.count > 1 {
                            Text(parts[0]).textStyle(.metaRegular, Ink.coralDeep)
                            Text(parts[1]).textStyle(.metaTight, Ink.coralDeep)
                        } else {
                            Text(line).textStyle(.metaTight, Ink.coralDeep)
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .id(line)
                    .transition(.textBlock)
                }
                .padding(.top, 16)
                .animation(Motion.text, value: line)
                // Hold for help keeps its walking place, bottom-right; I'm OK takes End walk's slot as
                // the primary. At two minutes Call emergency services joins above the row.
                if !typeSize.isAccessibilitySize { Spacer(minLength: 0) }
                VStack(spacing: 16) {
                    if model.missed == .call {
                        CallButton().transition(.textBlock)
                    }
                    SheetActions(model: model) { stacked in
                        ImOKButton(filled: true, height: stacked ? 64 : 52,
                                   hint: "Lets Mom and Lia know you're OK and stops the alert.") { model.imOK() }
                    }
                }
                .padding(.top, 16)
            }
        }
    }

    private var line: String {
        switch model.missed {
        case .none, .sending:
            return model.dating ? "Sending a quiet nudge to \(model.circleNames)" : "Sending alert to \(model.circleNames)"
        case .alertSent:
            return model.dating ? "\(model.circleNames) got a quiet nudge" : "Alert sent to \(model.circleNames) at \(model.missedAt)"
        case .sound, .call:
            return model.dating ? "Your phone vibrates\n\(model.circleNames) got a quiet nudge" : "Playing a sound"
        }
    }
}

/// End walk asks first. Keep walking is the strong button, at the bottom.
struct ConfirmEndCard: View {
    var model: WalkModel

    var body: some View {
        VStack(spacing: 0) {
            Text("\(model.endLabel)?").textStyle(.title, Ink.navy)
                .padding(.top, 28)
            Text("\(model.circleNames) will stop seeing you.").textStyle(.body, Ink.body)
                .padding(.top, 12)
            Button { model.endWalk() } label: {
                Text(model.endLabel).textStyle(.button, Ink.navy)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(Pressable())
            .padding(.top, 8 + 12)
            .accessibilityHint("Stops sharing your location with Mom and Lia.")
            PrimaryButton(title: "Keep walking") { model.keepWalking() }
                .padding(.horizontal, 20)
                .padding(.top, 2)
                .padding(.bottom, 20)
        }
        .frame(maxWidth: .infinity)
        .background(SheetShape().fill(Ink.sheetSolid))
        .floatShadow()
        .accessibilityElement(children: .contain)
    }
}

/// Everything a walk first draws mid-animation, drawn once at launch.
struct WarmUp: View {
    var theme: Theme

    var body: some View {
        VStack(spacing: 4) {
            WordsBubble()
            MessageBlock(theme: theme, sent: nil) { _ in }
            MessageBlock(theme: theme, sent: "Almost home") { _ in }
            TurnStatusCard(distance: "0.3 mi", street: "Right on W 84th St", circle: ["mom", "lia"], row: .opened("mom"), theme: theme)
            TurnStatusCard(distance: "0.3 mi", street: "Right on W 84th St", circle: ["mom"], row: .noSignal(lastShared: "11:46"), theme: theme)
            CheckInRing(state: .checked)
            CheckInRing(state: .help)
            Text("Home safe!").textStyle(.display, Ink.navy)
            Text("Home safe!").textStyle(.title, Ink.navy)
        }
        .frame(width: 370)
        .position(x: 201, y: 437)
        .ignoresSafeArea()
    }
}

extension TextStyle {
    /// "Couldn't confirm delivery": one line beside the ring (4.3c).
    static let unconfirmedTitle = TextStyle(manrope: true, size: 20, lineHeight: 26, tracking: -0.3, relativeTo: .title3)
}
