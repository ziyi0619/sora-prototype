import SwiftUI
import CoreText

// MARK: - Colour

extension Color {
    /// `Color(0x1B2A5E)` or `Color(0x1B2A5E, 0.2)`.
    init(_ hex: UInt32, _ opacity: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: opacity)
    }
}

/// The SORA 5.0 colours, named for their job. Values come from the Figma layers.
enum Ink {
    /// A colour that turns darker when the person has Increase Contrast on (iOS); on the watch the
    /// normal value.
    static func contrast(_ normal: UInt32, high: UInt32) -> Color {
        #if os(iOS)
        func ui(_ v: UInt32) -> UIColor {
            UIColor(red: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255,
                    blue: CGFloat(v & 0xFF) / 255, alpha: 1)
        }
        return Color(UIColor { $0.accessibilityContrast == .high ? ui(high) : ui(normal) })
        #else
        return Color(normal)
        #endif
    }

    static let navy = Ink.contrast(0x1B2A5E, high: 0x0A1F47)        // headlines, numbers, icons
    // Increase Contrast values are board 12.2's: #0A1F47 strong, #2E2D35 secondary, #55545E meta.
    static let body = Ink.contrast(0x4A5275, high: 0x2E2D35)   // body text and the ETA line
    static let meta = Ink.contrast(0x6B7290, high: 0x55545E)   // quiet meta
    /// Meta lines: pill subtitles, status lines, "Mom · just now", captions, toasts.
    static let metaLine = Ink.contrast(0x4A5275, high: 0x55545E)
    /// The visible edge on solid surfaces with Increase Contrast or Reduce Transparency (board 12.2).
    static let contrastEdge = Color(0x8E8AA8)
    static let ground = Color(0xE4EAFC)      // phone ground
    static let sheetSolid = Color(0xFBFAFF)  // full-width sheets and dialogs
    static let periwinkle = Ink.contrast(0x5972C3, high: 0x3F52B0)  // her route, her position, the one primary action
    // The boards' primary gradient (#5F7BD0 to #5468BC) gives white text 4.0:1. One step deeper
    // keeps the look and reaches 5.5:1 to 6.7:1.
    static let primaryTop = Color(0x4A64BD)
    static let primaryBottom = Color(0x4256A8)
    /// Periwinkle fills that carry white text (the due ring, Open SORA, I'm OK in the Island): 5.5:1.
    static let action = Color(0x4A64BD)
    static let bubble = Ink.contrast(0xEEF0FB, high: 0xE2E1EC)
    static let tile = Color(0xEEF0F8)
    static let love = Color(0xE2508A)
    static let placeDisc = Color(0xE3F6EE)
    static let placeInk = Color(0x146B52)   // board #1A8565, deepened for 4.5:1 on its mint disc
    static let washDay = Color(0xEEF0F8, 0.28)

    // Hold for help and the missed check-in ladder: one coral material.
    static let coralWash = Ink.contrast(0xFBE9EC, high: 0xF6C2CB)
    /// Hold for help's edge and ring with Increase Contrast (board 12.2).
    static let holdEdgeHigh = Color(0x861C28)
    static let coralSheet = Color(0xFFF1F4, 0.94)
    static let coral = Color(0xC8384E)
    static let coralInk = Ink.contrast(0xB22E44, high: 0x861C28)
    static let coralDeep = Color(0x8E2236)

    // Midnight
    static let midGround = Color(0x0D1220)
    static let midGlass = Color(0x1A2238, 0.86)
    static let midText = Color(0xF2F4FF)
    static let midMeta = Color(0xAEB4CC)
    static let midAccent = Color(0x8FA2FF)
    static let midRingLabel = Color(0xAFC0FF)
    static let midBubble = Color(0x26304F)
    static let midTile = Color(0x232C47)
    static let midHoldFill = Color(0x5C2A3D)
    static let midHoldInk = Color(0xFFB3BE)
    static let midHoldRing = Color(0xFF9AA8, 0.35)
}

