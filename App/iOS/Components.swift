import SwiftUI

// MARK: - Buttons

/// The one primary action: periwinkle gradient, a top highlight and the lift shadow.
struct PrimaryButton: View {
    var title: String
    /// A glyph before the title, e.g. the check when Send love has gone.
    var icon: IconName? = nil
    var height: CGFloat = 54
    var fill: Color? = nil
    var hint = ""
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let icon { Icon(name: icon, size: 18, color: .white, lineWidth: 2) }
                Text(title)
                    .textStyle(.button, .white)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
                .padding(.horizontal, 16).padding(.vertical, 6)
                .frame(maxWidth: .infinity, minHeight: height)
                .background {
                    let shape = Capsule()
                    ZStack {
                        if let fill { shape.fill(fill) }
                        else { shape.fill(LinearGradient(colors: [Ink.primaryTop, Ink.primaryBottom], startPoint: .leading, endPoint: .trailing)) }
                        // Inner highlight: 0 1 0 white 25 %.
                        shape.strokeBorder(LinearGradient(colors: [Color.white.opacity(0.25), .clear], startPoint: .top, endPoint: .init(x: 0.5, y: 0.08)), lineWidth: 1)
                    }
                }
                .figmaShadow((fill ?? Ink.periwinkle).opacity(0.28), y: 8, blur: 20)
        }
        .buttonStyle(Pressable())
        .accessibilityHint(hint)
    }
}

/// White capsule with a hairline edge: End walk, Call Mei, the quiet buttons.
struct QuietButton: View {
    var title: String
    var height: CGFloat = 56
    var theme: Theme = .day
    var hint = ""
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .textStyle(.button, theme.text)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 12).padding(.vertical, 6)
                .frame(maxWidth: .infinity, minHeight: height)
                .background(Capsule().fill(theme.tile))
                .overlay(Capsule().strokeBorder(theme.tileStroke, lineWidth: 1))
                .contrastEdge(Capsule())
        }
        .buttonStyle(Pressable())
        .accessibilityHint(hint)
    }
}

/// Call emergency services and Call 911: a coral outline she chooses. SORA never calls by itself.
struct CallButton: View {
    var title = "Call emergency services"
    var height: CGFloat = 56
    @State private var calling = false
    @Environment(\.dynamicTypeSize) private var typeSize
    /// The label's laid-out height, so the capsule can keep it clear of its rounded ends.
    @State private var labelHeight: CGFloat = 0

