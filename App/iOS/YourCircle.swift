import SwiftUI

// MARK: - 11 Your circle (board v12)

/// Your circle: who walks with her by default, everyone else, and "Add in person". Only she
/// decides: removing someone takes effect at once, even during a walk, and SORA never tells them.
@MainActor
@Observable
final class CircleModel {
    enum Sheet: Equatable { case none, card(String), confirm(String), explainer }
    /// Screens pushed inside the Circle tab: See all opens Your people (11.1).
    enum Route: Hashable { case people }

    var sheet: Sheet = .none
    var path: [Route] = []
    /// The Circle tab's scroll, for the demo.
    var scroll = ScrollPosition(edge: .top)
    /// Day three (11.6b): Nia has had alerts for two days, and a calm card asks once.
    var dayThree = false
    /// She chose Share on walks for Nia on day three.
    var niaShares = false
    /// In the Circle tab, sheets rise in a full-screen cover over the tab bar.
    var coverShown = false
    var sheetUp = false
    /// People she removed; their rows fold away.
    var removed: Set<String> = []
    /// Who walks with her by default. Applies to future walks, not one in progress.
    var defaults: Set<String> = ["ana", "lia", "mom"]
    /// The 💜 or 👋 she just sent: its button shows a check for 2 s.
    var sent: String?
    var toast: String?
    let director = Director()
    /// Back, and Open walk on Ana's row; the app's root sets these.
    @ObservationIgnored var onBack: (() -> Void)?
    @ObservationIgnored var onOpenWalk: (() -> Void)?

    static let order = ["ana", "lia", "mom", "dad", "nia"]

    func takeOver() { director.stop() }

    func name(_ who: String) -> String {
        switch who {
        case "ana": return "Ana"
        case "lia": return "Lia"
        case "mom": return "Mom"
        case "dad": return "Dad"
        case "nia": return "Nia"
        default: return who.capitalized
        }
    }

    /// Her own phone's photo name for each person.
    func photo(_ who: String) -> String { who == "ana" ? "ana-close" : who }

    var walkWith: [String] { Self.order.filter { defaults.contains($0) && !removed.contains($0) } }
    var others: [String] { Self.order.filter { !defaults.contains($0) && !removed.contains($0) } }

    /// Tapping someone opens their card (11.2, 11.6). The card rises in 350 ms over a dimmed list.
    func open(_ who: String, fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(.easeOut(duration: 0.35)) { sheet = .card(who) }
    }

    func close(fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(.easeIn(duration: 0.3)) { sheet = .none }
    }

    func setDefault(_ who: String, _ on: Bool, fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(Motion.sheet) {
            if on { defaults.insert(who) } else { defaults.remove(who) }
        }
    }

    /// 11.3: SORA asks once and says plainly what removal does.
    func askRemove(_ who: String, fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(.easeOut(duration: 0.3)) { sheet = .confirm(who) }
    }

    func keep(fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(.easeIn(duration: 0.3)) { sheet = .none }
    }

