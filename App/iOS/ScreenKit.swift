import SwiftUI

// MARK: - Pieces shared by the tab screens (Protect, Circle, You) and their pushed screens

/// Day and Midnight inks for the tab pages (19.1, 19.2, 11.7). Midnight is the same page on the deep
/// ground, with see-through cards.
struct TabPalette {
    var midnight: Bool
    var text: Color { midnight ? .white : Ink.navy }
    var secondary: Color { midnight ? Color.white.opacity(0.82) : Ink.body }
    var link: Color { midnight ? Color(0xC9D2FF) : Color(0x4558BF) }
    var chevron: Color { midnight ? Color.white.opacity(0.72) : Ink.meta }
    var rule: Color { midnight ? Color.white.opacity(0.10) : Color(0x1B2A5E, 0.08) }
    /// The periwinkle disc behind a glyph, and the glyph.
    var discBlue: Color { midnight ? Color(0x8FA2FF, 0.20) : Color(0x5972C3, 0.12) }
    var discCoral: Color { midnight ? Color(0xFF8FA3, 0.20) : Color(0xFBE9EC) }
    var coralGlyph: Color { midnight ? Color(0xFFB3C0) : Ink.coralInk }
    var segmentTrack: Color { midnight ? Color.white.opacity(0.08) : Color(0x112E63, 0.06) }
    var segmentOn: Color { midnight ? Color.white.opacity(0.20) : .white }
    /// The fixed band under the status bar.
    var topBar: Color { midnight ? Color(0x0F1430, 0.96) : Color(0xE6DEFC, 0.96) }
    /// The ground the page fades into above the tab bar.
    var scrollEdge: Color { midnight ? Color(0x0D1220) : Color(0xDFE7FF) }
    var theme: Theme { midnight ? .night : .day }
}

extension TextStyle {
    /// The tab's large title: Manrope ExtraBold 34/40.
    static let tabTitle = TextStyle(manrope: true, extraBold: true, size: 34, lineHeight: 40, tracking: 0, relativeTo: .largeTitle)
    /// A pushed screen's title: Manrope Bold 28/34.
    static let pushedTitle = TextStyle(manrope: true, size: 28, lineHeight: 34, tracking: 0, relativeTo: .title)
    /// Card titles: Manrope SemiBold 17/24 (17/22 on tiles).
    static let cardTitle = TextStyle(manrope: true, semibold: true, size: 17, lineHeight: 24, tracking: 0, relativeTo: .headline)
    static let tileTitle = TextStyle(manrope: true, semibold: true, size: 17, lineHeight: 22, tracking: 0, relativeTo: .headline)
    static let smallHeading = TextStyle(manrope: true, semibold: true, size: 15, lineHeight: 20, tracking: 0, relativeTo: .subheadline)
    static let cardLine = TextStyle(manrope: false, size: 15, lineHeight: 20, tracking: 0, relativeTo: .subheadline)
    static let cardLineStrong = TextStyle(manrope: false, weight: .semibold, size: 15, lineHeight: 20, tracking: 0, relativeTo: .subheadline)
    static let cardSmall = TextStyle(manrope: false, size: 13, lineHeight: 18, tracking: 0, relativeTo: .footnote)
    static let rowTitle = TextStyle(manrope: false, weight: .medium, size: 17, lineHeight: 22, tracking: 0, relativeTo: .body)
    static let bigNumber = TextStyle(manrope: true, extraBold: true, size: 28, lineHeight: 34, tracking: 0, relativeTo: .title)
    static let segment = TextStyle(manrope: false, weight: .medium, size: 15, lineHeight: 20, tracking: 0, relativeTo: .subheadline)
    static let segmentOn = TextStyle(manrope: false, weight: .semibold, size: 15, lineHeight: 20, tracking: 0, relativeTo: .subheadline)
}

/// A solid content card: white 90 % with the float shadow by day, white 8 % with an edge light at night.
struct TabCard: ViewModifier {
    var midnight: Bool
    var radius: CGFloat = 24

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            .background {
                if midnight {
                    shape.fill(Color.white.opacity(0.08))
                        .overlay(shape.strokeBorder(LinearGradient(colors: [Color.white.opacity(0.22), Color.white.opacity(0.04)],
                                                                   startPoint: .top, endPoint: .bottom), lineWidth: 1))
                } else {
                    shape.fill(Color.white.opacity(0.9)).floatShadow()
                }
            }
            .contentShape(shape)
            .contrastEdge(shape)
    }
}

