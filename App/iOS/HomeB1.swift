import SwiftUI

// MARK: - Home, B1 "Choose tonight" (page 5.4, 814:5203 and the full scroll 898:14996)

/// Each mode's look and words on Home: its glyph, its tints, its tools.
struct TonightStyle {
    var name: String
    var glyph: IconName
    /// The selected tile: the mode's full gradient.
    var gradient: [Color]
    /// The ink of an unselected tile's glyph, and of its tags.
    var ink: Color
    /// An unselected tile's airy, low-saturation tint.
    var tile: Color
    /// The tags under the tiles: fill and ink.
    var tag: Color
    /// P1's mode row behind its tags.
    var row: Color
    /// The sky band: the top colour, then the mode's own, fading into the map by 210 pt.
    var skyTop: Color
    var skyMid: Color
    var tools: [String]

    static func of(_ t: WalkModel.Tonight) -> TonightStyle {
        switch t {
        case .nightwalk:
            return TonightStyle(name: "Nightwalk", glyph: .moon, gradient: [Color(0x5A6FC6), Color(0x4558AB)], ink: Color(0x4D61B4),
                                tile: Color(0xF1F3FB), tag: Color(0xECEFFF), row: Color(0xECEFFF),
                                skyTop: Color(0x222B78), skyMid: Color(0x3A43A2),
                                tools: ["Check-ins", "Open places", "Hold for help"])
        case .nightOut:
            return TonightStyle(name: "Night out", glyph: .glass, gradient: [Color(0xB4477F), Color(0x963667)], ink: Color(0xB0457E),
                                tile: Color(0xFAF1F5), tag: Color(0xFCEAF2), row: Color(0xFCEAF2),
                                skyTop: Color(0x4E1A5C), skyMid: Color(0x8E3C86),
                                tools: ["Who you're with", "Call me away", "Ride home"])
        case .commute:
            return TonightStyle(name: "Commute", glyph: .train, gradient: [Color(0x24806F), Color(0x1B6A5D)], ink: Color(0x1F7A6B),
                                tile: Color(0xEEF6F3), tag: Color(0xE4F5EF), row: Color(0xE4F5EF),
                                skyTop: Color(0x0F4652), skyMid: Color(0x1F7468),
                                tools: ["Quiet mode", "Usual way", "Last-shared time"])
        case .traveling:
            return TonightStyle(name: "Traveling", glyph: .suitcase, gradient: [Color(0x7559C4), Color(0x5E45A8)], ink: Color(0x6A4FB8),
                                tile: Color(0xF3F0FA), tag: Color(0xEFEAFD), row: Color(0xEFEAFD),
                                skyTop: Color(0x33236F), skyMid: Color(0x5C46A8),
                                tools: ["Local numbers", "Help phrase", "Time zones"])
        }
    }

    /// The sky: deep at the top, the mode's colour through the headline, gone by 210 pt.
    func sky(midnight: Bool) -> [Gradient.Stop] {
        let top = midnight ? Color(0x070B22) : skyTop, mid = midnight ? Color(0x0E1540) : skyMid
        return [.init(color: top, location: 0), .init(color: mid.opacity(0.97), location: 0.45),
                .init(color: mid.opacity(0.90), location: 0.76), .init(color: mid.opacity(0), location: 1)]
    }

    func scrim(midnight: Bool) -> Color { midnight ? Color(0x0E1540) : skyMid }
}

private extension TextStyle {
    static let b1Offer = TextStyle(manrope: true, extraBold: true, size: 34, lineHeight: 40, tracking: -0.8, relativeTo: .largeTitle)
    static let b1SheetTitle = TextStyle(manrope: true, size: 22, lineHeight: 28, tracking: 0, relativeTo: .title2)
    static let b1From = TextStyle(manrope: false, weight: .medium, size: 15, lineHeight: 20, tracking: 0, relativeTo: .subheadline)
    static let b1NewMode = TextStyle(manrope: false, weight: .semibold, size: 15, lineHeight: 20, tracking: 0, relativeTo: .subheadline)
    static let b1Tile = TextStyle(manrope: false, weight: .semibold, size: 15, lineHeight: 20, tracking: 0, relativeTo: .subheadline)
    static let b1Tag = TextStyle(manrope: false, weight: .medium, size: 13, lineHeight: 16, tracking: 0, relativeTo: .footnote)
    static let b1Section = TextStyle(manrope: true, size: 20, lineHeight: 24, tracking: 0, relativeTo: .title3)
    static let b1Link = TextStyle(manrope: false, weight: .semibold, size: 15, lineHeight: 20, tracking: 0, relativeTo: .subheadline)
    static let b1Name = TextStyle(manrope: false, weight: .semibold, size: 17, lineHeight: 22, tracking: 0, relativeTo: .headline)
    static let b1Time = TextStyle(manrope: false, weight: .medium, size: 13, lineHeight: 16, tracking: 0, relativeTo: .footnote)
    static let b1Status = TextStyle(manrope: false, weight: .semibold, size: 15, lineHeight: 20, tracking: 0, relativeTo: .subheadline)
    static let b1Sub = TextStyle(manrope: false, weight: .medium, size: 15, lineHeight: 20, tracking: 0, relativeTo: .subheadline)
    static let b1RowTitle = TextStyle(manrope: true, size: 17, lineHeight: 22, tracking: 0, relativeTo: .headline)
}