    /// 11.4: the sheet drops in 300 ms, ease-in, and the row folds away in 300 ms. No haptic, and
    /// nothing is sent to them.
    func remove(_ who: String, fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(.easeIn(duration: 0.3)) { sheet = .none }
        withAnimation(.easeInOut(duration: 0.3).delay(0.3)) { _ = removed.insert(who) }
        let note = "\(name(who)) was removed"
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
            withAnimation(.easeOut(duration: 0.25)) { self?.toast = note }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.6) { [weak self] in
            guard let self, self.toast == note, !self.director.isRunning else { return }
            withAnimation(.easeIn(duration: 0.25)) { self.toast = nil }
        }
    }

    /// 💜 and 👋 send at once, and the button shows a check for 2 s.
    func send(_ who: String, fromUser: Bool = true) {
        if fromUser { takeOver() }
        Haptic.tick()
        withAnimation(.easeOut(duration: 0.2)) { sent = who }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
            guard let self, self.sent == who else { return }
            withAnimation(.easeOut(duration: 0.2)) { self.sent = nil }
        }
    }

    /// See all: Your people, pushed in 350 ms. Back returns to the Circle tab.
    func seeAll(fromUser: Bool = true) {
        if fromUser { takeOver() }
        path.append(.people)
    }

    func back(fromUser: Bool = true) {
        if fromUser { takeOver() }
        if !path.isEmpty { path.removeLast() }
    }

    /// Day three: the card stays until she picks, then folds away in 300 ms. Keep alerts only changes
    /// nothing.
    func chooseNia(share: Bool, fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(.easeInOut(duration: 0.3)) {
            dayThree = false
            niaShares = share
        }
    }

    func showExplainer(_ on: Bool, fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(on ? .easeOut(duration: 0.35) : .easeIn(duration: 0.3)) { sheet = on ? .explainer : .none }
    }
}

private let link = Color(0x4558BF)

extension TextStyle {
    static let circleChip = TextStyle(manrope: false, weight: .semibold, size: 15, lineHeight: 20, tracking: 0, relativeTo: .subheadline)
    static let circleCount = TextStyle(manrope: true, size: 22, lineHeight: 28, tracking: 0, relativeTo: .title2)
    static let circleSmall = TextStyle(manrope: false, size: 13, lineHeight: 18, tracking: 0, relativeTo: .footnote)
    static let circleSees = TextStyle(manrope: true, size: 17, lineHeight: 22, tracking: 0, relativeTo: .headline)
    /// Your people's title: Manrope ExtraBold 34/38.
    static let circlePeople = TextStyle(manrope: true, extraBold: true, size: 34, lineHeight: 38, tracking: 0, relativeTo: .largeTitle)
    static let circleName = TextStyle(manrope: true, semibold: true, size: 17, lineHeight: 22, tracking: 0, relativeTo: .headline)
}

/// 11.1 Your people: everyone who walks with her by default and everyone else, each with what
/// they're doing now. Pushed from the Circle tab's See all (`inTab`), with Back; on its own it is the
/// "circle" demo's screen, where Back calls `onBack`.
struct CircleScreen: View {
    @Bindable var model: CircleModel
    var midnight = false
    var inTab = false
    @Environment(\.dynamicTypeSize) private var typeSize

    private var sheetUp: Bool { model.sheet != .none }
    private var p: TabPalette { TabPalette(midnight: midnight) }

    var body: some View {
        ZStack(alignment: .top) {
            TabGround(midnight: midnight)
            ScrollView {
                list
                    .padding(.horizontal, 24)
                    .padding(.top, 104)
                    .padding(.bottom, inTab ? 126 : 24)
            }
            .scrollDisabled(!inTab && !typeSize.isAccessibilitySize)
            .scrollIndicators(.hidden)
            .ignoresSafeArea()
            .accessibilityHidden(sheetUp)

            // Back and Add in person float on a band under the status bar.
            ZStack(alignment: .topLeading) {
                p.topBar.frame(height: 54).frame(maxWidth: .infinity).accessibilityHidden(true)
                GlassBackButton(midnight: midnight) {
                    if inTab { model.back() } else { model.takeOver(); model.onBack?() }
                }
                .padding(.leading, 16).padding(.top, 56)
                HStack {
                    Spacer()
                    addInPerson.padding(.trailing, 10).padding(.top, 60)
                }
            }
            .ignoresSafeArea()

            if let note = model.toast {
                ToastView(toast: .init(text: note))
                    .position(x: 201, y: inTab ? 750 : 805)
                    .ignoresSafeArea()
                    .transition(.opacity)
                    .accessibilityAddTraits(.updatesFrequently)
            }

            // In the tab, the Circle tab raises the sheets over the tab bar instead.
            if sheetUp && !inTab {
                Color(0x1B2A5E, 0.30).ignoresSafeArea()
                    .transition(.opacity)
                    .onTapGesture { model.close() }
                    .accessibilityHidden(true)
                VStack { Spacer(); CircleSheetContent(model: model) }
                    .ignoresSafeArea()
                    .transition(.move(edge: .bottom))
            }
        }
    }