    var body: some View {
        // At accessibility sizes the label can take two lines: the capsule grows to fit them (64 pt
        // or more), and the label stays clear of the rounded ends by at least half the height.
        let ax = typeSize.isAccessibilitySize
        let vertical: CGFloat = ax ? 14 : 6
        let tall = max(ax ? 64 : height, labelHeight + vertical * 2)
        Button {
            calling = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { calling = false }
        } label: {
            HStack(spacing: 8) {
                Icon(name: .phone, size: 18, color: Ink.coralInk, lineWidth: 1.5)
                Text(calling ? "Calling…" : title).textStyle(.button, Ink.coralInk)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { labelHeight = $0 }
            .padding(.horizontal, ax ? tall / 2 : 16).padding(.vertical, vertical)
            .frame(maxWidth: .infinity, minHeight: ax ? 64 : height)
            .background(Capsule().fill(Ink.coralWash))
            .overlay(Capsule().strokeBorder(Ink.coral.opacity(0.25), lineWidth: 1))
        }
        .buttonStyle(Pressable())
        .accessibilityHint("Calls emergency services. SORA never calls for you.")
    }
}

struct Pressable: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

/// Hold for help: a two-second press and hold. The quiet coral capsule fills while she holds,
/// letting go cancels, and at two seconds it says Sending alert.
struct HoldForHelpButton: View {
    var model: WalkModel
    var theme: Theme = .day
    /// The capsule's height: 52, or 64 when the row stacks at accessibility sizes.
    var height: CGFloat = 52
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        let night = theme.midnight
        // Board 12.2: with Increase Contrast the capsule is #F6C2CB with a 1 pt #861C28 edge and label.
        let high = contrast == .increased && !night
        let state = model.hold
        let ink = night ? Ink.midHoldInk : Ink.coralInk
        // The label wraps at large text sizes and the capsule grows with it.
        HStack(spacing: 6) {
            Icon(name: .hand, size: 20, color: ink, lineWidth: 1.6)
            Text(label).textStyle(.button, ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 12).padding(.vertical, 6)
        .frame(maxWidth: .infinity, minHeight: height)
        .background {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(night ? Ink.midHoldFill : Ink.coralWash)
                    Rectangle().fill(Ink.coral.opacity(0.22))
                        .frame(width: state == .full ? 0 : max(1.2, geo.size.width * model.holdFraction))
                }
                .clipShape(Capsule())
            }
        }
        .overlay(Capsule().strokeBorder(high ? Ink.holdEdgeHigh : (state == .full ? Ink.coral.opacity(0.3) : .clear), lineWidth: 1))
        .padding(2)
        .overlay {
            if state == .rest {
                Capsule().strokeBorder(night ? Ink.midHoldRing : (high ? Ink.holdEdgeHigh.opacity(0.18) : Ink.coral.opacity(0.18)), lineWidth: 2).padding(-2)
            }
        }
        .contentShape(Capsule())
        .onLongPressGesture(minimumDuration: WalkModel.holdDuration, maximumDistance: 12) {
        } onPressingChanged: { pressing in
            if pressing { model.beginHold() } else { model.endHold() }
        }
        .accessibilityElement()
        .accessibilityLabel("Hold for help")
        .accessibilityHint("Touch and hold to send help quietly to Mom and Lia.")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction(named: "Send help") { model.beginHold() }
    }

    private var label: String {
        switch model.hold {
        case .rest: return "Hold for help"
        case .holding: return "Keep holding"
        case .full: return "Sending alert"
        }
    }
}

/// The bottom row of every sheet. Hold for help never moves: it keeps the walking sheet's
/// bottom-right place (186 x 52), and the other button (End walk, or I'm OK) takes the left slot,
/// 126 wide. At accessibility sizes the row stacks: the other button goes full width above, and Hold
/// for help runs full width along the bottom, both 64 tall.
struct SheetActions<Other: View>: View {
    var model: WalkModel
    var theme: Theme
    private let other: (_ stacked: Bool) -> Other
    @Environment(\.dynamicTypeSize) private var typeSize

    init(model: WalkModel, theme: Theme = .day, @ViewBuilder other: @escaping (_ stacked: Bool) -> Other) {
        self.model = model
        self.theme = theme
        self.other = other
    }

    var body: some View {
        if typeSize.isAccessibilitySize {
            VStack(spacing: 12) {
                other(true)
                HoldForHelpButton(model: model, theme: theme, height: 64)
            }
        } else {
            HStack(spacing: 12) {
                other(false).frame(width: 126)
                HoldForHelpButton(model: model, theme: theme)
            }
        }
    }
}

// MARK: - Floating chrome over the map

/// The turn card: the arrow, the distance and the street.
struct TurnPill: View {
    var distance: String
    var street: String
    var home = false
    var drawnIcon = false
    var theme: Theme = .day

    var body: some View {
        HStack(spacing: 12) {
            Circle().fill(theme.midnight ? Ink.midAccent : Ink.navy).frame(width: 48, height: 48)
                .overlay {
                    if drawnIcon {
                        Icon(name: .turn, size: 24, color: .white, lineWidth: 1.8)
                            .scaleEffect(x: street.hasPrefix("Left") ? -1 : 1, y: 1)
                    } else {
                        Image(systemName: home ? "house.fill" : (street.hasPrefix("Left") ? "arrow.turn.up.left" : "arrow.turn.up.right"))
                            .font(.system(size: 21, weight: .bold))
                            .foregroundStyle(theme.midnight ? Ink.navy : .white)
                    }
                }
            VStack(alignment: .leading, spacing: 0) {
                Text(distance).textStyle(.section, theme.text).monospacedDigit()
                Text(street).textStyle(.body, theme.body)
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12).padding(.vertical, 11)
        .frame(minHeight: 70)
        .glass(Capsule(), fill: theme.glassFill, edgeTop: theme.midnight ? Color.white.opacity(0.1) : Color.white.opacity(0.7),
               edgeBottom: theme.midnight ? Color.white.opacity(0.1) : Color(0x1B2A5E, 0.06))
        .accessibilityElement(children: .combine)
    }
}

/// Today's pill: who can see her, and until when.
struct WhoPill: View {
    var theme: Theme = .day
    var circle: [String] = ["mom", "lia"]
    var signalLost = false
    var lastShared = "11:46"

