import SwiftUI
import CoreText

// Direction C, "Quiet glass" (Figma 576:1786): one Manrope numeral in glass with the check-in as
// light inside it, deep grounds with two soft pools of colour, and Liquid Glass on the I'm OK lens
// and the faces pill only. Sizes, colours and type come from the board's layers.

// MARK: - Tints

enum QuietTint: Equatable {
    case nightwalk, night, commute, coral, home, nightOut, tokyo

    var ground: Color {
        switch self {
        case .nightwalk: return Color(0x24256A)
        case .night: return Color(0x15163D)
        case .commute: return Color(0x113A35)
        case .coral: return Color(0x42173A)
        case .home: return Color(0x3A3380)
        case .nightOut: return Color(0x30174C)
        case .tokyo: return Color(0x2E1E5C)
        }
    }
    /// The pool of light top-left and the one lower right, with their opacity at the centre.
    var poolA: (Color, Double) {
        switch self {
        case .nightwalk: return (Color(0x8E7CF0), 0.55)
        case .night: return (Color(0x5E52C2), 0.42)
        case .commute: return (Color(0x5CCDB2), 0.5)
        case .coral: return (Color(0xE28AA8), 0.45)
        case .home: return (Color(0xCDB0FF), 0.5)
        case .nightOut: return (Color(0xDC74B4), 0.42)
        case .tokyo: return (Color(0xC79AF5), 0.5)
        }
    }
    var poolB: (Color, Double) {
        switch self {
        case .nightwalk: return (Color(0x5873DA), 0.55)
        case .night: return (Color(0x3A4FA8), 0.42)
        case .commute: return (Color(0x2F8F7C), 0.5)
        case .coral: return (Color(0xC46A86), 0.4)
        case .home: return (Color(0xFFB79A), 0.45)
        case .nightOut: return (Color(0x7A5BDA), 0.46)
        case .tokyo: return (Color(0x8E6FE6), 0.45)
        }
    }
    /// The light inside the numeral, top to bottom.
    var light: (Color, Color) {
        switch self {
        case .nightwalk, .coral: return (Color(0xF4F2FF), Color(0x8E9BFF))
        case .night: return (Color(0xE4E1FF), Color(0x7381E0))
        case .commute: return (Color(0xF0FFF9), Color(0x5FCDB0))
        case .home: return (Color(0xFFFFFF), Color(0xFFE6D6))
        case .nightOut: return (Color(0xFFEFF7), Color(0xE07AB2))
        case .tokyo: return (Color(0xF6F0FF), Color(0xB08CF0))
        }
    }
    /// The faces pill's glass tint (drawn at 30 %), and its solid panel with Reduce Transparency.
    var pillTint: Color {
        switch self {
        case .nightwalk, .coral: return Color(0x8E9BFF)
        case .night: return Color(0x6F7BE0)
        case .commute: return Color(0x5FCDB0)
        case .home: return Color(0xCDB0FF)
        case .nightOut: return Color(0xE07AB2)
        case .tokyo: return Color(0xC79AF5)
        }
    }
    var pillSolid: Color {
        switch self {
        case .nightwalk: return Color(0x5157A9)
        case .night: return Color(0x3B4081)
        case .commute: return Color(0x327869)
        case .coral: return Color(0x854768)
        case .home: return Color(0x7868B5)
        case .nightOut: return Color(0x7A4185)
        case .tokyo: return Color(0x6F5AA2)
        }
    }
    /// The frost while she holds for help (board C5: #1E1F5C at 34 % over a 30 pt blur).
    var frost: Color {
        switch self {
        case .nightwalk: return Color(0x1E1F5C)
        case .night: return Color(0x10102E)
        case .commute: return Color(0x0D2C28)
        case .coral: return Color(0x32112C)
        case .home: return Color(0x2C2660)
        case .nightOut: return Color(0x2A1240)
        case .tokyo: return Color(0x251849)
        }
    }
    /// The soft glow behind the turn arrow, in the mode's colour.
    var glow: Color {
        switch self {
        case .night: return Color(0x7381E0)
        case .commute: return Color(0x5FCDB0)
        case .nightOut: return Color(0xF49AC4)
        case .tokyo: return Color(0xC8A6FF)
        default: return Color(0x8E9BFF)
        }
    }
    /// The opaque card (watchOS 10 and 11, or Reduce Transparency): white at 16 % over the ground.
    var opaqueCard: Color {
        switch self {
        case .night: return Color(0x3A3B5C)
        case .commute: return Color(0x375955)
        case .nightOut: return Color(0x513C69)
        case .tokyo: return Color(0x4F4276)
        case .coral: return Color(0x5F3A58)
        case .home: return Color(0x5752A0)
        default: return Color(0x474882)
        }
    }
}

