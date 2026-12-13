import SwiftUI

// MARK: - Home, B1 "Choose tonight"

/// Each mode's look and words on Home: its glyph, its tints, its promise and tools.
struct TonightStyle {
    var name: String
    var glyph: IconName
    /// The selected tile and the main button.
    var gradient: [Color]
    /// The ink of an unselected tile's glyph, and the button's glow.
    var ink: Color
    /// An unselected tile's airy, low-saturation tint.
    var tile: Color
    /// The sky band: deep at the top, fading into the map by 300 pt.
    var sky: [Gradient.Stop]
    /// A light wash over the map in the mode's tint.
    var wash: Color
    var promise: String
    var tools: String

    static func of(_ t: WalkModel.Tonight) -> TonightStyle {
        switch t {
        case .nightwalk:
            return TonightStyle(name: "Nightwalk", glyph: .moon, gradient: [Color(0x5A6FC6), Color(0x4558AB)], ink: Color(0x4D61B4),
                                tile: Color(0xF1F3FB),
                                sky: sky(0x222B78, 0x3A43A2, 0x8478CF), wash: Color(0xEEF0F8, 0),
                                promise: "Company on the walk home", tools: "Check-ins · Open places · Hold for help")
        case .nightOut:
            return TonightStyle(name: "Night out", glyph: .glass, gradient: [Color(0xB4477F), Color(0x963667)], ink: Color(0xB0457E),
                                tile: Color(0xFAF1F5),
                                sky: sky(0x4E1A5C, 0x8E3C86, 0xE79BC2), wash: Color(0xF6E4EE, 0.14),
                                promise: "Lia knows who you're with", tools: "Who you're with · Call me away · Ride home")
        case .commute:
            return TonightStyle(name: "Commute", glyph: .train, gradient: [Color(0x24806F), Color(0x1B6A5D)], ink: Color(0x1F7A6B),
                                tile: Color(0xEEF6F3),
                                sky: sky(0x0F4652, 0x1F7468, 0x7FCFB9), wash: Color(0xE2F2EC, 0.14),
                                promise: "Quiet on the ride, company on foot",
                                tools: "Quiet mode · Your usual way, saved on this phone · Last-shared time if signal drops")
        case .traveling:
            return TonightStyle(name: "Traveling", glyph: .suitcase, gradient: [Color(0x7559C4), Color(0x5E45A8)], ink: Color(0x6A4FB8),
                                tile: Color(0xF3F0FA),
                                sky: sky(0x33236F, 0x5C46A8, 0xB9A4EE), wash: Color(0xECE6F8, 0.14),
                                promise: "Local help, wherever you are", tools: "Local numbers · Help phrase · Time zones for your circle")
        }
    }

    /// Midnight's sky: deep blue, never black.
    static let midnightSky: [Gradient.Stop] = [
        .init(color: Color(0x070B22, 0.98), location: 0), .init(color: Color(0x0E1540, 0.92), location: 0.5),
        .init(color: Color(0x1B2360, 0.45), location: 0.8), .init(color: Color(0x1B2360, 0), location: 1),
    ]

    private static func sky(_ top: UInt32, _ mid: UInt32, _ low: UInt32) -> [Gradient.Stop] {
        [.init(color: Color(top, 0.97), location: 0), .init(color: Color(mid, 0.90), location: 0.5),
         .init(color: Color(low, 0.42), location: 0.78), .init(color: Color(low, 0), location: 1)]
    }
}

private extension TextStyle {
    static let b1Mode = TextStyle(manrope: true, size: 17, lineHeight: 22, tracking: 0, relativeTo: .headline)
    static let b1Offer = TextStyle(manrope: true, extraBold: true, size: 28, lineHeight: 34, tracking: -0.6, relativeTo: .largeTitle)
    static let b1Pill = TextStyle(manrope: false, weight: .medium, size: 13, lineHeight: 18, tracking: 0, relativeTo: .footnote)
    static let b1StripTitle = TextStyle(manrope: true, size: 15, lineHeight: 20, tracking: 0, relativeTo: .subheadline)
    static let b1StripName = TextStyle(manrope: false, weight: .semibold, size: 13, lineHeight: 18, tracking: 0, relativeTo: .footnote)
    static let b1SheetTitle = TextStyle(manrope: true, size: 20, lineHeight: 26, tracking: 0, relativeTo: .title3)
    static let b1From = TextStyle(manrope: false, weight: .medium, size: 13, lineHeight: 18, tracking: 0, relativeTo: .footnote)
    static let b1NewMode = TextStyle(manrope: false, weight: .semibold, size: 14, lineHeight: 20, tracking: 0, relativeTo: .subheadline)
    static let b1Tile = TextStyle(manrope: true, size: 16, lineHeight: 21, tracking: 0, relativeTo: .body)
    static let b1Promise = TextStyle(manrope: true, semibold: true, size: 16, lineHeight: 21, tracking: 0, relativeTo: .body)
    static let b1Tools = TextStyle(manrope: false, weight: .medium, size: 13, lineHeight: 18, tracking: 0, relativeTo: .footnote)
    static let b1Button = TextStyle(manrope: true, size: 17, lineHeight: 22, tracking: 0, relativeTo: .headline)
}

