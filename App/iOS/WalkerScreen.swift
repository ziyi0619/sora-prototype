import SwiftUI

extension WalkModel: MapDriving {
    var mapPreset: MapPreset {
        switch screen {
        case .pick: return .pick
        case .homeSafe: return .card
        case .walking:
            if arrival != .none { return .arrival }
            if startPreset { return .start }
            return .walking
        }
    }
    var mapFolded: Bool { screen == .homeSafe }
    var isMomView: Bool { false }
    var showsCompanions: Bool { screen != .pick }
    var companionsLeft: Bool { arrival == .atDoor || arrival == .folded || arrival == .hearts }
    var wordsOnMap: Bool { words == .onMap }
    var homeLabel: String? { (screen == .pick || startPreset || arrival == .oneMinute) ? "Home" : nil }
    var pickRoutes: Bool { screen == .pick }
    var lastStretch: Bool { arrival != .none }
    var haloMint: Bool { commute }
    /// The bus-stop pin marks where the walk begins; once she's walking on, the signal leads.
    var showsBusStop: Bool { commute && (screen == .pick || startPreset) }
    var walkerPhoto: String { "mei" }
    var showsRoute: Bool { true }
}

/// Mei's phone: the map, the floating chrome and the sheet, in every flow.
struct WalkerScreen: View {
    @Bindable var model: WalkModel
    @Environment(\.dynamicTypeSize) private var typeSize

    private var theme: Theme { model.theme }

    var body: some View {
        ZStack(alignment: .top) {
            (theme.midnight ? Ink.midGround : Ink.ground).ignoresSafeArea()

            if model.screen == .homeSafe {
                HomeSafeGround(model: model).transition(.opacity)
            }

            MapStage(model: model, signature: model.mapSignature)
                .frame(width: model.mapFolded ? 326 : 402, height: model.mapFolded ? 164 : 874)
                .clipShape(RoundedRectangle(cornerRadius: model.mapFolded ? 10 : 55, style: .continuous))
                .position(x: model.mapFolded ? 38 + 163 : 201, y: model.mapFolded ? 366 + 82 : 437)
                .ignoresSafeArea()
                .accessibilityLabel("Map of your walk home")

            if model.screen == .homeSafe {
                HomeSafeContent(model: model).transition(.opacity)
            }

            if model.screen == .walking { walkingChrome }

            if model.screen == .pick {
                PickSheet(model: model)
                    .transition(.move(edge: .bottom))
                    .zIndex(3)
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
            if model.help == .faceIDFailed {
                FaceIDFailed().position(x: 201, y: 319).ignoresSafeArea().transition(.opacity).zIndex(6)
            }
        }
        .environment(\.soraTheme, theme)
        .animation(.easeOut(duration: 0.35), value: model.screen)
        .animation(.easeOut(duration: 0.3), value: model.confirmEnd)
        .animation(.easeOut(duration: 0.2), value: model.help)
    }

    // MARK: Walking

    private var atDoor: Bool { model.companionsLeft }

    @ViewBuilder private var walkingChrome: some View {
        let sheetTop = 874 - 16 - sheetHeight
        // Turn card and today's pill; at her door they slide away.
        VStack(alignment: .leading, spacing: 10) {
            TurnPill(distance: model.turnDistance, street: model.turnStreet, home: model.turnIsHome,
                     drawnIcon: model.startPreset, theme: theme)
            WhoPill(theme: theme, circle: model.circle, signalLost: model.signalLost, lastShared: model.lastShared)
        }
        .padding(.horizontal, 16)
        .padding(.top, 56)
        .offset(y: atDoor ? -146 : (model.chromeShown ? 0 : -146))
        .opacity(atDoor || !model.chromeShown ? 0 : 1)
        .ignoresSafeArea()
        .animation(.spring(duration: 0.45), value: atDoor)
        .animation(.easeOut(duration: 0.35), value: model.chromeShown)

        if let toast = model.toast {
            ToastView(toast: toast)
                .position(x: 201, y: 196 + 20)
                .ignoresSafeArea()
                .transition(.opacity.combined(with: .offset(y: -6)))
                .id(toast.id)
                .zIndex(2)
        }

        if !atDoor && model.chromeShown && !model.startPreset && !typeSize.isAccessibilitySize {
            LocateButton(theme: theme)
                .position(x: 338 + 24, y: sheetTop - 16 - 24)
                .ignoresSafeArea()
                .transition(.opacity)
                .animation(.spring(duration: 0.3), value: sheetHeight)
        }

        VStack {
            Spacer()
            walkingSheet
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
                .offset(y: model.chromeShown ? 0 : 300)
                .gesture(DragGesture(minimumDistance: 12).onEnded { g in
                    if g.translation.height > 40 { model.setSheet(.compact) }
                    if g.translation.height < -40 { model.setSheet(.full) }
                })
        }
        .ignoresSafeArea()
        .animation(.spring(duration: 0.35), value: model.sheet)
        .animation(.spring(duration: 0.3), value: model.words)
        .animation(.easeOut(duration: 0.4), value: model.coral)
        .animation(.easeOut(duration: 0.35), value: model.chromeShown)
    }

    /// The sheet's height in each state, as on the boards (bottom 16 pt above the screen edge).
    private var sheetHeight: CGFloat {
        if atDoor { return 98 }
        if model.helpSheetShown { return 284 }
        if model.isMissed { return model.missed == .call ? 352 : 284 }
        return showsMessage ? 357 : 188
    }

    private var showsMessage: Bool { model.words == .inSheet && model.sheet == .full }

    @ViewBuilder private var walkingSheet: some View {
        if atDoor {
            FloatingSheet(theme: theme) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Home safe!").textStyle(.title, theme.text)
                    Text("\(model.circleNames) can't see you now").textStyle(.body, theme.text)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
            }
        } else if model.helpSheetShown {
            HelpSheet(model: model)
        } else if model.isMissed {
            MissedSheet(model: model)
        } else {
            FloatingSheet(theme: theme) {
                VStack(spacing: 0) {
                    // At accessibility text sizes the middle scrolls; End walk and Hold for help stay at the bottom.
                    if typeSize.isAccessibilitySize {
                        ScrollView { sheetMiddle }.frame(maxHeight: 400)
                    } else {
                        sheetMiddle
                    }
                    if typeSize.isAccessibilitySize {
                        VStack(spacing: 12) { endWalkButton; HoldForHelpButton(model: model, theme: theme) }
                            .padding(.top, 16)
                    } else {
                        HStack(spacing: 12) {
                            endWalkButton.frame(width: 126)
                            HoldForHelpButton(model: model, theme: theme)
                        }
                        .padding(.top, 16)
                    }
                }
            }
        }
    }

