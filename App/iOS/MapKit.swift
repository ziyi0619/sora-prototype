import SwiftUI

// The 5.0 map and status kit ("5.0 · Map kit" in Figma): one treatment per state, on every map.

extension TextStyle {
    static let pillTitle2 = TextStyle(manrope: false, weight: .semibold, size: 15, lineHeight: 20, tracking: 0, relativeTo: .subheadline)
    static let pillSub = TextStyle(manrope: false, weight: .regular, size: 13, lineHeight: 18, tracking: 0, relativeTo: .footnote)
    static let noteTitle = TextStyle(manrope: false, weight: .semibold, size: 15, lineHeight: 20, tracking: 0, relativeTo: .subheadline)
    static let chipLabel = TextStyle(manrope: false, weight: .semibold, size: 13, lineHeight: 16, tracking: 0, relativeTo: .footnote)
    static let statusLine = TextStyle(manrope: false, weight: .medium, size: 13, lineHeight: 18, tracking: 0, relativeTo: .footnote)
    static let personName = TextStyle(manrope: true, semibold: true, size: 17, lineHeight: 22, tracking: -0.2, relativeTo: .headline)
    /// The docked card's status row: DM Sans SemiBold 13/18, then Regular 13/18.
    static let rowPrimary = TextStyle(manrope: false, weight: .semibold, size: 13, lineHeight: 18, tracking: 0, relativeTo: .footnote)
}

/// While she walks, the turn and who can see her dock as one glass card, 16 pt from the screen
/// edges ("5.0 / Turn card + status", 370 x 117, radius 28). Events change the status row in
/// place: a 200 ms crossfade, 3 s, then back. There are no toasts on a map.
struct TurnStatusCard: View {
    var distance: String
    var street: String
    var home = false
    var circle: [String]
    /// A face lifting off the row as that person's view ends (11.4b): 500 ms.
    var leaving: String? = nil
    var row: WalkModel.StatusRow
    var theme: Theme = .day
    /// Dating & Nights Out says who walks with her instead: "Lia walks with you" (16.1).
    var sharingLine: String? = nil
    /// Tapping who can see her opens Who can see you (18.2); a chevron ends the line.
    var onTapStatus: (() -> Void)? = nil
    /// After Stop sharing with everyone: who could see her ("Mom & Lia").
    var stoppedFor: String? = nil
    /// While there's no turn to give, one note in its place: "Lia is on standby" (N1), "Quiet mode" (C1).
    var note: WalkModel.DockedNote? = nil
    /// "Until you arrive" on a walk to a hotel (T1).
    var untilLine: String? = nil
    /// A second line under who can see her: "It's 7:12 AM for her" (T1).
    var secondLine: String? = nil

    private var night: Bool { theme.midnight }

