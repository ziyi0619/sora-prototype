import SwiftUI
import CoreText

// Direction C, "Quiet glass", on one grid (Figma 675:2445 "C for phone flows" and 805:11083 "C with
// directions"): one Manrope numeral in glass with the check-in as light inside it, one deep ground per
// mode with two soft pools of colour, and watchOS 26 Liquid Glass on every control and floating piece.
// Sizes, colours and type come from the boards' layers.

// MARK: - Tints

/// One tint per walk mode. The ground never changes with the state: Home safe adds its warm light and
/// the alerts their faint coral light on top (QuietGround).
enum QuietTint: Equatable {
    case nightwalk, night, commute, nightOut, tokyo

    var ground: Color {
        switch self {
        case .nightwalk: return Color(0x24256A)
        case .night: return Color(0x15163D)
        case .commute: return Color(0x113A35)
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
        case .nightOut: return (Color(0xDC74B4), 0.42)
        case .tokyo: return (Color(0xC79AF5), 0.5)
        }
    }
    var poolB: (Color, Double) {
        switch self {
        case .nightwalk: return (Color(0x5873DA), 0.55)
        case .night: return (Color(0x3A4FA8), 0.42)
        case .commute: return (Color(0x2F8F7C), 0.5)
        case .nightOut: return (Color(0x7A5BDA), 0.46)
        case .tokyo: return (Color(0x8E6FE6), 0.45)
        }
    }
    /// The light inside the numeral, top to bottom.
    var light: (Color, Color) {
        switch self {
        case .nightwalk: return (Color(0xF4F2FF), Color(0x8E9BFF))
        case .night: return (Color(0xE4E1FF), Color(0x7381E0))
        case .commute: return (Color(0xF0FFF9), Color(0x5FCDB0))
        case .nightOut: return (Color(0xFFEFF7), Color(0xE07AB2))
        case .tokyo: return (Color(0xF6F0FF), Color(0xB08CF0))
        }
    }
    /// The faces pill's glass tint (drawn at 34 %), and its solid panel with Reduce Transparency.
    var pillTint: Color {
        switch self {
        case .nightwalk: return Color(0x8E9BFF)
        case .night: return Color(0x6F7BE0)
        case .commute: return Color(0x5FCDB0)
        case .nightOut: return Color(0xE07AB2)
        case .tokyo: return Color(0xC79AF5)
        }
    }
    var pillSolid: Color {
        switch self {
        case .nightwalk: return Color(0x545AAD)
        case .night: return Color(0x3B4081)
        case .commute: return Color(0x327869)
        case .nightOut: return Color(0x7A4185)
        case .tokyo: return Color(0x6F5AA2)
        }
    }
    /// I'm OK's glass, in the mode's tint (drawn at 62 %), and solid with Reduce Transparency.
    var lens: Color {
        switch self {
        case .nightwalk: return Color(0x5468C4)
        case .night: return Color(0x3E4A9E)
        case .commute: return Color(0x2E8C78)
        case .nightOut: return Color(0x9A3F8E)
        case .tokyo: return Color(0x7457C4)
        }
    }
    /// The frost while she holds for help (W4.1: #1E1F5C at 34 % over a 30 pt blur).
    var frost: Color {
        switch self {
        case .nightwalk: return Color(0x1E1F5C)
        case .night: return Color(0x10102E)
        case .commute: return Color(0x0D2C28)
        case .nightOut: return Color(0x2A1240)
        case .tokyo: return Color(0x251849)
        }
    }
    /// The opaque card (watchOS 10 and 11, or Reduce Transparency): white at 16 % over the ground.
    var opaqueCard: Color {
        switch self {
        case .nightwalk: return Color(0x474882)
        case .night: return Color(0x3A3B5C)
        case .commute: return Color(0x375955)
        case .nightOut: return Color(0x513C69)
        case .tokyo: return Color(0x4F4276)
        }
    }
    /// The turn card's header names the mode, in a pale ink of its colour.
    var modeName: String {
        switch self {
        case .nightwalk, .night: return "Nightwalk"
        case .commute: return "Commute"
        case .nightOut: return "Night out"
        case .tokyo: return "Traveling"
        }
    }
    var modeInk: Color {
        switch self {
        case .nightwalk: return Color(0xE8EBFF)
        case .night: return Color(0xE4E7FF)
        case .commute: return Color(0xD9FBF1)
        case .nightOut: return Color(0xFFE3F1)
        case .tokyo: return Color(0xF1E8FF)
        }
    }
}