// MARK: - Type

/// Manrope for headings and numbers, DM Sans for everything else. Sizes follow Dynamic Type
/// from the Figma size at the default text size.
enum SoraFont {
    case display, number, title, section, headline, button, body, bodyMedium, meta, ringLabel, watchLabel

    static func register() {
        for name in ["Manrope-SemiBold", "Manrope-Bold", "Manrope-ExtraBold", "DMSans-Regular", "DMSans-Medium", "DMSans-SemiBold", "DMSans-Bold"] {
            guard let url = Bundle.main.url(forResource: name, withExtension: "ttf") else { continue }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }
}

extension Font {
    static func manrope(_ size: CGFloat, extraBold: Bool = false, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom(extraBold ? "Manrope-ExtraBold" : "Manrope-Bold", size: size, relativeTo: style)
    }
    enum DMWeight: String { case regular = "Regular", medium = "Medium", semibold = "SemiBold", bold = "Bold" }
    static func dmSans(_ size: CGFloat, _ weight: DMWeight = .regular, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom("DMSans-" + weight.rawValue, size: size, relativeTo: style)
    }
}

/// One text style from the boards: family, size, line height and tracking.
/// Figma draws each line in a box of its line height with the glyphs centred; SwiftUI uses the
/// font's own (taller) box, so `textStyle` trims or pads the box to the Figma height.
struct TextStyle {
    var manrope: Bool
    var extraBold = false
    var semibold = false
    var weight: Font.DMWeight = .regular
    var size: CGFloat
    var lineHeight: CGFloat
    var tracking: CGFloat
    var relativeTo: Font.TextStyle
    /// Text inside a graphic that scales as a whole (the check-in ring): its size doesn't scale again.
    var fixed = false

    var font: Font {
        let manropeName = extraBold ? "Manrope-ExtraBold" : (semibold ? "Manrope-SemiBold" : "Manrope-Bold")
        if fixed {
            return .custom(manrope ? manropeName : "DMSans-" + weight.rawValue, fixedSize: size)
        }
        return manrope ? .custom(manropeName, size: size, relativeTo: relativeTo) : .dmSans(size, weight, relativeTo: relativeTo)
    }
    /// Line height of the font's own box, as a share of its size (hhea metrics).
    var natural: CGFloat { manrope ? 1.366 : 1.302 }

    static let display = TextStyle(manrope: true, extraBold: true, size: 34, lineHeight: 38, tracking: -0.6, relativeTo: .largeTitle)
    static let number = TextStyle(manrope: true, size: 44, lineHeight: 48, tracking: -1, relativeTo: .largeTitle)
    static let title = TextStyle(manrope: true, size: 24, lineHeight: 30, tracking: -0.3, relativeTo: .title)
    static let section = TextStyle(manrope: true, size: 20, lineHeight: 26, tracking: -0.2, relativeTo: .title3)
    static let button = TextStyle(manrope: true, size: 17, lineHeight: 22, tracking: -0.2, relativeTo: .headline)
    static let pillTitle = TextStyle(manrope: true, size: 15, lineHeight: 20, tracking: -0.1, relativeTo: .subheadline)
    static let islandText = TextStyle(manrope: true, size: 15, lineHeight: 20, tracking: -0.1, relativeTo: .subheadline)
    static let body = TextStyle(manrope: false, size: 16, lineHeight: 22, tracking: 0, relativeTo: .body)
    static let bodyMedium = TextStyle(manrope: false, weight: .medium, size: 16, lineHeight: 22, tracking: 0, relativeTo: .body)
    static let meta = TextStyle(manrope: false, weight: .medium, size: 13, lineHeight: 18, tracking: 0.1, relativeTo: .footnote)
    static let metaTight = TextStyle(manrope: false, weight: .medium, size: 13, lineHeight: 18, tracking: 0, relativeTo: .footnote)
    static let metaRegular = TextStyle(manrope: false, weight: .regular, size: 13, lineHeight: 18, tracking: 0, relativeTo: .footnote)
    static let ringLabel = TextStyle(manrope: false, weight: .semibold, size: 11, lineHeight: 13, tracking: 0.2, relativeTo: .caption2)
    static let ringTime = TextStyle(manrope: true, size: 17, lineHeight: 22, tracking: -0.2, relativeTo: .headline)
    static let watchTitle = TextStyle(manrope: true, size: 17, lineHeight: 20, tracking: -0.2, relativeTo: .headline)
    static let watchLine = TextStyle(manrope: false, weight: .medium, size: 15, lineHeight: 18, tracking: 0, relativeTo: .body)
    static let watchDistance = TextStyle(manrope: true, size: 20, lineHeight: 26, tracking: -0.2, relativeTo: .title3)
    static let watchEmoji = TextStyle(manrope: false, weight: .medium, size: 18, lineHeight: 18, tracking: 0, relativeTo: .body)