    private var names: String {
        circle.map { $0 == "mom" ? "Mom" : ($0 == "lia" ? "Lia" : $0.capitalized) }.joined(separator: " & ")
    }

    var body: some View {
        HStack(spacing: 10) {
            ZStack(alignment: .leading) {
                Face(name: "mom", size: 26, ring: 2, shadow: false)
                if circle.contains("lia") {
                    Face(name: "lia", size: 26, ring: 2, shadow: false)
                        .padding(2)
                        .background(Circle().fill(Color(0xF4F5FB)))
                        .offset(x: 16)
                        .transition(.opacity)
                }
            }
            .frame(width: circle.contains("lia") ? 54 : 30, height: 34, alignment: .leading)
            VStack(alignment: .leading, spacing: 0) {
                Text(signalLost ? "No signal" : "\(names) can see you").textStyle(.pillTitle, theme.text)
                    .contentTransition(.opacity)
                Text(signalLost ? "Last shared at \(lastShared)" : "Until you're home").textStyle(.meta, theme.meta)
                    .contentTransition(.opacity)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.leading, 9)
        .padding(.trailing, 25)
        .padding(.vertical, 5)
        .frame(minHeight: 48)
        .glass(RoundedRectangle(cornerRadius: 24, style: .continuous), fill: theme.glassFill,
               edgeTop: theme.midnight ? Color.white.opacity(0.1) : Color.white.opacity(0.7),
               edgeBottom: theme.midnight ? Color.white.opacity(0.1) : Color(0x1B2A5E, 0.06))
        .accessibilityElement(children: .combine)
    }
}

struct LocateButton: View {
    var theme: Theme = .day
    var body: some View {
        Button {} label: {
            Icon(name: .locate, size: 24, color: theme.text, filled: true, lineWidth: 1.8)
                .frame(width: 48, height: 48)
                .glass(Circle(), fill: theme.glassFill)
        }
        .buttonStyle(Pressable())
        .accessibilityLabel("Show where you are")
    }
}

struct ToastView: View {
    var toast: WalkModel.Toast

    var body: some View {
        HStack(spacing: 8) {
            if let face = toast.face { Face(name: face, size: 20, ring: 1.5, shadow: false) }
            Text(toast.text).textStyle(.bodyMedium, Ink.navy)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.leading, toast.face == nil ? 17 : 11)
        .padding(.trailing, 17)
        .padding(.vertical, 9)
        .frame(minHeight: toast.face == nil ? 40 : 41)
        .glass(RoundedRectangle(cornerRadius: 18, style: .continuous), fill: Color.white.opacity(toast.face == nil ? 0.9 : 0.86))
        .accessibilityElement(children: .combine)
    }
}

/// The system-style Face ID prompt and its result, drawn as on the boards.
struct FaceIDHUD: View {
    var body: some View {
        VStack(spacing: 12) {
            Icon(name: .lock, size: 44, color: .white, lineWidth: 2)
            Text("Face ID").font(.system(size: 15)).foregroundStyle(.white.opacity(0.9))
        }
        .frame(width: 150, height: 150)
        .background(RoundedRectangle(cornerRadius: 32, style: .continuous).fill(Color(0x1C1C1E, 0.92)))
    }
}

// MARK: - Sheet pieces

/// The floating sheet: 16 pt from the edges, 21 pt inside, a grabber, top 32 and bottom 39 corners.
struct FloatingSheet<Content: View>: View {
    var theme: Theme = .day
    var coral = false
    var grabber = true
    var topPadding: CGFloat = 25
    /// A fixed height lets the sheet spring between states while its content crossfades.
    var height: CGFloat? = nil
    /// A mode's own sheet colour (Dating & Nights Out's rose); coral still wins.
    var tint: Color? = nil
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 0) {
            if grabber {
                Capsule().fill(theme.grabber).frame(width: 36, height: 5).padding(.top, 8)
                    .accessibilityHidden(true)
            }
            content
                .padding(.horizontal, 21)
                .padding(.top, grabber ? topPadding - 13 : topPadding)
                .padding(.bottom, 21)
        }
        .frame(maxWidth: .infinity)
        .frame(height: height, alignment: .top)
        .glass(SheetShape(), fill: coral ? Ink.coralSheet : (tint ?? theme.sheetFill),
               edgeTop: coral ? Color.white.opacity(0.8) : (theme.midnight ? Color.white.opacity(0.16) : Color.white.opacity(0.7)),
               edgeBottom: coral ? Ink.coral.opacity(0.12) : (theme.midnight ? Color.white.opacity(0.04) : Color(0x1B2A5E, 0.06)))
    }
}

