import SwiftUI
import MapKit

// MARK: - 11.7 The Circle tab (11.6b is its day-three state)

/// The Circle tab: Ana's live walk at the top, the people who walk with her by default, tonight's
/// open places, Walk together and Others. See all pushes Your people (11.1).
struct CircleTab: View {
    @Bindable var model: CircleModel
    var midnight: Bool

    var body: some View {
        NavigationStack(path: $model.path) {
            CirclePage(model: model, midnight: midnight)
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: CircleModel.Route.self) { _ in
                    CircleScreen(model: model, midnight: midnight, inTab: true)
                        .toolbar(.hidden, for: .navigationBar)
                }
        }
        // Cards, Remove? and How sharing works rise over the tab bar: the cover appears at once, then
        // the dim fades and the card rises inside it.
        .fullScreenCover(isPresented: $model.coverShown) {
            SheetCover(up: model.sheetUp, onDim: { model.close() }) {
                CircleSheetContent(model: model)
            }
        }
        .onChange(of: model.sheet) { _, sheet in
            if sheet != .none, !model.coverShown {
                model.sheetUp = false
                instantly { model.coverShown = true }
                DispatchQueue.main.async {
                    withAnimation(.easeOut(duration: 0.35)) { model.sheetUp = true }
                }
            } else if sheet == .none, model.coverShown {
                withAnimation(.easeIn(duration: 0.3)) { model.sheetUp = false }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    if model.sheet == .none { instantly { model.coverShown = false } }
                }
            }
        }
    }
}

private extension TextStyle {
    static let liveBadge = TextStyle(manrope: false, weight: .semibold, size: 13, lineHeight: 16, tracking: 0, relativeTo: .footnote)
    static let liveTitle = TextStyle(manrope: true, size: 20, lineHeight: 24, tracking: 0, relativeTo: .title3)
    static let circleSection = TextStyle(manrope: true, size: 20, lineHeight: 24, tracking: 0, relativeTo: .title3)
    static let circleRow = TextStyle(manrope: false, weight: .medium, size: 17, lineHeight: 24, tracking: 0, relativeTo: .body)
    static let placeChip = TextStyle(manrope: false, weight: .semibold, size: 13, lineHeight: 16, tracking: 0, relativeTo: .footnote)
}

private struct CirclePage: View {
    @Bindable var model: CircleModel
    var midnight: Bool

    private var p: TabPalette { TabPalette(midnight: midnight) }