    func sized(_ s: CGFloat, _ lh: CGFloat) -> TextStyle { var t = self; t.size = s; t.lineHeight = lh; return t }
    func fixedSized(_ s: CGFloat, _ lh: CGFloat) -> TextStyle { var t = sized(s, lh); t.fixed = true; return t }
}

private struct FigmaLine: ViewModifier {
    @ScaledMetric var size: CGFloat
    var ratio: CGFloat
    var natural: CGFloat

    var fixed: Bool
    var base: CGFloat

    init(_ style: TextStyle) {
        _size = ScaledMetric(wrappedValue: style.size, relativeTo: style.relativeTo)
        ratio = style.lineHeight / style.size
        natural = style.natural
        fixed = style.fixed
        base = style.size
    }

    func body(content: Content) -> some View {
        let gap = (fixed ? base : size) * (ratio - natural)
        content
            .lineSpacing(max(0, gap))
            .padding(.vertical, gap / 2)
    }
}

extension View {
    func textStyle(_ s: TextStyle, _ color: Color) -> some View {
        self.font(s.font)
            .tracking(s.tracking)
            .foregroundStyle(color)
            .modifier(FigmaLine(s))
    }
}

// MARK: - Depth

extension View {
    /// Figma drop shadow: blur radius as drawn in Figma (SwiftUI's radius is about half of it).
    func figmaShadow(_ color: Color, x: CGFloat = 0, y: CGFloat, blur: CGFloat) -> some View {
        self.shadow(color: color, radius: blur / 2, x: x, y: y)
    }

    /// Cards over a tinted ground: 0 1 2 navy 8% and 0 8 24 navy 10%.
    func floatShadow() -> some View {
        self.figmaShadow(Color(0x1B2A5E, 0.08), y: 1, blur: 2)
            .figmaShadow(Color(0x1B2A5E, 0.10), y: 8, blur: 24)
    }

    /// Faces and markers on the map: 0 2 6 #10183F 22%.
    func markerShadow() -> some View {
        self.figmaShadow(Color(0x10183F, 0.22), y: 2, blur: 6)
    }

    /// The lift under the one primary action: 0 8 20 periwinkle 28%.
    func liftShadow() -> some View {
        self.figmaShadow(Color(0x5972C3, 0.28), y: 8, blur: 20)
    }
}

/// How floating chrome is made. `.liquid`, the default, is Apple's Liquid Glass tinted from the
/// kit; `.board` follows the older Figma recipe (white over a 20 pt blur with an edge light), kept
/// for comparisons (launch with `-glass board`).
/// Where a kit control sits (the kit's Surface property). In a sheet or a card, controls have no
/// shadow or backdrop blur: tint, sheen and rim only. Floating controls keep full Liquid Glass.
enum KitSurface { case floating, inSheet }

private struct KitSurfaceKey: EnvironmentKey { static let defaultValue = KitSurface.floating }

extension EnvironmentValues {
    var kitSurface: KitSurface {
        get { self[KitSurfaceKey.self] }
        set { self[KitSurfaceKey.self] = newValue }
    }
}

enum GlassKind {
    case board, liquid
    static var current: GlassKind { UserDefaults.standard.string(forKey: "glass") == "board" ? .board : .liquid }
}

struct Theme: Equatable {
    var midnight: Bool
    static let day = Theme(midnight: false)
    static let night = Theme(midnight: true)