    var body: some View {
        Group {
            if let note {
                noteRow(note)
                    .frame(width: note.width, alignment: .leading)
                    .glass(RoundedRectangle(cornerRadius: 28, style: .continuous), fill: theme.glassFill,
                           edgeTop: night ? Color.white.opacity(0.1) : Color.white.opacity(0.7),
                           edgeBottom: night ? Color.white.opacity(0.1) : Color(0x1B2A5E, 0.06))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .transition(.opacity)
            } else {
                VStack(spacing: 0) {
                    turnRow
                    Rectangle().fill(night ? Color.white.opacity(0.10) : Color(0x1B2A5E, 0.08))
                        .frame(height: 1)
                        .padding(.horizontal, 16)
                        .accessibilityHidden(true)
                    statusRow
                    if let secondLine {
                        Text(secondLine).textStyle(.pillSub, night ? Ink.midMeta : Color(0x5A6180))
                            .padding(.leading, 64).padding(.trailing, 16).padding(.bottom, 12).padding(.top, -6)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(1)
                .glass(RoundedRectangle(cornerRadius: 28, style: .continuous), fill: theme.glassFill,
                       edgeTop: night ? Color.white.opacity(0.1) : Color.white.opacity(0.7),
                       edgeBottom: night ? Color.white.opacity(0.1) : Color(0x1B2A5E, 0.06))
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: note)
    }

    /// One row: their face, a title and, when there is one, a line (68 pt, or 72 with the line).
    private func noteRow(_ note: WalkModel.DockedNote) -> some View {
        HStack(spacing: 12) {
            Face(name: note.face, size: 32, ring: 2, shadow: false)
            VStack(alignment: .leading, spacing: 2) {
                Text(note.title).textStyle(.noteTitle, night ? Ink.midText : Ink.navy)
                if !note.line.isEmpty {
                    Text(note.line).textStyle(.pillSub, night ? Ink.midMeta : Color(0x5A6180))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16).padding(.vertical, note.line.isEmpty ? 16 : 14)
        .frame(minHeight: note.line.isEmpty ? 68 : 72)
        .accessibilityElement(children: .combine)
    }

    // The turn: a 48 pt disc with the turn (or her home, on the last stretch), the distance and the street.
    private var turnRow: some View {
        HStack(spacing: 12) {
            Circle().fill(night ? Ink.midAccent : Ink.navy).frame(width: 48, height: 48)
                .overlay {
                    if home {
                        Icon(name: .house, size: 22, color: night ? Ink.navy : .white, cut: night ? Ink.midAccent : Ink.navy,
                             filled: true, lineWidth: 1.6)
                    } else {
                        // A left turn is the right-turn glyph mirrored: the arrow always matches its words.
                        Icon(name: .turn, size: 24, color: night ? Ink.navy : .white, lineWidth: 1.75)
                            .scaleEffect(x: street.hasPrefix("Left") ? -1 : 1, y: 1)
                    }
                }
            VStack(alignment: .leading, spacing: 0) {
                Text(distance).textStyle(.section, night ? Ink.midText : Ink.navy).monospacedDigit()
                Text(street).textStyle(.body, night ? Ink.midMeta : Ink.body)
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        // The turn row is 72 tall: with the hairline and the 44 pt status row the card is 119.
        .padding(.leading, 12).padding(.trailing, 20).padding(.vertical, 12)
        .frame(minHeight: 72)
        .accessibilityElement(children: .combine)
    }

    // Who can see her: 24 pt faces (or the no-signal clock) and one line, 44 pt.
    /// " until you're home", or ". Sharing stopped" for any other note.
    static func joined(_ secondary: String) -> String {
        if secondary.hasPrefix("Until ") { return " u" + secondary.dropFirst() }
        return secondary.isEmpty ? "" : ". " + secondary
    }

    private var statusRow: some View {
        HStack(spacing: 8) {
            ZStack(alignment: .leading) {
                if case .noSignal = row {
                    Circle().fill(night ? Color(0x24304F) : Ink.tile).frame(width: 24, height: 24)
                        .overlay(Icon(name: .clock, size: 14, color: night ? Ink.midRingLabel : Ink.meta, lineWidth: 1.3))
                        .transition(.opacity)
                } else {
                    faces.transition(.opacity)
                }
            }
            ZStack(alignment: .leading) {
                line.id(primary + secondary).transition(.opacity)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 44)
        .contentShape(Rectangle())
        .onTapGesture { onTapStatus?() }
        .animation(.easeOut(duration: 0.2), value: row)
        .animation(.easeOut(duration: 0.2), value: circle)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(primary). \(secondary)")
        .accessibilityAddTraits(onTapStatus != nil ? .isButton : [])
        .accessibilityHint(onTapStatus != nil ? "Opens Who can see you." : "")
    }

    private var faces: some View {
        let shown = Array(circle.prefix(2))
        return ZStack(alignment: .leading) {
            ForEach(Array(shown.enumerated()), id: \.element) { i, who in
                let opener = isOpener(who)
                let lifting = leaving == who
                Face(name: who, size: 20, ring: 2,
                     ringColor: opener ? (night ? Ink.midAccent : Ink.periwinkle) : (night ? Color(0x1A2238) : .white),
                     shadow: false)
                    .offset(x: CGFloat(i) * 16, y: lifting ? -8 : 0)
                    .opacity(lifting ? 0 : 1)
                    .zIndex(opener ? 3 : Double(shown.count - i))
                    .animation(.easeOut(duration: 0.5), value: lifting)
            }
        }
        .frame(width: shown.count > 1 ? 40 : 24, height: 24, alignment: .leading)
    }

    private var line: some View {
        // "Mom & Lia can see you until you're home": the until-line runs on in lower case; any
        // other note follows as its own sentence.
        Text("\(Text(primary).font(TextStyle.rowPrimary.font).foregroundStyle(night ? Ink.midText : Ink.navy))\(Text(Self.joined(secondary)))")
            .textStyle(.pillSub, night ? Ink.midMeta : Ink.body)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func name(_ who: String) -> String { who == "mom" ? "Mom" : (who == "lia" ? "Lia" : who.capitalized) }

    /// The person who just opened her walk: their face gets a periwinkle ring for those 3 s.
    private func isOpener(_ who: String) -> Bool {
        if case .opened(let w) = row { return w == who }
        return false
    }

    private var primary: String {
        switch row {
        case .sharing, .removed:
            // After Stop sharing with everyone, only she can see herself; the walk carries on.
            if circle.isEmpty { return stoppedFor.map { "\($0) can't see you now" } ?? "Only you can see you" }
            return sharingLine ?? "\(circle.map { name($0) }.joined(separator: " & ")) can see you"
        case .opened(let who): return "\(name(who)) opened your walk"
        case .noSignal: return "No signal"
        case .backOnline: return "Back online"
        }
    }

    private var secondary: String {
        switch row {
        case .sharing, .opened: return circle.isEmpty ? "Sharing stopped" : (untilLine ?? "Until you're home")
        case .noSignal(let t): return "Last shared at \(t)"
        case .backOnline: return "Sharing resumed"
        // 11.4b: someone she removed mid-walk loses access at once; the line says so for 3 s.
        case .removed(let who): return "\(name(who)) no longer has access"
        }
    }
}

/// The status pill, 56 pt: who can see her, or that only she can.
struct StatusPill: View {
    enum Kind: Equatable {
        case sharing([String])          // her circle's faces, one or two
        case viewer(photo: String, name: String)
        case noSignal(lastShared: String)
        case idle
    }
    var kind: Kind
    var theme: Theme = .day
    /// On a viewer's map an event changes the subtitle in place ("Mei checked in"), for 3 s.
    var note: String? = nil
    /// When her location stops updating, the viewer's pill says when it was last shared (M4.1c).
    var titleOverride: String? = nil

    var body: some View {
        let night = theme.midnight
        HStack(spacing: 10) {
            lead
            VStack(alignment: .leading, spacing: 0) {
                Text(titleOverride ?? title).textStyle(.pillTitle2, night ? Ink.midText : Ink.navy)
                // On Mom's map the pill is one line: "Mei is walking home" (M1.1 to M6.2).
                if !isViewer {
                    Text(note ?? subtitle).textStyle(.pillSub, night ? Ink.midMeta : Ink.metaLine)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .contentTransition(.opacity)
            .animation(.easeOut(duration: 0.2), value: note)
        }
        .padding(.leading, isViewer ? 13 : 12)
        .padding(.trailing, isViewer ? 21 : 20)
        .padding(.vertical, 9)
        .frame(minHeight: 56)
        .glass(Capsule(), fill: night ? Color(0x1A2238, 0.72) : Color.white.opacity(0.78))
        .accessibilityElement(children: .combine)
    }

    private var isViewer: Bool { if case .viewer = kind { return true } else { return false } }

    @ViewBuilder private var lead: some View {
        switch kind {
        case .sharing(let faces):
            ZStack(alignment: .leading) {
                ForEach(Array(faces.prefix(2).enumerated()), id: \.offset) { i, f in
                    Face(name: f, size: 28, ring: 2, shadow: false).offset(x: CGFloat(i) * 18)
                }
            }
            .frame(width: faces.count > 1 ? 50 : 32, height: 32, alignment: .leading)
        case .viewer(let photo, _):
            Face(name: photo, size: 28, ring: 2, shadow: false)
        case .noSignal:
            Circle().fill(theme.midnight ? Color(0x24304F) : Ink.tile).frame(width: 32, height: 32)
                .overlay(Icon(name: .clock, size: 16, color: Ink.meta, lineWidth: 1.45))
        case .idle:
            Circle().fill(theme.midnight ? Color(0x24304F) : Ink.tile).frame(width: 32, height: 32)
                .overlay(Icon(name: .lock, size: 16, color: Ink.meta, lineWidth: 1.45))
        }
    }

    private var title: String {
        switch kind {
        case .sharing(let faces):
            let names = faces.map { $0 == "mom" ? "Mom" : ($0 == "lia" ? "Lia" : $0.capitalized) }
            return "\(names.joined(separator: " & ")) can see you"
        case .viewer(_, let name): return "\(name) is walking home"
        case .noSignal: return "No signal"
        case .idle: return "Only you can see you"
        }
    }

    private var subtitle: String {
        switch kind {
        case .sharing: return "Until you're home"
        case .viewer: return "You can see her until she's home"
        case .noSignal(let t): return "Last shared at \(t)"
        case .idle: return "Sharing starts when you walk"
        }
    }
}

/// The status line: a coloured glyph and #4A5275 words.
struct StatusLine: View {
    enum Kind { case walking, homeSafe, standingBy, takingBreak }

    var kind: Kind
    var text: String
    var size: CGFloat = 14

    var body: some View {
        HStack(spacing: 6) {
            switch kind {
            case .walking: Icon(name: .locate, size: size, color: Ink.periwinkle, filled: true, lineWidth: 1.3)
            case .homeSafe: Icon(name: .check, size: size, color: Color(0x1F8A6A), lineWidth: 1.3)
            case .standingBy: Icon(name: .moon, size: size, color: Ink.meta, filled: true, lineWidth: 1.3)
            case .takingBreak: Icon(name: .clock, size: size, color: Ink.meta, lineWidth: 1.3)
            }
            Text(text).textStyle(.statusLine, Ink.metaLine)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Her pin: her face, 48 pt walking or 40 pt idle, with a 3 pt white ring. With no signal the
/// face loses its colour and carries a clock badge.
struct WalkerPin: View {
    var photo: String
    var idle = false
    var noSignal = false

    var body: some View {
        let d: CGFloat = idle ? 40 : 48
        // With no signal her photo is muted: 60 % of its colour, at 85 % inside the white ring.
        Image(photo).resizable().scaledToFill()
            .frame(width: d - 6, height: d - 6)
            .clipShape(Circle())
            .saturation(noSignal ? 0.6 : 1)
            .opacity(noSignal ? 0.85 : 1)
            .padding(3)
            .background(Circle().fill(.white))
            .floatShadow()
            .overlay(alignment: .bottomTrailing) {
                if noSignal {
                    Circle().fill(Ink.meta).frame(width: 16, height: 16)
                        .overlay(Icon(name: .clock, size: 10, color: .white, lineWidth: 1.3))
                        .overlay(Circle().strokeBorder(.white, lineWidth: 1.5).padding(-1.5))
                        .offset(x: 2, y: 2)
                        .transition(.opacity)
                }
            }
            .accessibilityHidden(true)
    }
}

/// The home marker: a 36 pt ink disc with the house, and a label chip when one is needed.
struct HomeMarkerKit: View {
    var label: String?
    var theme: Theme = .day

    var body: some View {
        let night = theme.midnight
        HStack(spacing: 6) {
            Circle().fill(.white).frame(width: 36, height: 36)
                .overlay(Circle().fill(night ? Ink.midAccent : Ink.navy).frame(width: 32, height: 32))
                .overlay(Icon(name: Route.walk == .tokyo ? .suitcase : .house, size: 18, color: night ? Ink.midGround : .white,
                              cut: night ? Ink.midAccent : Ink.navy, filled: true, lineWidth: 1.45))
                .markerShadow()
            if let label {
                Text(label).textStyle(.chipLabel, night ? Ink.midText : Ink.navy).fixedSize()
                    .padding(.horizontal, 12)
                    .frame(height: 28)
                    .background(Capsule().fill(night ? Color(0x1A2238, 0.88) : Color.white.opacity(0.8)))
        .contrastEdge(Capsule())
                    .floatShadow()
            }
        }
    }
}

/// An open place on her own map: 28 pt, an icon disc and the name.
struct PlaceChipKit: View {
    var name: String
    var theme: Theme = .day
    /// A shop (Pharmacy, Bodega): the store glyph on a pale blue disc. Food keeps the fork.
    var store = false

    var body: some View {
        let night = theme.midnight
        HStack(spacing: 6) {
            Circle().fill(store ? (night ? Color(0x1F2A4D) : Color(0xE4ECFB)) : (night ? Color(0x24304F) : Color(0xFCEBDD)))
                .frame(width: 20, height: 20)
                .overlay(Icon(name: store ? .store : .fork, size: 12,
                              color: store ? (night ? Color(0xAFC3FF) : Color(0x4558BF)) : (night ? Color(0xF2C9A0) : Color(0xB5651D)),
                              lineWidth: 1.3))
            Text(name).textStyle(.chipLabel, night ? Ink.midText : Ink.navy).fixedSize()
        }
        .padding(.leading, 4)
        .padding(.trailing, 12)
        .frame(height: 28)
        .glass(Capsule(), fill: night ? Color(0x1A2238, 0.88) : Color.white.opacity(0.8))
    }
}

/// Mom and Lia, a 28 pt stack at the top left of her pin. Never grey.
struct CompanionStack: View {
    var faces: [String]

    var body: some View {
        ZStack(alignment: .leading) {
            ForEach(Array(faces.enumerated()), id: \.offset) { i, f in
                Face(name: f, size: 24, ring: 2, shadow: false).offset(x: CGFloat(i) * 20)
            }
        }
        .frame(width: CGFloat(28 + 20 * max(0, faces.count - 1)), height: 28, alignment: .leading)
        .figmaShadow(Color(0x10183F, 0.18), y: 2, blur: 6)
    }
}