// MARK: - Type

/// Board type at fixed sizes: the watch keeps its one grid, and Larger Text has its own layout.
enum QType {
    static func manrope(_ size: CGFloat, extraBold: Bool = true) -> Font {
        .custom(extraBold ? "Manrope-ExtraBold" : "Manrope-Bold", fixedSize: size)
    }
    static func dm(_ size: CGFloat, _ weight: Font.DMWeight) -> Font {
        .custom("DMSans-" + weight.rawValue, fixedSize: size)
    }
    /// SF Compact Rounded, as the board's system labels.
    static func rounded(_ size: CGFloat, _ weight: Font.Weight) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }
}

// MARK: - Grid

/// Every position on the board, for 46 mm (208 x 248 pt) and 42 mm (187 x 223 pt), at the default
/// text size and at Larger Text. 42 mm takes the board's own values where it has a frame
/// (C12, C13) and 0.9 of the 46 mm grid elsewhere.
struct QGrid {
    let w: CGFloat, h: CGFloat
    let k: CGFloat
    let small: Bool
    let ax: Bool

    init(size: CGSize, ax: Bool) {
        w = max(size.width, 150)
        h = max(size.height, 180)
        small = w < 200
        k = small ? 187.0 / 208.0 : 1
        self.ax = ax
    }

    private func s(_ v: CGFloat) -> CGFloat { v * k }
    private func r(_ x: CGFloat, _ y: CGFloat, _ wd: CGFloat, _ ht: CGFloat) -> CGRect {
        CGRect(x: x * k, y: y * k, width: wd * k, height: ht * k)
    }

    // Title row: the mode glyph top-leading, opposite the system time.
    var icon: CGRect { ax ? r(16, 16, 18, 18) : r(16, 18, 16, 16) }
    var title: CGPoint { small ? CGPoint(x: 13.5, y: ax ? 34 : 41.4) : CGPoint(x: 15, y: ax ? 38 : 46) }
    var titleSize: CGFloat { ax ? (small ? 20 : 22) : 16 }

    // The numeral: its ink's left edge and top, as the board aligns every digit.
    var numeralSize: CGFloat { ax ? s(96) : (small ? 126 : 140) }
    var numeralTracking: CGFloat { -0.04 * numeralSize }
    var inkLeft: CGFloat { s(15) }
    var inkTop: CGFloat { ax ? s(50.34) : s(58.24) }
    /// "min": its box top sits this far above the numeral's baseline, after a gap from the ink.
    var unitSize: CGFloat { ax ? s(30) : (small ? 20 : 22) }
    var unitGap: CGFloat { ax ? s(7.93) : s(10.48) }
    var unitAboveBaseline: CGFloat { ax ? s(30.9) : s(74.07) }
    /// "home 10:42": beside the numeral, or under it at Larger Text.
    var homeSize: CGFloat { ax ? (small ? 19 : 21) : 15 }
    var homeAboveBaseline: CGFloat { ax ? -s(7.22) : s(49.27) }

    // The faces pill, for two faces.
    var pill: CGRect { ax ? r(113, 44, 72, 38) : r(121, 48, 72, 38) }
    var pillFace: CGFloat { s(25) }
    var pillRing: CGFloat { s(2.5) }
    var pillPad: CGFloat { s(4) }