    var text: Color { midnight ? Ink.midText : Ink.navy }
    var body: Color { midnight ? Ink.midMeta : Ink.body }
    /// Meta text sits on glass or tinted grounds, so it takes the body ink (#4A5275) to reach 4.5:1.
    var meta: Color { midnight ? Ink.midMeta : Ink.metaLine }
    var glassFill: Color { midnight ? Color(0x1A2238, 0.72) : Color.white.opacity(0.78) }
    var sheetFill: Color { midnight ? Ink.midGlass : Color.white.opacity(0.82) }
    var bubble: Color { midnight ? Ink.midBubble : Ink.bubble }
    var tile: Color { midnight ? Ink.midTile : .white }
    var tileStroke: Color { midnight ? Color.white.opacity(0.1) : Color(0x1B2A5E, 0.1) }
    var grabber: Color { midnight ? Color.white.opacity(0.2) : Color(0x1B2A5E, 0.2) }
    var hairline: Color { midnight ? Color.white.opacity(0.08) : Color(0x1B2A5E, 0.08) }
    var accent: Color { midnight ? Ink.midAccent : Ink.navy }
}

private struct ThemeKey: EnvironmentKey { static let defaultValue = Theme.day }
extension EnvironmentValues {
    var soraTheme: Theme {
        get { self[ThemeKey.self] }
        set { self[ThemeKey.self] = newValue }
    }
}

/// Glass over the map: white at 78 to 82 %, a 20 pt blur, and a 1 pt edge light
/// (white 70 % along the top, navy 6 % along the bottom). Midnight uses the deep glass.
struct GlassBackground<S: InsettableShape>: ViewModifier {
    var shape: S
    var fill: Color
    var edgeTop: Color = Color.white.opacity(0.7)
    var edgeBottom: Color = Color(0x1B2A5E, 0.06)
    var shadow = true
    /// Controls take interactive glass, which answers a touch; surfaces don't.
    var interactive = false

    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.kitSurface) private var surface
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        let edge = LinearGradient(colors: [edgeTop, edgeBottom], startPoint: .top, endPoint: .bottom)
        Group {
            if contrast == .increased || reduceTransparency {
                // Increase Contrast or Reduce Transparency (board 12.2): a solid surface with a
                // visible edge, nothing of the map showing through.
                content
                    .background {
                        ZStack {
                            shape.fill(scheme == .dark ? Color(0x1A2238) : Color.white)
                            shape.fill(fill)
                            shape.strokeBorder(Ink.contrastEdge, lineWidth: 1)
                        }
                    }
            } else {
            switch GlassKind.current {
            case .board:
                content
                    .background {
                        ZStack {
                            shape.fill(.ultraThinMaterial)
                            shape.fill(fill)
                            shape.strokeBorder(edge, lineWidth: 1)
                        }
                    }
            case .liquid:
                if interactive && surface == .inSheet {
                    // A control in a sheet or card: the tint, a top sheen and the rim, nothing behind.
                    content
                        .background(shape.fill(fill))
                        .overlay(shape.fill(LinearGradient(stops: [.init(color: Color.white.opacity(0.08), location: 0),
                                                                   .init(color: Color.white.opacity(0), location: 0.45)],
                                                           startPoint: .top, endPoint: .bottom)).allowsHitTesting(false))
                        .overlay(shape.strokeBorder(LinearGradient(colors: [Color.white.opacity(0.55), Color.white.opacity(0.08)],
                                                                   startPoint: .top, endPoint: .bottom), lineWidth: 1).allowsHitTesting(false))
                } else {
                    // Liquid Glass draws its own rim light and lift, so no edge or shadow is added.
                    content
                        .glassEffect(interactive ? Glass.regular.tint(fill).interactive() : Glass.regular.tint(fill), in: shape)
                }
            }
            }
        }
        .figmaShadow(shadow && GlassKind.current == .board ? Color(0x1B2A5E, 0.12) : .clear, y: 6, blur: 20)
    }
}