/// Home is the walk's own map: tonight's sky and the offer at the top, how sharing works right
/// under it, and a sheet with all four modes and one button. One tap starts the walk in place.
struct HomeB1Overlay: View {
    /// The offer fades as she starts and the sheet goes down as the walk sheet comes up; the sky
    /// stays until the map eases into the walking zoom.
    enum Part { case sky, header, sheet }

    @Bindable var model: WalkModel
    var part: Part
    /// The header's bottom edge (with Ana's strip) and the sheet's top edge, for the map's clear band.
    var onHeaderBottom: (CGFloat) -> Void = { _ in }
    var onSheetTop: (CGFloat) -> Void = { _ in }
    @Environment(\.dynamicTypeSize) private var typeSize

    private var style: TonightStyle { .of(model.tonight) }
    private var midnight: Bool { model.theme.midnight }
    private var names: String { model.circleNames(for: model.tonightCircle) }

    var body: some View {
        ZStack(alignment: .top) {
            switch part {
            case .sky:
                // The mode's light wash over the map, under the sky.
                Rectangle().fill(style.wash)
                    .frame(width: 402, height: 874)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                LinearGradient(stops: midnight ? TonightStyle.midnightSky : style.sky, startPoint: .top, endPoint: .bottom)
                    .frame(width: 402, height: 300)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            case .header:
                header
            case .sheet:
                // Above the start button and the tab bar (the accessory's top is 722).
                VStack(spacing: 0) {
                    Spacer(minLength: 0)
                    sheet
                }
                .padding(.bottom, 160)
                .frame(width: 402, height: 874)
            }
        }
        .frame(width: 402, height: 874, alignment: .top)
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 0.35), value: model.tonight)
        .animation(.easeInOut(duration: 0.35), value: model.anaStrip)
    }

    // MARK: Top

    private var header: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                HStack(spacing: 6) {
                    Icon(name: style.glyph, size: 20, color: .white, filled: true, lineWidth: 1.5)
                    Text(style.name).textStyle(.b1Mode, .white)
                }
                .padding(.top, 7)
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Tonight's mode: \(style.name)")
                Spacer(minLength: 0)
                Button { model.takeOver(); model.onYou?() } label: {
                    Face(name: "mei", size: 34, ring: 2.5)
                        .frame(width: 44, height: 44)
                        .contentShape(Circle())
                }
                .buttonStyle(Pressable())
                .accessibilityLabel("You")
                .accessibilityHint("Opens your settings.")
                .padding(.trailing, -3)
            }
            .padding(.top, 53)
            Button { model.takeOver(); model.onCircle?() } label: {
                HStack(alignment: .lastTextBaseline, spacing: 6) {
                    Text(offer).textStyle(.b1Offer, .white)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    Icon(name: .chevron, size: 20, color: .white, lineWidth: 2)
                        .opacity(0.85)
                        .alignmentGuide(.lastTextBaseline) { d in d[.bottom] - 1 }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(Pressable())
            .accessibilityLabel(offer.replacingOccurrences(of: "\n", with: " "))
            .accessibilityHint("Opens Your circle.")
            .padding(.top, 1)
            pill.padding(.top, 10)
            strip.padding(.top, 8)
        }
        .padding(.horizontal, 24)
        .frame(width: 402, alignment: .leading)
        .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).maxY } action: { onHeaderBottom($0) }
    }

    private var offer: String {
        if model.b1Back { return "\(names) can\nwalk with you" }
        switch model.tonight {
        case .nightwalk: return "\(names) can\nwalk you home"
        case .nightOut, .commute: return "\(names) can walk\nyou home"
        case .traveling: return "\(names) can walk you\nto your hotel"
        }
    }

    private var pill: some View {
        HStack(spacing: 6) {
            Icon(name: .lock, size: 14, color: .white, lineWidth: 1.4)
            Text("Only you start sharing · it ends at your door").textStyle(.b1Pill, .white)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.leading, 12).padding(.trailing, 16).padding(.vertical, 7)
        .frame(minHeight: 32)
        .background(B1Glass(radius: 16))
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var strip: some View {
        switch model.anaStrip {
        case .none:
            EmptyView()
        case .walking:
            // B1 · 5: only while Ana walks, and only until she's home.
            Button { model.takeOver(); model.onAna?() } label: {
                HStack(spacing: 9) {
                    Face(name: "ana-close", size: 32, ring: 2.5)
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Ana is walking home").textStyle(.b1StripTitle, .white)
                        Text("You can see her until she's home").textStyle(.b1Pill, Color(0xD9DDF5))
                    }
                    Spacer(minLength: 0)
                    Text("6 min").textStyle(.b1StripTitle, .white)
                }
                .padding(.leading, 10).padding(.trailing, 14).padding(.vertical, 7)
                .frame(minHeight: 52)
                .background(B1Glass(radius: 18))
                .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            .buttonStyle(Pressable())
            .accessibilityElement(children: .combine)
            .accessibilityHint("Opens Ana's walk.")
            .transition(.opacity)
        case .almostHome:
            // B1 · 7: back on Home, Ana's small strip with Open walk.
            Button { model.takeOver(); model.onAna?() } label: {
                HStack(spacing: 7) {
                    Face(name: "ana-close", size: 26, ring: 2)
                    Text("Ana").textStyle(.b1StripName, .white)
                    Text("Walking home · 2 min").textStyle(.b1Pill, Color(0xD9DDF5))
                    Spacer(minLength: 0)
                    Text("Open walk").textStyle(.b1StripName, Color(0xC9D2FF))
                }
                .padding(.leading, 7).padding(.trailing, 16)
                .frame(minHeight: 40)
                .background(B1Glass(radius: 20))
                .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
            .buttonStyle(Pressable())
            .accessibilityElement(children: .combine)
            .accessibilityHint("Opens Ana's walk.")
            .transition(.opacity)
        }
    }

    // MARK: Sheet

    private var sheet: some View {
        VStack(spacing: 0) {
            Capsule().fill(midnight ? Color.white.opacity(0.30) : Color(0xC9CEE3)).frame(width: 36, height: 5)
                .padding(.top, 10)
                .accessibilityHidden(true)
            Group {
                if typeSize.isAccessibilitySize {
                    ScrollView { sheetBody }.frame(maxHeight: 520)
                } else {
                    sheetBody
                }
            }
        }
        .frame(width: 402)
        .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minY } action: { onSheetTop($0) }
        .background {
            let shape = Corners(tl: 32, tr: 32, br: 55, bl: 55)
            if midnight {
                shape.fill(Color(0x141A3C, 0.97))
                    .overlay(shape.stroke(LinearGradient(colors: [Color.white.opacity(0.22), Color.white.opacity(0.04)],
                                                         startPoint: .top, endPoint: .bottom), lineWidth: 1))
                    .figmaShadow(Color(0x1B2A5E, 0.40), y: -8, blur: 32)
            } else {
                shape.fill(Color(0xFBFAFF)).figmaShadow(Color(0x1B2A5E, 0.10), y: -8, blur: 32)
            }
        }
    }

    private var sheetBody: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(model.b1Back ? "Next walk" : "Tonight").textStyle(.b1SheetTitle, midnight ? .white : Ink.navy)
                        .accessibilityAddTraits(.isHeader)
                    Text(model.b1Back ? "From home" : "From \(fromPlace)")
                        .textStyle(.b1From, midnight ? Color.white.opacity(0.72) : Ink.body)
                }
                Spacer(minLength: 0)
                Button { model.showNewMode(true) } label: {
                    Text("+ New mode").textStyle(.b1NewMode, midnight ? Color(0xC9D2FF) : Color(0x4558BF))
                        .padding(.horizontal, 14)
                        .frame(minHeight: 32)
                        .background(Capsule().fill(midnight ? Color.white.opacity(0.10) : Color(0xEEF0FA)))
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(Pressable())
                .padding(.top, -6)
                .accessibilityHint("Opens Modes, to make a new one.")
            }
            .padding(.top, 3)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 10) {
                ForEach(WalkModel.Tonight.allCases, id: \.self) { t in tile(t) }
            }
            .padding(.top, 10)
            VStack(alignment: .leading, spacing: 5) {
                Text(style.promise).textStyle(.b1Promise, midnight ? .white : Ink.navy)
                Text(style.tools).textStyle(.b1Tools, midnight ? Color.white.opacity(0.72) : Ink.body)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 16).padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(midnight ? Color.white.opacity(0.07) : Color(0xF1F3FB)))
            .padding(.top, 10)
            .accessibilityElement(children: .combine)
            .id(model.tonight)
            .transition(.opacity)
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 24)
    }

    private var fromPlace: String {
        switch Route.walk {
        case .nightwalk: return "72 St"
        case .dating: return "Broadway"
        case .commute: return "W 74 St stop"
        case .tokyo: return "the station"
        }
    }

    private func tile(_ t: WalkModel.Tonight) -> some View {
        let s = TonightStyle.of(t)
        let on = model.tonight == t
        return Button { model.chooseTonight(t) } label: {
            HStack(spacing: 10) {
                Circle().fill(on ? Color.white.opacity(0.22) : s.ink.opacity(midnight ? 0.28 : 0.10)).frame(width: 30, height: 30)
                    .overlay(Icon(name: s.glyph, size: 16, color: on ? .white : (midnight ? .white : s.ink), filled: true, lineWidth: 1.17))
                Text(s.name).textStyle(.b1Tile, on || midnight ? .white : Ink.navy)
                    .lineLimit(1).minimumScaleFactor(0.8)
                Spacer(minLength: 0)
                if on {
                    Circle().fill(.white).frame(width: 20, height: 20)
                        .overlay(Icon(name: .check, size: 14, color: s.gradient[1], lineWidth: 1.8))
                        .transition(.scale(scale: 0.6).combined(with: .opacity))
                }
            }
            .padding(.leading, 12).padding(.trailing, 12)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background {
                let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
                if on {
                    shape.fill(LinearGradient(colors: s.gradient, startPoint: .leading, endPoint: .trailing))
                } else if midnight {
                    shape.fill(Color.white.opacity(0.06)).overlay(shape.strokeBorder(Color.white.opacity(0.10), lineWidth: 1))
                } else {
                    shape.fill(s.tile).overlay(shape.strokeBorder(Color(0x1B2A5E, 0.06), lineWidth: 1))
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(Pressable())
        .accessibilityLabel(s.name)
        .accessibilityAddTraits(on ? [.isSelected] : [])
        .accessibilityHint(on ? "" : "Re-tints Home for \(s.name).")
    }

    private var startButton: some View {
        let label: String = {
            if model.b1Back { return "Walk with \(names)" }
            return model.tonight == .traveling ? "Walk to hotel with \(names)" : "Walk home with \(names)"
        }()
        return Button {
            if model.b1Back {
                // Back on Home, the prototype starts tonight's walk again from its start.
                model.restartTonight()
                PrototypeNote.show("Starting tonight's walk again from \(fromPlace)")
            } else {
                model.startFromHome()
            }
        } label: {
            HStack(spacing: 4) {
                ForEach(model.tonightCircle, id: \.self) { who in
                    Face(name: who, size: 30, ring: 2.5)
                }
                Text(label).textStyle(.b1Button, .white)
                    .lineLimit(1).minimumScaleFactor(0.8)
                    .padding(.leading, 8)
                Spacer(minLength: 0)
            }
            .padding(.leading, 12).padding(.trailing, 16)
            .frame(maxWidth: .infinity, minHeight: 58)
            .background(Capsule().fill(LinearGradient(colors: style.gradient, startPoint: .leading, endPoint: .trailing)))
            .figmaShadow(style.ink.opacity(0.30), y: 8, blur: 20)
            .contentShape(Capsule())
        }
        .buttonStyle(Pressable())
        .accessibilityLabel(label)
        .accessibilityHint("Starts sharing now, until you're home.")
    }
}

/// The translucent glass under Home's pill and strips.
private struct B1Glass: View {
    var radius: CGFloat
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        shape.fill(.ultraThinMaterial)
            .overlay(shape.fill(Color(0x141A3C, 0.62)))
            .overlay(shape.strokeBorder(LinearGradient(colors: [Color.white.opacity(0.22), Color.white.opacity(0.04)],
                                                       startPoint: .top, endPoint: .bottom), lineWidth: 1))
            .environment(\.colorScheme, .dark)
    }
}