    // The bottom slot: Hold for help, pinned in every state.
    var slot: CGRect { small ? CGRect(x: 13, y: 158, width: 161, height: 44) : CGRect(x: 15, y: 174, width: 178, height: 48) }
    var slotLabel: CGFloat { ax ? (small ? 19 : 21) : 15 }
    var slotIcon: Bool { !ax }

    // The lens, per state.
    var dueLens: CGRect {
        if ax { return r(16, 52, 176, 104) }
        return small ? CGRect(x: 14.4, y: 58.5, width: 158.2, height: 72) : CGRect(x: 16, y: 65, width: 176, height: 80)
    }
    var dueOK: CGFloat { ax ? s(40) : (small ? 32 : 36) }
    var dueOKTop: CGFloat { ax ? s(12.8) : (small ? 1.37 : 1.46) }
    var dueRowTop: CGFloat { ax ? s(56.35) : (small ? 42.15 : 47) }
    var dueRowFaces: Bool { !ax }

    var missedLens: CGRect {
        if ax { return r(16, 68, 176, 72) }
        return small ? CGRect(x: 14.4, y: 64.8, width: 158.2, height: 59.4) : CGRect(x: 16, y: 72, width: 176, height: 66)
    }
    var missedOK: CGFloat { small ? 29 : 32 }
    var missedOKTop: CGFloat { ax ? s(2.83) : (small ? 0.95 : 2.03) }
    var missedSubTop: CGFloat { ax ? s(37.43) : (small ? 33.58 : 38.31) }

    var alertLens: CGRect { ax ? r(16, 48, 176, 92) : r(16, 54, 176, 76) }
    var alertOK: CGFloat { small ? 29 : 32 }
    var alertHoldForTop: CGFloat { ax ? s(10) : s(13.31) }
    var alertOKTop: CGFloat { ax ? s(37) : s(24.01) }

    func lensRadius(_ lens: CGRect) -> CGFloat { min(30 * k, lens.height / 2) }

    /// The small line inside the lens and under it ("0:58", "Sound 0:59", "Alert sent").
    var lineSize: CGFloat { ax ? (small ? 19 : 21) : 15 }
    var rowFace: CGFloat { small ? 14 : 16 }

    // Lines under the lens.
    var missedRowTop: CGFloat { ax ? s(144.12) : (small ? 131.4 : 146) }
    var soundLineTop: CGFloat { ax ? s(144.12) : s(144.75) }
    var alertRowTop: CGFloat { ax ? s(150) : s(146) }
    var rowFaces: Bool { !ax }

    // Holding for help: the hand and Keep holding over the frost.
    var hand: CGRect { ax ? r(90, 66, 28, 28) : r(90, 76, 28, 28) }
    var keepHoldingTop: CGFloat { ax ? s(102) : s(111.88) }

    // Home safe.
    var homeTitle: CGPoint { CGPoint(x: s(12.2), y: ax ? s(26) : s(35.8)) }
    var homeTitleSize: CGFloat { small ? 36 : 40 }
    var proofTop: CGFloat { ax ? s(120) : s(130.27) }
    var proofSize: CGFloat { ax ? (small ? 19 : 21) : 15 }

    // C17, 250 ms: the glass halfway from the numeral to the lens.
    var morphMid: CGRect { r(26, 70, 156, 70) }

    // Larger Text, walking: everything above the pinned slot scrolls (C14).
    var fadeTop: CGFloat { s(140) }
    var solidTop: CGFloat { s(180) }
}

// MARK: - Ground

/// The deep ground and its two soft pools of colour.
struct QuietGround: View {
    var tint: QuietTint
    var g: QGrid

    var body: some View {
        let a = tint.poolA, b = tint.poolB
        let home = tint == .home
        ZStack(alignment: .topLeading) {
            tint.ground
            pool(a.0, a.1, home ? CGRect(x: -100, y: -110, width: 280, height: 280) : CGRect(x: -90, y: -90, width: 260, height: 260))
            pool(b.0, b.1, home ? CGRect(x: 70, y: 90, width: 260, height: 260) : CGRect(x: 60, y: 40, width: 260, height: 260))
        }
        .frame(width: g.w, height: g.h, alignment: .topLeading)
        .clipped()
        .accessibilityHidden(true)
    }