/// The ETA: minutes in the number style and the arrival line under it.
struct ETABlock: View {
    var eta: String
    var sub: String
    var theme: Theme = .day

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(eta).textStyle(.number, theme.text).monospacedDigit().contentTransition(.numericText())
            // After she acts, this line says what was sent for 3 s (a 200 ms crossfade); the minutes stay.
            Text(sub).textStyle(.body, theme.body).monospacedDigit()
                .fixedSize(horizontal: false, vertical: true)
                .contentTransition(.opacity)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Mom's words in the sheet, with today's three replies under them.
struct MessageBlock: View {
    var theme: Theme = .day
    /// The reply she tapped, shown as a check with "Sent" for 1.5 s.
    var sent: String?
    var onReply: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .bottom, spacing: 10) {
                Face(name: "mom", size: 32, ring: 2, ringColor: theme.midnight ? Color(0x2A3450) : .white, shadow: false)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Mom · just now").textStyle(.meta, theme.midnight ? theme.meta : Color(0x5A6180))
                    Text("I'm with you 💜").textStyle(.body, theme.text)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Corners(tl: 16, tr: 16, br: 16, bl: 6).fill(theme.bubble))
                .contrastEdge(Corners(tl: 16, tr: 16, br: 16, bl: 6))
                .accessibilityElement(children: .combine)
            }
            HStack(spacing: 8) {
                ReplyChip(label: "💜", width: 50, sent: sent == "💜", theme: theme) { onReply("💜") }
                    .accessibilityLabel(sent == "💜" ? "Sent to Mom" : "Send a heart")
                ReplyChip(label: "👋", width: 50, sent: sent == "👋", theme: theme) { onReply("👋") }
                    .accessibilityLabel(sent == "👋" ? "Sent to Mom" : "Send a wave")
                ReplyChip(label: "Almost home", width: nil, sent: sent == "Almost home", theme: theme) { onReply("Almost home") }
            }
            .padding(.leading, 42)
            .animation(.easeOut(duration: 0.2), value: sent)
        }
    }
}

struct ReplyChip: View {
    var label: String
    var width: CGFloat?
    var sent = false
    var theme: Theme = .day
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            // Once the reply has gone, the chip itself turns into a check with "Sent" (3.4).
            ZStack {
                if sent {
                    HStack(spacing: 6) {
                        Icon(name: .check, size: 16, color: .white, lineWidth: 2)
                        Text("Sent").textStyle(.bodyMedium, .white)
                    }
                    .transition(.opacity)
                } else {
                    Text(label).textStyle(.bodyMedium, theme.text).transition(.opacity)
                }
            }
                .lineLimit(1)
                .fixedSize()
                .padding(.horizontal, width == nil || sent ? 17 : 0)
                .frame(width: sent ? nil : width, height: 36)
                .background(Capsule().fill(sent ? Ink.action : theme.tile))
                .overlay(Capsule().strokeBorder(sent ? .clear : theme.tileStroke, lineWidth: 1))
                .contrastEdge(Capsule())
        }
        .buttonStyle(Pressable())
        .accessibilityLabel(sent ? "Sent to Mom" : label)
        .accessibilityHint(label == "Almost home" && !sent ? "Sends Mom \"Almost home\"." : "")
    }
}