// MARK: - Type

/// Board type at fixed sizes: the watch keeps its one grid, and Larger Text has its own sizes on it.
enum QType {
    static func manrope(_ size: CGFloat, extraBold: Bool = true) -> Font {
        .custom(extraBold ? "Manrope-ExtraBold" : "Manrope-Bold", fixedSize: size)
    }
    static func dm(_ size: CGFloat, _ weight: Font.DMWeight) -> Font {
        .custom("DMSans-" + weight.rawValue, fixedSize: size)
    }
    /// SF Compact Rounded, as the boards' system labels.
    static func rounded(_ size: CGFloat, _ weight: Font.Weight) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }
}

// MARK: - Grid

/// The one grid every watch screen sits on, for 46 mm (208 x 248 pt); 42 mm (187 x 223 pt) is the
/// same grid at 187/208 (D11: 13.5 pt margins, the 161 x 44 slot at y 158), with small text kept at
/// its size. Rows: the top row (mode glyph, Mom and Lia's pill, the system time); the main area from
/// y 46 inside 15 pt margins (the numeral, the turn card, or a headline over the I'm OK lens); one
/// line under the lens; and the 178 x 48 slot at y 174.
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

    var margin: CGFloat { s(15) }

    // The top row: the mode glyph, then Mom and Lia's pill, opposite the system time.
    var icon: CGRect { r(16, 18, 16, 16) }
    var pillOrigin: CGPoint { CGPoint(x: s(38), y: s(13)) }
    var pillHeight: CGFloat { s(24) }
    /// Faces in the pill: 15 pt photos in a 1.5 pt white ring, 13 pt apart, so they overlap.
    var pillFace: CGFloat { s(15) }
    var pillRing: CGFloat { s(1.5) }
    var pillStep: CGFloat { s(13) }
    var pillPad: CGFloat { s(3) }

    // The main area: the numeral, the turn card, the frost card, or the headline and the lens.
    var main: CGRect { r(15, 46, 178, 120) }
    var mainRadius: CGFloat { s(28) }
    /// The headline over the lens ("Check-in 0:58", "Alert sent", "Hold 2 seconds"): its text box.
    var headline: CGPoint { CGPoint(x: s(14.5), y: ax ? s(40) : s(42.4)) }
    var headlineSize: CGFloat { ax ? (small ? 20 : 22) : 16 }
    var lens: CGRect { r(15, 70, 178, 64) }
    var lensRadius: CGFloat { s(30) }
    var okSize: CGFloat { ax ? (small ? 34 : 38) : (small ? 29 : 32) }
    /// The one line under the lens ("Sound 0:59", "Alert sent at 10:34"): its text box top.
    var underLensTop: CGFloat { ax ? s(139) : s(141.9) }
    var lineSize: CGFloat { ax ? (small ? 19 : 21) : 15 }

    // The numeral: its ink's left edge and its baseline, as the board sets every digit.
    var numeralSize: CGFloat { ax ? s(96) : (small ? 126 : 140) }
    var numeralTracking: CGFloat { -0.04 * numeralSize }
    var inkLeft: CGFloat { s(15) }
    var numeralBaseline: CGFloat { ax ? s(120.9) : s(150.64) }
    /// "min": its box top sits this far above the numeral's baseline, after a gap from the ink.
    var unitSize: CGFloat { ax ? s(30) : (small ? 20 : 22) }
    var unitGap: CGFloat { ax ? s(7.93) : s(10.48) }
    var unitAboveBaseline: CGFloat { ax ? s(30.9) : s(74.07) }
    /// "home": beside the numeral under "min", or under the numeral at Larger Text.
    var homeSize: CGFloat { ax ? (small ? 19 : 21) : 15 }
    var homeAboveBaseline: CGFloat { ax ? -s(7.22) : s(49.27) }

    // The bottom slot: Hold for help (or Done), pinned in every state.
    var slot: CGRect { small ? CGRect(x: 13, y: 158, width: 161, height: 44) : CGRect(x: 15, y: 174, width: 178, height: 48) }
    var slotLabel: CGFloat { ax ? (small ? 19 : 21) : 15 }
    var slotIcon: Bool { !ax }

    // Holding for help: the hand and Keep holding on the frost card in the main area (W4.1).
    var hand: CGRect { r(90, 78.8, 28, 28) }
    var keepHoldingTop: CGFloat { s(114.7) }

    // Home safe (D8).
    var homeTitle: CGPoint { CGPoint(x: s(12.2), y: ax ? s(26) : s(31.8)) }
    var homeTitleSize: CGFloat { small ? 36 : 40 }
    var proofTop: CGFloat { ax ? s(118) : s(126.3) }
    var proofSize: CGFloat { ax ? (small ? 19 : 21) : 15 }

    // C17, 250 ms: the glass halfway from the numeral to the lens.
    var morphMid: CGRect { r(26, 66, 156, 68) }

    // Larger Text, walking: everything above the pinned slot scrolls (C14).
    var fadeTop: CGFloat { s(140) }
    var solidTop: CGFloat { s(172) }
}