    private func pool(_ c: Color, _ o: Double, _ box: CGRect) -> some View {
        let d = box.width * g.k
        return Circle()
            .fill(RadialGradient(colors: [c.opacity(o), c.opacity(0)], center: .center, startRadius: 0, endRadius: d / 2))
            .frame(width: d, height: d)
            .offset(x: box.minX * g.k, y: box.minY * g.k)
    }
}

// MARK: - The numeral

/// The numeral's outline from Manrope ExtraBold, with its ink's top-left corner at the origin.
struct NumeralOutline {
    let path: Path
    let ink: CGSize
    /// From the ink's top down to the baseline.
    let baseline: CGFloat
    /// Below the baseline to the bottom of the font's box (its descent), where the board's light ends.
    let descent: CGFloat

    init(_ text: String, size: CGFloat, tracking: CGFloat) {
        let font = CTFontCreateWithName("Manrope-ExtraBold" as CFString, size, nil)
        let chars: [UniChar] = Array(text.utf16)
        var glyphs = [CGGlyph](repeating: 0, count: chars.count)
        _ = CTFontGetGlyphsForCharacters(font, chars, &glyphs, chars.count)
        var advances = [CGSize](repeating: .zero, count: glyphs.count)
        _ = CTFontGetAdvancesForGlyphs(font, .horizontal, glyphs, &advances, glyphs.count)
        let raw = CGMutablePath()
        var x: CGFloat = 0
        for i in 0..<glyphs.count {
            if let outline = CTFontCreatePathForGlyph(font, glyphs[i], nil) {
                // Core Text draws upward from the baseline; flip it into the screen's downward y.
                raw.addPath(outline, transform: CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: x, ty: 0))
            }
            x += advances[i].width + tracking
        }
        var box = raw.boundingBoxOfPath
        if box.isNull || box.isEmpty { box = CGRect(x: 0, y: -size * 0.72, width: size * 0.5, height: size * 0.72) }
        let moved = CGMutablePath()
        moved.addPath(raw, transform: CGAffineTransform(translationX: -box.minX, y: -box.minY))
        path = Path(moved)
        ink = box.size
        baseline = -box.minY
        descent = CTFontGetDescent(font)
    }
}

struct GlyphShape: Shape {
    var glyph: Path
    func path(in rect: CGRect) -> Path { glyph.offsetBy(dx: rect.minX, dy: rect.minY) }
}

/// The numeral in glass: white at 20 % inside a 1.5 pt rim (white 85 %), and the light that
/// fills it from the bottom, `level` of the way up its ink, with a 3 pt meniscus on top.
struct NumeralGlass: View {
    var outline: NumeralOutline
    var level: Double
    var tint: QuietTint
    var lightOpacity: Double = 1
    /// Always On (D24): the light at half strength and the rim fully white.
    var flat = false

    var body: some View {
        let shape = GlyphShape(glyph: outline.path)
        let ink = outline.ink
        let lv = CGFloat(min(1, max(0, level)))
        let top = ink.height * (1 - lv)
        let bottom = outline.baseline + outline.descent
        let colors = tint.light
        ZStack(alignment: .topLeading) {
            shape.fill(Color.white.opacity(flat ? 0.08 : 0.2))
            Group {
                Rectangle().fill(LinearGradient(colors: [colors.0, colors.1], startPoint: .top, endPoint: .bottom))
            }
            .frame(width: ink.width, height: max(0, bottom - top))
            .offset(y: top)
            .opacity(lightOpacity * (flat ? 0.5 : 1))
            if lv > 0.01 && lv < 0.99 && !flat {
                Rectangle()
                    .fill(LinearGradient(colors: [Color.white.opacity(0), Color.white.opacity(0.75)], startPoint: .top, endPoint: .bottom))
                    .frame(width: ink.width, height: 3)
                    .offset(y: top - 3)
                    .opacity(lightOpacity)
            }
            // The rim: a 1.5 pt white line inside the glyph (a 3 pt stroke, clipped to the glyph), 85 %,
            // and fully white in Always On so the digit still reads.
            shape.stroke(Color.white.opacity(flat ? 1 : 0.85), lineWidth: 3)
        }
        .frame(width: ink.width, height: ink.height, alignment: .topLeading)
        .clipShape(shape)
        .accessibilityHidden(true)
    }
}