    var body: some View {
        ZStack(alignment: .top) {
            TabGround(midnight: midnight)
            ScrollView {
                content
                    .padding(.horizontal, 24)
                    .padding(.top, 108)
                    .padding(.bottom, 126)
            }
            .scrollPosition($model.scroll)
            .scrollIndicators(.hidden)
            .ignoresSafeArea()
            .accessibilityHidden(model.sheet != .none)
            // The page fades out above the floating tab bar.
            VStack(spacing: 0) {
                Spacer(minLength: 0)
                LinearGradient(stops: [.init(color: p.scrollEdge.opacity(0), location: 0), .init(color: p.scrollEdge.opacity(0.9), location: 0.12),
                                       .init(color: p.scrollEdge, location: 1)], startPoint: .top, endPoint: .bottom)
                    .frame(height: 100)
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            // The status bar band, with Add in person floating at the top right.
            ZStack(alignment: .topTrailing) {
                p.topBar.frame(height: 54).frame(maxWidth: .infinity).accessibilityHidden(true)
                QuietButton(title: "Add in person", height: 44, theme: p.theme,
                            hint: "Adds someone when you're together, face to face.") { model.takeOver(); PrototypeNote.show() }
                    .frame(width: 150)
                    .padding(.trailing, 24)
                    .padding(.top, 56)
            }
            if let note = model.toast {
                ToastView(toast: .init(text: note))
                    .position(x: 201, y: 750)
                    .transition(.opacity)
                    .accessibilityAddTraits(.updatesFrequently)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .ignoresSafeArea()
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 24) {
            Text("Your circle").textStyle(.tabTitle, p.text).accessibilityAddTraits(.isHeader)
            if !model.removed.contains("ana") { anaCard }
            if model.dayThree { dayThreeCard.transition(.opacity.combined(with: .move(edge: .top))) }
            yourPeople
            places
            walkTogether
            Button { model.showExplainer(true) } label: {
                HStack(spacing: 2) {
                    Text("How sharing works").textStyle(.circleChip, p.link)
                    Icon(name: .chevron, size: 16, color: p.link, lineWidth: 1.17)
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(Pressable())
        }
        .animation(.easeInOut(duration: 0.3), value: model.removed)
        .animation(.easeInOut(duration: 0.3), value: model.dayThree)
        .animation(Motion.sheet, value: model.defaults)
    }

    // Ana's live walk.
    private var anaCard: some View {
        VStack(spacing: 16) {
            Button { model.open("ana") } label: {
                HStack(spacing: 12) {
                    Face(name: "ana-close", size: 50.5, ring: 2.75)
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 4) {
                            Circle().fill(Color(0xE0455F)).frame(width: 6, height: 6)
                            Text("Live").textStyle(.liveBadge, midnight ? Color(0xFFB3C0) : Color(0xB22E44))
                        }
                        .padding(.horizontal, 8)
                        .frame(height: 20)
                        .background(Capsule().fill(Color(0xE0455F, midnight ? 0.24 : 0.14)))
                        Text("Ana is walking home").textStyle(.liveTitle, p.text)
                        Text("6 min from home").textStyle(.cardLine, p.secondary)
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            PrimaryButton(title: "Open walk", height: 54, hint: "Opens Ana's walk home.") {
                model.takeOver(); model.onOpenWalk?()
            }
        }
        .padding(16)
        .tabCard(midnight)
    }

    // 11.6b: on day three, a calm card asks once. Keep alerts only is the default.
    private var dayThreeCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                Face(name: "nia", size: 50.5, ring: 2.75)
                Text("Nia has had alerts for two days").textStyle(.cardTitle, p.text)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .accessibilityElement(children: .combine)
            Text("Sharing lets Nia see your live location on walks.").textStyle(.cardLine, p.secondary)
                .fixedSize(horizontal: false, vertical: true)
            VStack(spacing: 12) {
                QuietButton(title: "Share on walks", height: 54, theme: p.theme) { model.chooseNia(share: true) }
                PrimaryButton(title: "Keep alerts only", height: 54) { model.chooseNia(share: false) }
            }
        }
        .padding(16)
        .tabCard(midnight)
    }

    /// Your people: their faces and a chevron; it pushes Your people (11.1).
    private var yourPeople: some View {
        Button { model.seeAll() } label: {
            HStack(spacing: 12) {
                ZStack(alignment: .leading) {
                    ForEach(Array(["lia", "mom", "dad", "nia"].enumerated()), id: \.offset) { i, face in
                        Face(name: face, size: 32, ring: 2, shadow: false)
                            .offset(x: CGFloat(i) * 22)
                            .zIndex(Double(4 - i))
                    }
                }
                .frame(width: 98, height: 32, alignment: .leading)
                Text("Your people").textStyle(.circlePeopleRow, p.text)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Icon(name: .chevron, size: 16, color: p.chevron, lineWidth: 1.17)
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 64)
            .tabCard(midnight)
            .contentShape(Rectangle())
        }
        .buttonStyle(Pressable())
        .accessibilityLabel("Your people")
        .accessibilityHint("Opens Your people.")
    }

    private var walkWithYou: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 0) {
                Text("Walk with you by default").textStyle(.circleSection, p.text).accessibilityAddTraits(.isHeader)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button { model.seeAll() } label: {
                    Text("See all").textStyle(.circleChip, p.link)
                        .padding(.leading, 12)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(Pressable())
                .accessibilityHint("Opens Your people.")
            }
            .frame(minHeight: 44)
            // Ana's walk has its own card above, so she isn't listed twice.
            CirclePeopleCard(model: model, people: model.walkWith.filter { $0 != "ana" }, midnight: midnight)
        }
    }

    private var places: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Places on your way").textStyle(.circleSection, p.text).accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                PlacesMap(midnight: midnight)
                    .frame(height: 232)
                    .clipped()
                Button { model.takeOver(); PrototypeNote.show() } label: {
                    HStack(spacing: 12) {
                        Text("Hi Life and The Gin Mill are open").textStyle(.circleRow, p.text)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Icon(name: .chevron, size: 16, color: p.chevron, lineWidth: 1.17)
                    }
                    .padding(.horizontal, 16)
                    .frame(minHeight: 48)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .tabCard(midnight)
        }
    }