/// Home is the walk's own map: tonight's sky and the offer under her Sora wordmark, then a sheet
/// with the four modes and their tools, her people and the last day's walks. The start rides above
/// the tab bar; one tap starts the walk in place.
struct HomeB1Overlay: View {
    /// The sky and the header (wordmark, face, offer, Ana's walk) fade as she starts; the sheet goes
    /// down as the walk sheet comes up. The sheet scrolls over the header; the header's buttons ride
    /// in the scroll as clear targets pinned where the header is drawn.
    enum Part { case sky, header, sheet }

    @Bindable var model: WalkModel
    var part: Part
    /// The header's bottom edge (with Ana's walk) and the sheet's top edge, for the map's clear band.
    var onHeaderBottom: (CGFloat) -> Void = { _ in }
    var onSheetTop: (CGFloat) -> Void = { _ in }
    @State private var scrolled: CGFloat = 0
    @State private var position = ScrollPosition()

    private var style: TonightStyle { .of(model.tonight) }
    private var midnight: Bool { model.theme.midnight }
    private var names: String { model.circleNames(for: model.tonightCircle) }
    /// Where the sheet starts, unscrolled (437 on the boards); Ana's walk pushes nothing down.
    private let sheetTop: CGFloat = 437

    var body: some View {
        ZStack(alignment: .top) {
            switch part {
            case .sky: sky
            case .header: header.allowsHitTesting(false)
            case .sheet: sheetScroll
            }
        }
        .frame(width: 402, height: 874, alignment: .top)
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 0.35), value: model.tonight)
        .animation(.easeInOut(duration: 0.35), value: model.anaStrip)
    }

    // MARK: Sky

    private var sky: some View {
        ZStack(alignment: .top) {
            // The map fades out under the tab bar.
            LinearGradient(stops: [.init(color: fade.opacity(0), location: 0), .init(color: fade, location: 0.35),
                                   .init(color: fade, location: 1)], startPoint: .top, endPoint: .bottom)
                .frame(width: 402, height: 314)
                .offset(y: 560)
            LinearGradient(stops: style.sky(midnight: midnight), startPoint: .top, endPoint: .bottom)
                .frame(width: 402, height: 210)
            // A soft, local scrim behind the headline.
            Rectangle()
                .fill(EllipticalGradient(stops: [.init(color: style.scrim(midnight: midnight).opacity(0.72), location: 0),
                                                 .init(color: style.scrim(midnight: midnight).opacity(0.42), location: 0.55),
                                                 .init(color: style.scrim(midnight: midnight).opacity(0), location: 1)],
                                         center: .center, startRadiusFraction: 0, endRadiusFraction: 0.5))
                .frame(width: 560, height: 200)
                .offset(x: -90 + 280 - 201, y: 52)
        }
        .frame(width: 402, height: 874, alignment: .top)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var fade: Color { midnight ? Color(0x0D1220) : Color(0xE6E9F3) }

    // MARK: Header

    private var offer: String {
        model.b1Back ? "\(names) can\nwalk with you" : "\(names) can\nwalk you home"
    }

    private var header: some View {
        ZStack(alignment: .topLeading) {
            Image("wordmark").resizable().renderingMode(.template).scaledToFit()
                .foregroundStyle(.white)
                .frame(width: 73, height: 38, alignment: .leading)
                .offset(x: 24, y: 59)
                .accessibilityLabel("Sora")
            Face(name: "mei", size: 39, ring: 2.5)
                .offset(x: 334, y: 56)
            HStack(alignment: .lastTextBaseline, spacing: 8) {
                Text(offer).textStyle(.b1Offer, .white)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Icon(name: .chevron, size: 20, color: .white, lineWidth: 1.6)
                    .opacity(0.85)
                    .alignmentGuide(.lastTextBaseline) { d in d[.bottom] - 4 }
            }
            .frame(width: 354, alignment: .leading)
            .offset(x: 24, y: 108)
            if model.anaStrip != .none {
                anaStrip.offset(x: 24, y: 204).transition(.opacity)
            }
        }
        .frame(width: 402, height: 874, alignment: .topLeading)
        .onChange(of: model.anaStrip, initial: true) { _, strip in onHeaderBottom(strip != .none ? 260 : 188) }
    }

    /// B1 5 and 7: Ana's walk, while she walks.
    private var anaStrip: some View {
        HStack(spacing: 12) {
            Face(name: "ana-close", size: 36, ring: 2)
            VStack(alignment: .leading, spacing: 0) {
                Text("Ana is walking home").textStyle(.b1Name, Ink.navy)
                Text(model.anaStrip == .almostHome ? "Home in 2 min" : "Home in 6 min").textStyle(.b1Sub, Ink.body)
            }
            Spacer(minLength: 0)
            Icon(name: .chevron, size: 16, color: Color(0x6B7290), lineWidth: 1.17)
        }
        .padding(.leading, 8).padding(.trailing, 16)
        .frame(width: 354, height: 56)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color.white))
        .figmaShadow(Color(0x0B0D2E, 0.12), y: 4, blur: 12)
        .accessibilityElement(children: .combine)
    }

    // MARK: The scrolling sheet

    private var sheetScroll: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 0) {
                // The header's buttons, pinned where the header is drawn while the sheet scrolls.
                headerTargets
                    .frame(width: 402, height: sheetTop, alignment: .topLeading)
                    .offset(y: max(0, scrolled))
                sheetCard
                    .padding(.horizontal, 16)
                // Room for the start and the tab bar under the last card.
                Color.clear.frame(height: 172)
            }
        }
        .scrollPosition($position)
        // Pulled up (B1 9), tonight's sky runs on under the sheet in place of the map.
        .background(alignment: .top) {
            LinearGradient(colors: [style.skyMid.opacity(0.90), midnight ? Color(0x0D1220) : Color(0x6A78C4)],
                           startPoint: .top, endPoint: .bottom)
                .frame(width: 402, height: 674)
                .offset(y: 200)
                .opacity(pulledUp ? 1 : 0)
                .animation(.easeInOut(duration: 0.3), value: pulledUp)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y + $0.contentInsets.top } action: { _, y in
            scrolled = y
        }
        .onChange(of: model.homeScrollTarget) { _, y in
            guard let y else { return }
            withAnimation(.easeInOut(duration: 0.5)) { position.scrollTo(y: y) }
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(width: 402, height: 874)
        // At rest the sheet ends above the start (714, its corners rounded); once she pulls it up,
        // it runs on under the shrunken tab bar.
        .mask(alignment: .top) {
            let bottom: CGFloat = scrolled > 8 ? 874 : sheetTop + 277
            VStack(spacing: 0) {
                Rectangle().frame(width: 402, height: bottom - 32)
                UnevenRoundedRectangle(bottomLeadingRadius: 32, bottomTrailingRadius: 32, style: .continuous)
                    .frame(width: 370, height: 32)
            }
            .frame(width: 402, height: 874, alignment: .top)
            .animation(.easeOut(duration: 0.25), value: scrolled > 8)
        }
        .onAppear { onSheetTop(sheetTop) }
    }

    private var headerTargets: some View {
        ZStack(alignment: .topLeading) {
            Color.clear
            Button { model.takeOver(); model.onYou?() } label: {
                Color.clear.frame(width: 44, height: 44).contentShape(Circle())
            }
            .buttonStyle(.plain)
            .offset(x: 334, y: 56)
            .accessibilityLabel("You")
            .accessibilityHint("Opens your settings.")
            Button { model.openPick() } label: {
                Color.clear.frame(width: 300, height: 80).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .offset(x: 24, y: 108)
            .accessibilityLabel(offer.replacingOccurrences(of: "\n", with: " "))
            .accessibilityHint("Opens Pick who walks with you.")
            if model.anaStrip != .none {
                Button { model.takeOver(); model.onAna?() } label: {
                    Color.clear.frame(width: 354, height: 56).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .offset(x: 24, y: 204)
                .accessibilityLabel(model.anaStrip == .almostHome ? "Ana is walking home, home in 2 min" : "Ana is walking home, home in 6 min")
                .accessibilityHint("Opens Ana's walk.")
            }
        }
    }

    /// Pulled up, the sheet turns opaque.
    private var pulledUp: Bool { scrolled > 180 }

    private var sheetCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            Capsule().fill(Kit.sheetGrabber(midnight: midnight)).frame(width: 36, height: 5)
                .frame(maxWidth: .infinity)
                .padding(.top, 12)
                .accessibilityHidden(true)
            HStack(alignment: .top) {
                Button { model.openChooseTonight() } label: {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(model.b1Back ? "Next walk" : "Tonight").textStyle(.b1SheetTitle, midnight ? .white : Ink.navy)
                        Text(model.b1Back ? "From home" : "From \(model.tonightStart)")
                            .textStyle(.b1From, midnight ? Color(0xC3CAE8) : Ink.body)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(.isHeader)
                .accessibilityHint("Opens Choose tonight, with every mode's people and tools.")
                Spacer(minLength: 0)
                Button { model.showNewMode(true) } label: {
                    Text("+ New mode").textStyle(.b1NewMode, midnight ? .white : Color(0x4558BF))
                        .padding(.horizontal, 24)
                        .frame(minHeight: 44)
                        .glass(Capsule(), fill: midnight ? Color.white.opacity(0.10) : Color(0xEEF0FA), interactive: true)
                        .contentShape(Capsule())
                }
                .buttonStyle(KitPress())
                .accessibilityHint("Opens New mode.")
            }
            .padding(.top, 16)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                ForEach(WalkModel.Tonight.allCases, id: \.self) { t in tile(t) }
            }
            .padding(.top, 16)
            tags(style.tools, fill: midnight ? Color.white.opacity(0.10) : style.tag, ink: midnight ? Color(0xD9DDF5) : style.ink)
                .padding(.top, 12)
                .id(model.tonight)
                .transition(.opacity)
            people.padding(.top, 16)
            recent.padding(.top, 16)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .environment(\.kitSurface, .inSheet)
        .background {
            let shape = RoundedRectangle(cornerRadius: 32, style: .continuous)
            ZStack {
                Color.clear.glass(shape, fill: Kit.sheet(model.soraMode, midnight: midnight))
                shape.fill(midnight ? Color(0x1A2238) : Color.white).opacity(pulledUp ? 1 : 0)
            }
            .animation(.easeInOut(duration: 0.25), value: pulledUp)
        }
    }

    private func tile(_ t: WalkModel.Tonight) -> some View {
        let s = TonightStyle.of(t)
        let on = model.tonight == t
        return Button { model.chooseTonight(t) } label: {
            HStack(spacing: 8) {
                Circle().fill(on ? Color.white.opacity(0.22) : s.ink.opacity(midnight ? 0.28 : 0.12)).frame(width: 24, height: 24)
                    .overlay(Icon(name: s.glyph, size: 16, color: on || midnight ? .white : s.ink, filled: true, lineWidth: 1.17))
                Text(s.name).textStyle(.b1Tile, on || midnight ? .white : Ink.navy)
                    .lineLimit(1).minimumScaleFactor(0.8)
                Spacer(minLength: 0)
                if on {
                    // The check sits at the trailing edge of the selected tile.
                    Circle().fill(Color.white.opacity(0.24)).frame(width: 16, height: 16)
                        .overlay(Circle().strokeBorder(Color.white.opacity(0.60), lineWidth: 1))
                        .overlay(Icon(name: .check, size: 10, color: .white, lineWidth: 1.6))
                        .transition(.scale(scale: 0.6).combined(with: .opacity))
                }
            }
            .padding(.leading, 16).padding(.trailing, 16)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background {
                let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
                if on {
                    shape.fill(LinearGradient(colors: s.gradient, startPoint: .leading, endPoint: .trailing))
                } else if midnight {
                    shape.fill(Color.white.opacity(0.06)).overlay(shape.strokeBorder(Color.white.opacity(0.10), lineWidth: 1))
                } else {
                    shape.fill(s.tile).overlay(shape.strokeBorder(Color(0x1B2A5E, 0.06), lineWidth: 1))
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(Pressable())
        .accessibilityLabel(s.name)
        .accessibilityAddTraits(on ? [.isSelected] : [])
    }

    private func tags(_ tools: [String], fill: Color, ink: Color) -> some View {
        HStack(spacing: 6) {
            ForEach(tools, id: \.self) { t in
                Text(t).textStyle(.b1Tag, ink).lineLimit(1).fixedSize()
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(fill))
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Tools: " + tools.joined(separator: ", "))
    }

    // MARK: Your people and Recent walks

    private var cardFill: Color { midnight ? Color.white.opacity(0.07) : .white }
    private var cardStroke: Color { midnight ? Color.white.opacity(0.16) : Color(0x1B2A5E, 0.06) }
    private var text: Color { midnight ? .white : Ink.navy }

    private var people: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Your people").textStyle(.b1Section, text).accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                Button { model.takeOver(); model.onCircle?() } label: {
                    Text("See all").textStyle(.b1Link, midnight ? Color(0xC9D2FF) : Color(0x4558BF))
                        .frame(minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityHint("Opens Your people.")
            }
            .frame(height: 24)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    person("lia", "Lia", time: "9:58 PM", status: "Home safe", kind: .homeSafe)
                    person("mom", "Mom", time: "Since 10:29", status: "Standing by", kind: .standingBy)
                    person("ana-close", "Ana", time: nil, status: "Standing by", kind: .standingBy)
                    person("dad", "Dad", time: "Until 8 AM", status: "On a break", kind: .takingBreak)
                }
                .padding(.trailing, 20)
            }
            .scrollClipDisabled()
            .padding(.trailing, -20)
        }
    }

    private func person(_ face: String, _ name: String, time: String?, status: String, kind: StatusLine.Kind) -> some View {
        let tint: Color = {
            switch kind {
            case .homeSafe: return midnight ? Color(0x7FDCB8) : Color(0x1A8565)
            case .standingBy, .walking: return midnight ? Color(0xAFBDFF) : Color(0x4558BF)
            case .takingBreak: return midnight ? Color(0xC3CAE8) : Ink.body
            }
        }()
        return VStack(alignment: .leading, spacing: 0) {
            Face(name: face, size: 40, ring: 2)
            HStack(alignment: .firstTextBaseline) {
                Text(name).textStyle(.b1Name, text)
                Spacer(minLength: 4)
                if let time { Text(time).textStyle(.b1Time, midnight ? Color(0xC3CAE8) : Color(0x6B7290)).lineLimit(1) }
            }
            .padding(.top, 6)
            HStack(spacing: 6) {
                switch kind {
                case .homeSafe:
                    Circle().fill(midnight ? Color(0x7FDCB8) : Color(0x1A8565)).frame(width: 16, height: 16)
                        .overlay(Icon(name: .check, size: 10, color: .white, lineWidth: 1.6))
                case .standingBy, .walking:
                    Icon(name: .moon, size: 16, color: tint, filled: true, lineWidth: 1.2)
                case .takingBreak:
                    Icon(name: .clock, size: 16, color: tint, lineWidth: 1.3)
                }
                Text(status).textStyle(.b1Status, tint).lineLimit(1)
            }
            .padding(.top, 2)
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
        .frame(width: 152, height: 120, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(cardFill))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(cardStroke, lineWidth: 1))
        .accessibilityElement(children: .combine)
    }

    private var recent: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Recent walks").textStyle(.b1Section, text).accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                walkRow(icon: .moon, disc: Color(0xECEFFF), ink: Color(0x4D61B4), title: "Home safe",
                        when: "Last night, with Mom & Lia", faces: ["mom", "lia"])
                Rectangle().fill(midnight ? Color.white.opacity(0.10) : Color(0x1B2A5E, 0.07)).frame(height: 1)
                    .padding(.leading, 64)
                walkRow(icon: .train, disc: Color(0xE4F5EF), ink: Color(0x1F7A6B), title: "Commute",
                        when: "This morning, with Mom", faces: ["mom"])
            }
            .padding(.vertical, 8)
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(cardFill))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(cardStroke, lineWidth: 1))
        }
    }

    private func walkRow(icon: IconName, disc: Color, ink: Color, title: String, when: String, faces: [String]) -> some View {
        HStack(spacing: 12) {
            Circle().fill(midnight ? ink.opacity(0.30) : disc).frame(width: 36, height: 36)
                .overlay(Icon(name: icon, size: 18, color: midnight ? .white : ink, filled: true, lineWidth: 1.2))
            VStack(alignment: .leading, spacing: 0) {
                Text(title).textStyle(.b1Name, text)
                Text(when).textStyle(.b1Sub, midnight ? Color(0xC3CAE8) : Ink.body)
            }
            Spacer(minLength: 0)
            HStack(spacing: 4) {
                ForEach(faces, id: \.self) { Face(name: $0, size: 28, ring: 2) }
            }
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 56)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - P1 Choose tonight, at full height (922:10520)

/// Each mode with its people and three tools, then + New mode and one start.
struct ChooseTonightSheet: View {
    @Bindable var model: WalkModel

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Capsule().fill(Kit.sheetGrabber(midnight: false)).frame(width: 36, height: 5)
                .frame(maxWidth: .infinity)
                .padding(.top, 12)
                .accessibilityHidden(true)
            HStack {
                Text("Choose tonight").textStyle(.b1SheetTitle, Ink.navy).accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                KitIconButton(glyph: .close, label: "Close") { model.closeChooseTonight() }
            }
            .padding(.top, 8)
            .padding(.leading, 16)
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 12) {
                    ForEach(WalkModel.Tonight.allCases, id: \.self) { t in row(t) }
                    Button { model.showNewMode(true) } label: {
                        HStack(spacing: 12) {
                            Icon(name: .plus, size: 24, color: Color(0x4558BF), lineWidth: 1.6)
                            Text("New mode").textStyle(.b1Name, Color(0x4558BF))
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 16)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color.white))
                        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .strokeBorder(Color(0x4D61B4, 0.50), style: StrokeStyle(lineWidth: 1.5, dash: [6, 4])))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(Pressable())
                }
                .padding(.top, 4)
                .padding(.bottom, 16)
            }
            .padding(.top, 4)
            PrimaryButton(title: startLabel) {
                model.closeChooseTonight(fromUser: false)
                model.startFromHome()
            }
            .padding(.bottom, 20)
        }
        .padding(.horizontal, 8)
        .frame(width: 370, height: 800)
        .environment(\.kitSurface, .inSheet)
        .background(RoundedRectangle(cornerRadius: 32, style: .continuous).fill(Color.white))
        .figmaShadow(Color(0x0B0D2E, 0.18), y: 6, blur: 18)
        .accessibilityAddTraits(.isModal)
    }

    private var startLabel: String {
        let names = model.circleNames(for: model.tonightCircle)
        return model.tonight == .traveling ? "Walk to hotel with \(names)" : "Walk home with \(names)"
    }

    private func row(_ t: WalkModel.Tonight) -> some View {
        let s = TonightStyle.of(t)
        let on = model.tonight == t
        let people: [String] = {
            switch t {
            case .nightwalk: return ["mom", "lia"]
            case .nightOut, .traveling: return ["lia"]
            case .commute: return ["mom"]
            }
        }()
        return Button { model.chooseTonight(t) } label: {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 12) {
                    Circle().fill(LinearGradient(colors: s.gradient, startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 32, height: 32)
                        .overlay(Icon(name: s.glyph, size: 16, color: .white, filled: true, lineWidth: 1.17))
                    Text(s.name).textStyle(.b1RowTitle, Ink.navy)
                    Spacer(minLength: 0)
                    HStack(spacing: 4) { ForEach(people, id: \.self) { Face(name: $0, size: 28, ring: 2) } }
                    if on {
                        Circle().fill(Color(0x4D61B4)).frame(width: 16, height: 16)
                            .overlay(Icon(name: .check, size: 10, color: .white, lineWidth: 1.6))
                    }
                }
                HStack(spacing: 6) {
                    ForEach(s.tools, id: \.self) { tool in
                        Text(tool).textStyle(.b1Tag, s.ink).lineLimit(1).fixedSize()
                            .padding(.horizontal, 10).padding(.vertical, 6)
                            .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.white))
                    }
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 20)
            .frame(maxWidth: .infinity, minHeight: 116, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(s.row))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(on ? Color(0x4D61B4) : Color(0x1B2A5E, 0.06), lineWidth: on ? 2 : 1))
            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(Pressable())
        .accessibilityLabel("\(s.name), with \(model.circleNames(for: people)). " + s.tools.joined(separator: ", "))
        .accessibilityAddTraits(on ? [.isSelected] : [])
    }
}