// MARK: - The lens

/// The lens's outline inset by `inset`, starting at 12 o'clock and running clockwise, so
/// `trim(from: 0, to: f)` lights f of it from the top, clockwise.
struct LensTrack: Shape {
    var radius: CGFloat
    var inset: CGFloat = 3

    func path(in rect: CGRect) -> Path {
        let b = rect.insetBy(dx: inset, dy: inset)
        let rr = max(0, min(radius - inset, b.height / 2, b.width / 2))
        var p = Path()
        p.move(to: CGPoint(x: b.midX, y: b.minY))
        p.addArc(tangent1End: CGPoint(x: b.maxX, y: b.minY), tangent2End: CGPoint(x: b.maxX, y: b.maxY), radius: rr)
        p.addArc(tangent1End: CGPoint(x: b.maxX, y: b.maxY), tangent2End: CGPoint(x: b.minX, y: b.maxY), radius: rr)
        p.addArc(tangent1End: CGPoint(x: b.minX, y: b.maxY), tangent2End: CGPoint(x: b.minX, y: b.minY), radius: rr)
        p.addArc(tangent1End: CGPoint(x: b.minX, y: b.minY), tangent2End: CGPoint(x: b.maxX, y: b.minY), radius: rr)
        p.addLine(to: CGPoint(x: b.midX, y: b.minY))
        return p
    }
}

/// The lens's glass: Liquid Glass tinted #5468C4 at 86 %, the board's 1 pt edge light, and its
/// shadow. Reduce Transparency: a solid tinted panel.
struct LensGlass: View {
    var radius: CGFloat
    var edge = true
    var solid = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .circular)
        Group {
            if solid {
                shape.fill(Color(0x5468C4))
            } else {
                Color.clear.glassEffect(.regular.tint(Color(0x5468C4, 0.86)), in: shape)
            }
        }
        .overlay {
            if edge {
                shape.strokeBorder(LinearGradient(colors: [Color.white.opacity(0.5), Color.white.opacity(0.06)], startPoint: .top, endPoint: .bottom), lineWidth: 1)
            }
        }
        .figmaShadow(Color(0x0B0D2E, 0.16), y: 8, blur: 24)
        .accessibilityHidden(true)
    }
}

/// C17: "the 8 becomes the lens". One object: at p 0 the glass sits on the numeral's ink, at 0.5
/// it has stretched to the board's halfway frame, at 1 it is the lens.
struct LensMorph: ViewModifier, Animatable {
    var p: CGFloat
    var from: CGRect
    var mid: CGRect
    var to: CGRect

    var animatableData: AnimatablePair<CGFloat, CGRect.AnimatableData> {
        get { AnimatablePair(p, to.animatableData) }
        set { p = newValue.first; to.animatableData = newValue.second }
    }

    func body(content: Content) -> some View {
        let t = min(1, max(0, p))
        let rect = t < 0.5 ? QMath.lerp(from, mid, t * 2) : QMath.lerp(mid, to, (t - 0.5) * 2)
        content
            .frame(width: max(1, rect.width), height: max(1, rect.height))
            .offset(x: rect.minX, y: rect.minY)
            .opacity(Double(min(1, t * 1.6)))
    }
}

enum QMath {
    static func lerp(_ a: CGFloat, _ b: CGFloat, _ t: CGFloat) -> CGFloat { a + (b - a) * t }
    static func lerp(_ a: CGRect, _ b: CGRect, _ t: CGFloat) -> CGRect {
        CGRect(x: lerp(a.minX, b.minX, t), y: lerp(a.minY, b.minY, t),
               width: lerp(a.width, b.width, t), height: lerp(a.height, b.height, t))
    }
}

// MARK: - The faces pill