// MARK: - Ground

/// The mode's deep ground and its two soft pools of colour, with Home safe's warm light (D8) or the
/// alerts' faint coral light (W4.2, W6.1, D20) added on top.
struct QuietGround: View {
    var tint: QuietTint
    var g: QGrid
    var home = false
    var alert = false

    var body: some View {
        let a = tint.poolA, b = tint.poolB
        ZStack(alignment: .topLeading) {
            tint.ground
            pool(a.0, a.1, CGRect(x: -90, y: -90, width: 260, height: 260))
            pool(b.0, b.1, CGRect(x: 60, y: 40, width: 260, height: 260))
            light(Gradient(stops: [.init(color: Color(0xFF8FA3, 0.3), location: 0),
                                   .init(color: Color(0xFF8FA3, 0), location: 1)]),
                  CGRect(x: -62.4, y: 154.3, width: 332.8, height: 223.2))
                .opacity(alert ? 1 : 0)
            light(Gradient(stops: [.init(color: Color(0xFFD9BD, 0.38), location: 0),
                                   .init(color: Color(0xE9B8E0, 0.14), location: 0.45),
                                   .init(color: Color(0xE9B8E0, 0), location: 1)]),
                  CGRect(x: -92.6, y: 80.6, width: 393.1, height: 181))
                .opacity(home ? 1 : 0)
        }
        .frame(width: g.w, height: g.h, alignment: .topLeading)
        .clipped()
        .animation(.easeInOut(duration: 0.3), value: alert)
        .animation(.easeOut(duration: 0.6), value: home)
        .accessibilityHidden(true)
    }

    private func pool(_ c: Color, _ o: Double, _ box: CGRect) -> some View {
        let d = box.width * g.k
        return Circle()
            .fill(RadialGradient(colors: [c.opacity(o), c.opacity(0)], center: .center, startRadius: 0, endRadius: d / 2))
            .frame(width: d, height: d)
            .offset(x: box.minX * g.k, y: box.minY * g.k)
    }

    /// An elliptical light: the board's radial fill stretched over its box, clear at the box's edge.
    private func light(_ gradient: Gradient, _ box: CGRect) -> some View {
        Ellipse()
            .fill(EllipticalGradient(gradient: gradient, center: .center, startRadiusFraction: 0, endRadiusFraction: 0.5))
            .frame(width: box.width * g.k, height: box.height * g.k)
            .offset(x: box.minX * g.k, y: box.minY * g.k)
    }
}

// MARK: - Liquid Glass

/// Liquid Glass as the boards draw it: the system's glass with the layer's tint, the boards' 1 pt edge
/// light (white 55 % to 8 %) and their 0 6 18 shadow (#0B0D2E at 18 %). `clear` is the clear variant
/// the boards use for information (the turn card, the frost card); controls use the regular variant.
struct GlassShape<S: InsettableShape>: View {
    var shape: S
    var tint: Color
    var clear = false
    var interactive = false
    var edge = true

    var body: some View {
        let base: Glass = clear ? .clear : .regular
        let glass = base.tint(tint).interactive(interactive)
        Color.clear
            .glassEffect(glass, in: shape)
            .overlay {
                if edge {
                    shape.strokeBorder(LinearGradient(colors: [Color.white.opacity(0.55), Color.white.opacity(0.08)],
                                                      startPoint: .top, endPoint: .bottom), lineWidth: 1)
                }
            }
            .figmaShadow(Color(0x0B0D2E, 0.18), y: 6, blur: 18)
            .accessibilityHidden(true)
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

/// I'm OK's glass: Liquid Glass in the mode's tint at 62 %, with the boards' edge light and shadow.
/// Reduce Transparency: a solid panel in the same tint.
struct LensGlass: View {
    var radius: CGFloat
    var tint: QuietTint
    var solid = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .circular)
        if solid {
            shape.fill(tint.lens)
                .overlay(shape.strokeBorder(Color.white.opacity(0.22), lineWidth: 1))
                .figmaShadow(Color(0x0B0D2E, 0.16), y: 8, blur: 24)
                .accessibilityHidden(true)
        } else {
            GlassShape(shape: shape, tint: tint.lens.opacity(0.62))
        }
    }
}