extension View {
    func tabCard(_ midnight: Bool, radius: CGFloat = 24) -> some View { modifier(TabCard(midnight: midnight, radius: radius)) }
}

/// The page's ground: Home's lavender by day, the deep ground at Midnight.
struct TabGround: View {
    var midnight: Bool
    var body: some View {
        if midnight { DeepGlassGround(mode: .midnight) } else { HomeGround() }
    }
}

/// A tinted 40 pt (or 44 pt) disc with one of the board's glyphs.
struct GlyphDisc: View {
    var icon: IconName
    var fill: Color
    var ink: Color
    var size: CGFloat = 40
    var glyph: CGFloat = 20

    var body: some View {
        Circle().fill(fill).frame(width: size, height: size)
            .overlay(Icon(name: icon, size: glyph, color: ink, lineWidth: 1.5))
            .accessibilityHidden(true)
    }
}

/// The kit's round Back button: a 44 pt glass circle at the top left, 16 pt in and 56 pt down.
struct GlassBackButton: View {
    var midnight: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Icon(name: .chevron, size: 24, color: midnight ? .white : Ink.navy, lineWidth: 2)
                .rotationEffect(.degrees(180))
                .frame(width: 44, height: 44)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.tint(midnight ? Color(0x2A3354, 0.9) : Color.white.opacity(0.78)).interactive(), in: Circle())
        .accessibilityLabel("Back")
    }
}

/// The boards' segmented control: a 44 pt track and a white 40 pt thumb on the chosen one.
struct BoardSegments<Value: Hashable>: View {
    var options: [(Value, String)]
    @Binding var selection: Value
    var midnight: Bool
    var onTouch: () -> Void = {}

    var body: some View {
        let p = TabPalette(midnight: midnight)
        HStack(spacing: 0) {
            ForEach(Array(options.enumerated()), id: \.offset) { _, option in
                let on = option.0 == selection
                Button {
                    onTouch()
                    withAnimation(.easeOut(duration: 0.2)) { selection = option.0 }
                } label: {
                    Text(option.1).textStyle(on ? .segmentOn : .segment, on ? p.text : p.secondary)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .background {
                            if on {
                                RoundedRectangle(cornerRadius: 20, style: .continuous).fill(p.segmentOn)
                                    .figmaShadow(midnight ? .clear : Color(0x0B0D2E, 0.12), y: 2, blur: 6)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? [.isSelected] : [])
            }
        }
        .padding(2)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(p.segmentTrack))
    }
}

/// A sheet over a dimmed screen, presented in a full-screen cover so it also covers the tab bar.
/// The cover itself appears without animation; the dim fades and the sheet rises here.
struct SheetCover<Content: View>: View {
    var up: Bool
    var onDim: () -> Void
    @ViewBuilder var content: Content

    var body: some View {
        ZStack(alignment: .bottom) {
            Color(0x1B2A5E, 0.30).opacity(up ? 1 : 0).ignoresSafeArea()
                .onTapGesture(perform: onDim)
                .accessibilityHidden(true)
            if up {
                content.transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .ignoresSafeArea()
        .presentationBackground(.clear)
    }
}

/// Presents a cover or takes it down without the system's slide (the sheets animate themselves).
@MainActor func instantly(_ body: () -> Void) {
    var t = Transaction()
    t.disablesAnimations = true
    withTransaction(t, body)
}

/// A control inside a sheet or a card (kit Surface = In sheet): the kit's tint, its top sheen and a
/// 1 pt rim, with no shadow and no backdrop blur. Floating controls keep full Liquid Glass.
struct InSheetGlass<S: InsettableShape>: ViewModifier {
    var shape: S
    var fill: Color

    func body(content: Content) -> some View {
        content
            .background {
                ZStack {
                    shape.fill(fill)
                    shape.fill(LinearGradient(stops: [.init(color: Color.white.opacity(0.08), location: 0),
                                                      .init(color: Color.white.opacity(0), location: 0.45)],
                                              startPoint: .top, endPoint: .bottom))
                    shape.strokeBorder(LinearGradient(colors: [Color.white.opacity(0.55), Color.white.opacity(0.08)],
                                                      startPoint: .top, endPoint: .bottom), lineWidth: 1)
                }
            }
            .contrastEdge(shape)
    }
}

extension View {
    func inSheetGlass<S: InsettableShape>(_ shape: S, fill: Color) -> some View { modifier(InSheetGlass(shape: shape, fill: fill)) }
}