    private var endWalkButton: some View {
        QuietButton(title: "End walk", theme: theme, hint: "Asks first. Ending stops sharing with your circle.") { model.askEndWalk() }
    }

    @ViewBuilder private var sheetMiddle: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top) {
                ETABlock(eta: model.eta, sub: etaSub, theme: theme)
                Spacer(minLength: 8)
                Button { model.tapRing() } label: {
                    CheckInRing(state: model.ring, palette: theme.midnight ? .night : .day)
                }
                .buttonStyle(Pressable())
                .padding(.top, 3)
                .accessibilityHint("Tap to check in now.")
            }
            if showsMessage {
                Rectangle().fill(theme.hairline).frame(height: 1).padding(.top, 16)
                MessageBlock(theme: theme, replySent: model.replySent) { model.sendReply() }
                    .padding(.top, 16)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }

    private var etaSub: String {
        if model.sheet == .compact || model.miles == nil { return model.homeAt }
        return "\(model.homeAt) · \(model.miles!)"
    }
}

/// Hold for help, quiet: the sheet she's on turns coral and says what was sent and to whom.
struct HelpSheet: View {
    var model: WalkModel

    var body: some View {
        FloatingSheet(coral: true) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .center) {
                    Text(model.help == .cancelAsk || model.help == .faceID ? "Cancel the alert?" : (model.help == .sending ? "Sending alert" : "Alert sent"))
                        .textStyle(.title, Ink.coralDeep)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer()
                    CheckInRing(state: .help)
                }
                .frame(minHeight: 64)
                Text("To \(model.circleNames) at \(model.helpAt)")
                    .textStyle(.metaTight, Ink.coralDeep)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 16)
                VStack(spacing: 12) {
                    CallButton()
                    PrimaryButton(title: "I'm OK", height: 56, hint: "Stopping the alert needs Face ID.") { model.askToCancel() }
                }
                .padding(.top, 16)
            }
        }
        .accessibilityElement(children: .contain)
    }
}

/// Missed check-in, in place: Are you okay? and the ladder, with I'm OK at the bottom.
struct MissedSheet: View {
    var model: WalkModel

    var body: some View {
        FloatingSheet(coral: true) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .center) {
                    Text("Are you okay?").textStyle(.title, Ink.coralDeep).fixedSize(horizontal: false, vertical: true)
                    Spacer()
                    CheckInRing(state: model.ring, label: "Sound")
                }
                .frame(minHeight: 64)
                Text(line).textStyle(.metaTight, Ink.coralDeep)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 16)
                    .contentTransition(.opacity)
                VStack(spacing: 12) {
                    HoldForHelpButton(model: model)
                    if model.missed == .call {
                        CallButton().transition(.opacity.combined(with: .move(edge: .bottom)))
                    }
                    PrimaryButton(title: "I'm OK", height: 56, hint: "Lets Mom and Lia know you're OK and stops the alert.") { model.imOK() }
                }
                .padding(.top, 16)
            }
        }
    }

    private var line: String {
        switch model.missed {
        case .none, .sending: return "Sending alert to \(model.circleNames)"
        case .alertSent: return "Alert sent to \(model.circleNames) at \(model.missedAt)"
        case .sound, .call: return "Playing a sound"
        }
    }
}

/// End walk asks first. Keep walking is the strong button, at the bottom.
struct ConfirmEndCard: View {
    var model: WalkModel

    var body: some View {
        VStack(spacing: 0) {
            Text("End walk?").textStyle(.title, Ink.navy)
                .padding(.top, 28)
            Text("\(model.circleNames) will stop seeing you.").textStyle(.body, Ink.body)
                .padding(.top, 12)
            Button { model.endWalk() } label: {
                Text("End walk").textStyle(.button, Ink.navy)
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