    private var walkTogether: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Walk together").textStyle(.circleSection, p.text).accessibilityAddTraits(.isHeader)
            Button { model.takeOver(); PrototypeNote.show() } label: {
                HStack(spacing: 12) {
                    GlyphDisc(icon: .people, fill: p.discBlue, ink: p.link, size: 48, glyph: 22)
                    Text("Plan a walk together").textStyle(.circleRow, p.text)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Icon(name: .chevron, size: 16, color: p.chevron, lineWidth: 1.17)
                }
                .padding(.horizontal, 16).padding(.vertical, 12)
                .frame(minHeight: 72)
                .tabCard(midnight)
            }
            .buttonStyle(Pressable())
        }
    }
}

/// Tonight's way home with its two open places and her door, on a still map.
private struct PlacesMap: View {
    var midnight: Bool

    var body: some View {
        let places = Route.nightPlaces
        let home = Route.nightPoints[Route.nightPoints.count - 1]
        Map(initialPosition: .camera(MapCamera(centerCoordinate: .init(latitude: 40.78475, longitude: -73.97640),
                                               distance: 1100, heading: 0, pitch: 0)),
            interactionModes: []) {
            MapPolyline(coordinates: Route.nightPoints)
                .stroke(Color(0x5972C3), style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round))
            ForEach(places) { place in
                Annotation("", coordinate: place.coordinate, anchor: .leading) {
                    PlaceChipSmall(label: place.name, midnight: midnight)
                }
            }
            Annotation("", coordinate: home) {
                Circle().fill(.white).frame(width: 36, height: 36)
                    .overlay(Circle().fill(Ink.navy).frame(width: 32, height: 32))
                    .overlay(Icon(name: .house, size: 18, color: .white, cut: Ink.navy, filled: true, lineWidth: 1.45))
                    .markerShadow()
            }
        }
        .mapStyle(.standard(elevation: .flat, pointsOfInterest: .excludingAll, showsTraffic: false))
        .overlay(Color(0xEEF0F8, midnight ? 0 : 0.28).allowsHitTesting(false))
        .allowsHitTesting(false)
        .accessibilityElement()
        .accessibilityLabel("Map of your way home with Hi Life and The Gin Mill")
    }
}

/// An open place on the Circle tab's map: a warm disc with a fork and the name, on white glass.
private struct PlaceChipSmall: View {
    var label: String
    var midnight: Bool

    var body: some View {
        HStack(spacing: 6) {
            Circle().fill(Color(0xFCEBDD)).frame(width: 20, height: 20)
                .overlay(Icon(name: .fork, size: 12, color: Color(0xB4651E), lineWidth: 1.3))
            Text(label).textStyle(.placeChip, midnight ? Ink.midText : Ink.navy).fixedSize()
        }
        .padding(.leading, 5).padding(.trailing, 12)
        .frame(height: 28)
        .background(Capsule().fill(midnight ? Color(0x1A2238, 0.88) : Color.white.opacity(0.78)))
        .floatShadow()
    }
}

// MARK: - Demo

extension PhoneDemos {
    /// 11.7 (a scroll through the whole page), See all to 11.1, then 11.6b on day three.
    static func circleTab(_ m: CircleModel) -> [Cue] {
        let d = m.director
        var cues: [Cue] = []
        func at(_ t: Double, _ a: @escaping () -> Void) { cues.append(Cue(t: t, action: a)) }
        func shot(_ t: Double, _ name: String) { at(t) { d.shot(name) } }
        at(0) { d.time("10:44"); m.dayThree = false; m.path = [] }
        shot(1.2, "11.7")
        at(2.0) { withAnimation(.easeInOut(duration: 1.6)) { m.scroll.scrollTo(edge: .bottom) } }
        at(4.2) { withAnimation(.easeInOut(duration: 1.0)) { m.scroll.scrollTo(edge: .top) } }
        at(5.6) { m.seeAll(fromUser: false) }
        shot(6.8, "11.1")
        at(7.6) { m.back(fromUser: false) }
        at(8.4) { withAnimation(.easeInOut(duration: 0.3)) { m.dayThree = true } }
        shot(9.4, "11.6b")
        at(10.2) { m.chooseNia(share: false, fromUser: false) }
        at(11.2) { d.end() }
        return cues
    }
}

private extension TextStyle {
    /// "Your people" on its card: Manrope SemiBold 17/24.
    static let circlePeopleRow = TextStyle(manrope: true, semibold: true, size: 17, lineHeight: 24, tracking: 0, relativeTo: .headline)
}