    // MARK: 11.1

    private var list: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Your people").textStyle(.circlePeople, p.text)
                .accessibilityAddTraits(.isHeader)
            Text("Walk with you by default").textStyle(.section, p.text).padding(.top, 24)
                .accessibilityAddTraits(.isHeader)
            CirclePeopleCard(model: model, people: model.walkWith, midnight: midnight).padding(.top, 10)
            if !model.others.isEmpty {
                Text("Others").textStyle(.section, p.text).padding(.top, 14)
                    .accessibilityAddTraits(.isHeader)
                CirclePeopleCard(model: model, people: model.others, midnight: midnight).padding(.top, 10)
            }
            Button { model.showExplainer(true) } label: {
                HStack(spacing: 2) {
                    Text("How sharing works").textStyle(.circleChip, p.link)
                    Icon(name: .chevron, size: 16, color: p.link, lineWidth: 1.17)
                }
                .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(Pressable())
            .padding(.top, 8)
        }
        .animation(.easeInOut(duration: 0.3), value: model.removed)
        .animation(Motion.sheet, value: model.defaults)
    }

    private var addInPerson: some View {
        QuietButton(title: "Add in person", height: 44, theme: p.theme,
                    hint: "Adds someone when you're together, face to face.") { model.takeOver(); PrototypeNote.show() }
            .frame(width: 150)
    }
}

/// The sheet that is up: a person's card (11.2, 11.6), Remove? (11.3) or How sharing works (11.5).
struct CircleSheetContent: View {
    var model: CircleModel

    var body: some View {
        switch model.sheet {
        case .card(let who) where who == "nia": NiaCard(model: model).transition(.move(edge: .bottom))
        case .card(let who): PersonCard(model: model, who: who).transition(.move(edge: .bottom))
        case .confirm(let who): RemoveConfirm(model: model, who: who).transition(.move(edge: .bottom))
        case .explainer: HowSharingWorksSheet { model.showExplainer(false) }.transition(.move(edge: .bottom))
        case .none: EmptyView()
        }
    }
}

/// A card of people rows with hairlines 76 pt in.
struct CirclePeopleCard: View {
    var model: CircleModel
    var people: [String]
    var midnight: Bool