/// Who is with her: Mom and Lia in mode-tinted glass, top right while walking. While the turn card
/// shows, the pill shrinks into the top row (`compact`), so she still sees who is with her.
struct FacesPill: View {
    var faces: [String]
    var tint: QuietTint
    var g: QGrid
    var solid = false
    /// Home safe: they lift off the glass and fade, and the glass empties.
    var lifted = false
    var reduceMotion = false
    var compact = false

    static func size(_ n: Int, _ g: QGrid, compact: Bool) -> CGSize {
        let count = CGFloat(max(1, n))
        if compact { return CGSize(width: 3 + count * 21, height: 24) }
        let d = g.pillFace + 2 * g.pillRing
        return CGSize(width: g.pillPad * 2 + count * d + (count - 1) * g.pillPad, height: g.pill.height)
    }

    var body: some View {
        let box = FacesPill.size(faces.count, g, compact: compact)
        let photo = compact ? 15 : g.pillFace
        let ring = compact ? 1.5 : g.pillRing
        let pad = compact ? 3 : g.pillPad
        ZStack(alignment: .leading) {
            Group {
                if solid {
                    Capsule().fill(tint.pillSolid)
                } else {
                    Color.clear.glassEffect(.regular.tint(tint.pillTint.opacity(compact ? 0.34 : 0.3)), in: Capsule())
                }
            }
            .figmaShadow(Color(0x0B0D2E, 0.16), y: 8, blur: 24)
            .opacity(lifted ? 0 : 1)
            HStack(spacing: pad) {
                ForEach(Array(faces.enumerated()), id: \.offset) { i, name in
                    Face(name: name, size: photo, ring: ring, shadow: false)
                        .offset(y: lifted && !reduceMotion ? -10 * g.k : 0)
                        .opacity(lifted ? 0 : 1)
                        // Lia lets go 60 ms after Mom.
                        .animation(.easeOut(duration: 0.3).delay(Double(i) * 0.06), value: lifted)
                }
            }
            .padding(.leading, pad)
        }
        .frame(width: box.width, height: box.height)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(FacesPill.names(faces)) can see you")
    }

    static func names(_ faces: [String]) -> String {
        faces.map { $0 == "mom" ? "Mom" : ($0 == "lia" ? "Lia" : $0.capitalized) }.joined(separator: " and ")
    }
}

// MARK: - The bottom slot

/// Hold for help: the pink capsule, or while she holds, wine with the fill rising left to right.
struct HoldSlot: View {
    var g: QGrid
    var label = "Hold for help"
    var holding = false
    var fraction: Double = 0
    /// Always On (D24): an outlined capsule with a blush label.
    var dimmed = false

    var body: some View {
        let ink = holding ? Color.white : (dimmed ? Color(0xFFC2CC) : Color(0x5A0F1F))
        ZStack(alignment: .leading) {
            if dimmed && !holding {
                Capsule().fill(Color(0xFFB3C0, 0.1))
                Capsule().strokeBorder(Color(0xFFB3C0, 0.75), lineWidth: 1.5)
            } else if holding {
                Capsule().fill(Color(0x7A2E48))
                Rectangle()
                    .fill(LinearGradient(colors: [Color(0xBE3349), Color(0xA72A40)], startPoint: .leading, endPoint: .trailing))
                    .frame(width: g.slot.width * CGFloat(min(1, max(0, fraction))))
            } else {
                Capsule().fill(LinearGradient(colors: [Color(0xF8B4C0), Color(0xEE97A8)], startPoint: .top, endPoint: .bottom))
            }
            HStack(spacing: 6) {
                if g.slotIcon {
                    Icon(name: .hand, size: 16, color: ink, lineWidth: 1.17)
                }
                Text(label)
                    .font(QType.rounded(g.slotLabel, .semibold))
                    .foregroundStyle(ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(width: g.slot.width)
        }
        .frame(width: g.slot.width, height: g.slot.height)
        .clipShape(Capsule())
        .figmaShadow(holding || dimmed ? Color.clear : Color(0x10183F, 0.18), y: 2, blur: 6)
    }
}