// MARK: - The faces pill

/// Who is with her: Mom and Lia in mode-tinted glass, in the top row beside the mode glyph on every
/// screen of the walk. 24 pt tall; 15 pt faces in white rings, 13 pt apart, Mom on top.
struct FacesPill: View {
    var faces: [String]
    var tint: QuietTint
    var g: QGrid
    var solid = false
    /// Always On (D24): the glass without its shadow; the face dims it to 70 %.
    var flat = false
    /// Home safe: they lift off the glass and fade, and the glass empties.
    var lifted = false
    var reduceMotion = false

    static func size(_ n: Int, _ g: QGrid) -> CGSize {
        let count = CGFloat(max(1, n))
        return CGSize(width: 2 * g.pillPad + g.pillFace + 2 * g.pillRing + (count - 1) * g.pillStep, height: g.pillHeight)
    }

    var body: some View {
        let box = FacesPill.size(faces.count, g)
        let d = g.pillFace + 2 * g.pillRing
        ZStack(alignment: .leading) {
            Group {
                if solid {
                    Capsule().fill(tint.pillSolid)
                } else if flat {
                    Capsule().fill(tint.pillTint.opacity(0.34))
                } else {
                    Color.clear
                        .glassEffect(.regular.tint(tint.pillTint.opacity(0.34)), in: Capsule())
                        .figmaShadow(Color(0x0B0D2E, 0.18), y: 6, blur: 18)
                }
            }
            .opacity(lifted ? 0 : 1)
            HStack(spacing: g.pillStep - d) {
                ForEach(Array(faces.enumerated()), id: \.offset) { i, name in
                    Face(name: name, size: g.pillFace, ring: g.pillRing, shadow: false)
                        .zIndex(Double(faces.count - i))
                        .offset(y: lifted && !reduceMotion ? -10 * g.k : 0)
                        .opacity(lifted ? 0 : 1)
                        // Lia lets go 60 ms after Mom.
                        .animation(.easeOut(duration: 0.3).delay(Double(i) * 0.06), value: lifted)
                }
            }
            .padding(.leading, g.pillPad)
        }
        .frame(width: box.width, height: box.height)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(FacesPill.names(faces)) can see you")
    }

    /// "Mom and Lia", as VoiceOver reads the pill.
    static func names(_ faces: [String]) -> String {
        faces.map(name).joined(separator: " and ")
    }

    /// "Mom & Lia", as Home safe writes them (D8).
    static func shortNames(_ faces: [String]) -> String {
        faces.map(name).joined(separator: " & ")
    }

    private static func name(_ face: String) -> String {
        face == "mom" ? "Mom" : (face == "lia" ? "Lia" : face.capitalized)
    }
}

// MARK: - The bottom slot

/// Hold for help: coral Liquid Glass (#E0455F at 72 %) with a white hand and label. While she holds,
/// the glass thins to 30 % and the wine fill (#C33550) rises left to right (W4.1). Always On (D24): the
/// coral at 30 % with a white rim, no refraction. Reduce Transparency (D26): solid #B5394F.
struct HoldSlot: View {
    var g: QGrid
    var label = "Hold for help"
    var holding = false
    var fraction: Double = 0
    var dimmed = false
    var solid = false

    var body: some View {
        let shape = Capsule()
        let ink = dimmed && !holding ? Color(0xFFE6EA) : Color.white
        ZStack(alignment: .leading) {
            if dimmed && !holding {
                shape.fill(Color(0xE0455F, 0.3))
                shape.strokeBorder(Color.white.opacity(0.28), lineWidth: 1)
            } else if solid {
                shape.fill(holding ? Color(0x7A2E48) : Color(0xB5394F))
                    .figmaShadow(Color(0x10183F, 0.18), y: 2, blur: 6)
            } else {
                GlassShape(shape: shape, tint: Color(0xE0455F, holding ? 0.3 : 0.72), interactive: true)
            }
            if holding {
                Rectangle()
                    .fill(Color(0xC33550, 0.95))
                    .frame(width: g.slot.width * CGFloat(min(1, max(0, fraction))))
                    .frame(width: g.slot.width, height: g.slot.height, alignment: .leading)
                    .clipShape(shape)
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
    }
}