extension View {
    func glass<S: InsettableShape>(_ shape: S, fill: Color, edgeTop: Color = Color.white.opacity(0.7),
                                  edgeBottom: Color = Color(0x1B2A5E, 0.06), shadow: Bool = true,
                                  interactive: Bool = false) -> some View {
        modifier(GlassBackground(shape: shape, fill: fill, edgeTop: edgeTop, edgeBottom: edgeBottom, shadow: shadow,
                                 interactive: interactive))
    }
}

/// A rectangle with its own radius on each corner (the boards use these for bubbles).
struct Corners: InsettableShape {
    var tl: CGFloat, tr: CGFloat, br: CGFloat, bl: CGFloat
    var inset: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        let r = rect.insetBy(dx: inset, dy: inset)
        return Path(roundedRect: r, cornerRadii: RectangleCornerRadii(
            topLeading: max(0, tl - inset), bottomLeading: max(0, bl - inset),
            bottomTrailing: max(0, br - inset), topTrailing: max(0, tr - inset)), style: .continuous)
    }

    func inset(by amount: CGFloat) -> Corners {
        var s = self
        s.inset += amount
        return s
    }
}

/// Top corners 32, bottom corners 39: the inset sheet's shape on iPhone 17 Pro.
struct SheetShape: InsettableShape {
    var top: CGFloat = 32
    var bottom: CGFloat = 39
    var inset: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        let r = rect.insetBy(dx: inset, dy: inset)
        return Path(roundedRect: r, cornerRadii: RectangleCornerRadii(
            topLeading: max(0, top - inset), bottomLeading: max(0, bottom - inset),
            bottomTrailing: max(0, bottom - inset), topTrailing: max(0, top - inset)), style: .continuous)
    }

    func inset(by amount: CGFloat) -> SheetShape {
        var s = self
        s.inset += amount
        return s
    }
}

// MARK: - Icons

/// An icon from the board's drawn family, on its 24 pt grid.
struct Icon: View {
    var name: IconName
    var size: CGFloat = 24
    var color: Color = Ink.navy
    var cut: Color = .white
    var filled = false
    /// Stroke width at this size, as set on the board's instance. Defaults to 1.75 at 24 pt.
    var lineWidth: CGFloat?

    var body: some View {
        let scale = size / 24
        let width = (lineWidth ?? 1.75 * scale) / scale
        ZStack {
            ForEach(Array(name.layers(filled: filled).enumerated()), id: \.offset) { _, layer in
                let tint = layer.cut ? cut : color
                if layer.fill { layer.path.fill(tint) }
                if layer.stroke {
                    layer.path.stroke(tint, style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
                }
            }
        }
        .frame(width: 24, height: 24)
        .scaleEffect(scale)
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}


/// Increase Contrast or Reduce Transparency on a chip or pill drawn with its own fill: a solid
/// surface behind it and the visible 1 pt #8E8AA8 edge (board 12.2).
struct ContrastEdge<S: InsettableShape>: ViewModifier {
    var shape: S
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        if contrast == .increased || reduceTransparency {
            content
                .background(shape.fill(scheme == .dark ? Color(0x1A2238) : Color.white))
                .overlay(shape.strokeBorder(Ink.contrastEdge, lineWidth: 1))
        } else {
            content
        }
    }
}

extension View {
    func contrastEdge<S: InsettableShape>(_ shape: S) -> some View { modifier(ContrastEdge(shape: shape)) }
}