    var body: some View {
        let p = TabPalette(midnight: midnight)
        VStack(spacing: 0) {
            ForEach(Array(people.enumerated()), id: \.element) { i, who in
                if i > 0 {
                    Rectangle().fill(p.rule).frame(height: 1).padding(.leading, 76).accessibilityHidden(true)
                }
                CircleRow(model: model, who: who, midnight: midnight)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .tabCard(midnight)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}

/// What each person is doing now, in its own color, with the time on a second line.
struct PersonStatus: View {
    var model: CircleModel
    var who: String
    var midnight = false
    var centered = false

    var body: some View {
        let s = status
        VStack(alignment: centered ? .center : .leading, spacing: 2) {
            HStack(spacing: who == "nia" ? 4 : 6) {
                Icon(name: s.icon, size: 14, color: s.ink, filled: s.filled, lineWidth: who == "nia" ? 1.02 : 1.3)
                Text(s.text).textStyle(.statusLine, s.ink)
            }
            if let second = s.second {
                Text(second).textStyle(.circleSmall, midnight ? Color.white.opacity(0.82) : Ink.body)
                    .padding(.leading, centered ? 0 : s.indent)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var status: (icon: IconName, filled: Bool, ink: Color, text: String, second: String?, indent: CGFloat) {
        switch who {
        case "ana": return (.locate, true, midnight ? Color(0xC9D2FF) : Color(0x4558BF), "Walking home", "6 min from home", 0)
        case "lia": return (.check, false, midnight ? Color(0x6FD3BC) : Color(0x1C8A73), "Home safe", "9:58 PM", 20)
        case "mom": return (.moon, true, midnight ? Color.white.opacity(0.82) : Ink.body, "Standing by", nil, 0)
        case "dad": return (.clock, false, midnight ? Color(0xF2C46B) : Color(0x8A5A00), "Taking a break", "Until 8 AM", 20)
        default:
            let violet = midnight ? Color(0xBBA3F5) : Color(0x7656C4)
            if model.dayThree { return (.eyeoff, false, violet, "Alerts only", nil, 0) }
            return (.eyeoff, false, violet, "Soft view", "2 days", 18)
        }
    }
}

/// One person: face, name, status, and their one quick action.
private struct CircleRow: View {
    var model: CircleModel
    var who: String
    var midnight: Bool

    var body: some View {
        let p = TabPalette(midnight: midnight)
        HStack(spacing: 16) {
            Button { model.open(who) } label: {
                HStack(spacing: 16) {
                    Face(name: model.photo(who), size: 43, ring: 2.5)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(model.name(who)).textStyle(.circleName, p.text)
                        PersonStatus(model: model, who: who, midnight: midnight)
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityHint("Opens \(model.name(who))'s card.")
            trailing(p)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(minHeight: who == "ana" ? 80 : (who == "mom" || (who == "nia" && model.dayThree) ? 72 : 86))
    }

    @ViewBuilder private func trailing(_ p: TabPalette) -> some View {
        switch who {
        case "ana":
            PrimaryButton(title: "Open walk", height: 44, hint: "Opens Ana's walk home.") {
                model.takeOver(); model.onOpenWalk?()
            }
            .frame(width: 124)
        case "lia", "mom":
            SendButton(emoji: who == "lia" ? "💜" : "👋", sent: model.sent == who, midnight: midnight) { model.send(who) }
                .accessibilityLabel(model.sent == who ? "Sent" : (who == "lia" ? "Send love to Lia" : "Wave to Mom"))
        default:
            Icon(name: .chevron, size: 16, color: p.chevron, lineWidth: 1.17)
                .accessibilityHidden(true)
        }
    }
}

/// 💜 and 👋: the kit's Secondary glass button, 64 by 44. It shows a check for 2 s once sent.
struct SendButton: View {
    var emoji: String
    var sent: Bool
    var midnight: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                if sent {
                    Icon(name: .check, size: 16, color: midnight ? .white : Ink.navy, lineWidth: 1.6).transition(.opacity)
                } else {
                    Text(emoji).font(.system(size: 17)).transition(.opacity)
                }
            }
            .frame(width: 64, height: 44)
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.tint(midnight ? Color(0x2A3354, 0.9) : Color(0xEEF0FB, 0.92)).interactive(), in: Capsule())
    }
}

/// 11.2: Lia's card. Walks with you by default (for future walks), and Remove from circle.
private struct PersonCard: View {
    var model: CircleModel
    var who: String

    var body: some View {
        SoraSheet {
            ZStack(alignment: .topTrailing) {
                VStack(spacing: 0) {
                    Face(name: model.photo(who), size: 72, ring: 2.5).padding(.top, 18)
                    Text(model.name(who)).textStyle(.title, Ink.navy).padding(.top, 12)
                        .accessibilityAddTraits(.isHeader)
                    statusLine.padding(.top, 2)
                    VStack(spacing: 0) {
                        Toggle(isOn: Binding(get: { model.defaults.contains(who) }, set: { model.setDefault(who, $0) })) {
                            VStack(alignment: .leading, spacing: 0) {
                                Text("Walks with you by default").textStyle(.bodyMedium, Ink.navy)
                                Text("For future walks, not one in progress").textStyle(.circleSmall, Ink.body)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .tint(Ink.periwinkle)
                        .padding(.leading, 16).padding(.trailing, 14).padding(.vertical, 9)
                        .frame(minHeight: 58)
                        Rectangle().fill(Color(0x1B2A5E, 0.08)).frame(height: 1).padding(.leading, 16)
                        Button { model.askRemove(who) } label: {
                            Text("Remove from circle").textStyle(.button, Color(0xB3263F))
                                .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
                                .padding(.leading, 16)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("Asks first.")
                    }
                    .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color(0x112E63, 0.05)))
                    .padding(.top, 24)
                }
                .frame(maxWidth: .infinity)
                SheetCloseButton { model.close() }.padding(.top, -4).padding(.trailing, -7)
            }
        }
    }

    private var statusLine: some View {
        PersonStatus(model: model, who: who, centered: true)
    }
}

/// 11.6: Nia joined in person today, so for 2 days she gets alerts only.
private struct NiaCard: View {
    var model: CircleModel

    var body: some View {
        SoraSheet {
            ZStack(alignment: .topTrailing) {
                VStack(spacing: 0) {
                    Face(name: "nia", size: 72, ring: 2.5).padding(.top, 18)
                    Text("Nia").textStyle(.title, Ink.navy).padding(.top, 12)
                        .accessibilityAddTraits(.isHeader)
                    Text("Added in person today").textStyle(.circleSmall, Ink.body).padding(.top, 2)
                    VStack(alignment: .leading, spacing: 0) {
                        Text("What Nia sees").textStyle(.circleSees, Ink.navy)
                            .accessibilityAddTraits(.isHeader)
                        HStack(spacing: 12) {
                            Icon(name: .eyeoff, size: 18, color: Ink.navy, lineWidth: 1.3)
                            Text("Alerts only").textStyle(.bodyMedium.sized(17, 22), Ink.navy)
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 16)
                        .frame(minHeight: 56)
                        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color(0x112E63, 0.05)))
                        .accessibilityElement(children: .combine)
                        .padding(.top, 8)
                        Text("Alerts only for 2 days. Then you choose.")
                            .textStyle(.circleSmall, Ink.body)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.top, 8)
                        Button { model.askRemove("nia") } label: {
                            Text("Remove from circle").textStyle(.button, Color(0xB3263F))
                                .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
                                .padding(.leading, 16)
                                .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color(0x112E63, 0.05)))
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("Asks first.")
                        .padding(.top, 16)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 24)
                }
                .frame(maxWidth: .infinity)
                SheetCloseButton { model.close() }.padding(.top, -4).padding(.trailing, -7)
            }
        }
    }
}

/// 11.3: Remove Lia? It says plainly what removal does. Keep Lia stays under her thumb.
private struct RemoveConfirm: View {
    var model: CircleModel
    var who: String

    var body: some View {
        SoraSheet {
            VStack(spacing: 0) {
                Face(name: model.photo(who), size: 56, ring: 2.5).padding(.top, 22)
                Text("Remove \(model.name(who))?").textStyle(.title, Ink.navy)
                    .multilineTextAlignment(.center)
                    .padding(.top, 14)
                    .accessibilityAddTraits(.isHeader)
                Text("She stops seeing your walks at once, including one in progress, and won't be part of future walks. SORA won't notify her.")
                    .textStyle(.body, Ink.body)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 6)
                Button { model.remove(who) } label: {
                    Text("Remove").textStyle(.button, Ink.coralInk).frame(maxWidth: .infinity, minHeight: 48)
                        .contentShape(Rectangle())
                }
                .buttonStyle(Pressable())
                .padding(.top, 22)
                .accessibilityHint("Takes \(model.name(who)) out of your circle at once. SORA won't tell her.")
                PrimaryButton(title: "Keep \(model.name(who))") { model.keep() }
                    .padding(.top, 8)
            }
        }
    }
}
