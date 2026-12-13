import SwiftUI

// MARK: - 11 Your circle (board v12)

/// Your circle: who walks with her by default, everyone else, two warm counts that keep no routes
/// or places, and "Add in person". Only she decides: removing someone takes effect at once, even
/// during a walk, and SORA never tells them.
@MainActor
@Observable
final class CircleModel {
    enum Sheet: Equatable { case none, card(String), confirm(String), explainer }

    var sheet: Sheet = .none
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
}

struct CircleScreen: View {
    @Bindable var model: CircleModel
    @Environment(\.dynamicTypeSize) private var typeSize

    private var sheetUp: Bool { model.sheet != .none }

    var body: some View {
        ZStack(alignment: .top) {
            HomeGround()
            ScrollView {
                list
                    .padding(.horizontal, 24)
                    .padding(.top, 56)
                    .padding(.bottom, 24)
            }
            .scrollDisabled(!typeSize.isAccessibilitySize)
            .ignoresSafeArea()
            .accessibilityHidden(sheetUp)

            if let note = model.toast {
                ToastView(toast: .init(text: note))
                    .position(x: 201, y: 805)
                    .ignoresSafeArea()
                    .transition(.opacity)
                    .accessibilityAddTraits(.updatesFrequently)
            }

            if sheetUp {
                Color(0x1B2A5E, 0.30).ignoresSafeArea()
                    .transition(.opacity)
                    .onTapGesture { model.close() }
                    .accessibilityHidden(true)
                VStack { Spacer(); sheetContent }
                    .ignoresSafeArea()
                    .transition(.move(edge: .bottom))
            }
        }
    }

    // MARK: 11.1

    private var list: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Button { model.onBack?() } label: {
                    Icon(name: .chevron, size: 24, color: Ink.navy, lineWidth: 1.75).rotationEffect(.degrees(180))
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(Pressable())
                .padding(.leading, -12)
                .accessibilityLabel("Back")
                Spacer()
                addInPerson
            }
            Text("Your circle").textStyle(.display, Ink.navy).padding(.top, 4)
                .accessibilityAddTraits(.isHeader)
            Text("Walk with you by default").textStyle(.section, Ink.navy).padding(.top, 16)
                .accessibilityAddTraits(.isHeader)
            group(model.walkWith).padding(.top, 6)
            if !model.others.isEmpty {
                Text("Others").textStyle(.section, Ink.navy).padding(.top, 18)
                    .accessibilityAddTraits(.isHeader)
                group(model.others).padding(.top, 6)
            }
            counts.padding(.top, 16)
            Text("Counts only, designed to stay on your phone.").textStyle(.circleSmall, Ink.body)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 8)
            Text("Circles are made face to face.\nAnyone can leave anytime.").textStyle(.circleSmall, Ink.body)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)
                .padding(.top, 16)
            Button { model.showExplainer(true) } label: {
                HStack(spacing: 2) {
                    Text("How sharing works").textStyle(.circleChip, link)
                    Icon(name: .chevron, size: 16, color: link, lineWidth: 1.17)
                }
                .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(Pressable())
            .padding(.top, 4)
        }
        .animation(.easeInOut(duration: 0.3), value: model.removed)
        .animation(Motion.sheet, value: model.defaults)
    }

    private var addInPerson: some View {
        Button {} label: {
            HStack(spacing: 6) {
                Icon(name: .plus, size: 16, color: link, lineWidth: 1.17)
                Text("Add in person").textStyle(.circleChip, link)
            }
            .padding(.horizontal, 18)
            .frame(minHeight: 36)
            .background(Capsule().fill(Color.white.opacity(0.9)))
            .overlay(Capsule().strokeBorder(Color(0x1B2A5E, 0.08), lineWidth: 1))
            .contentShape(Capsule())
        }
        .buttonStyle(Pressable())
        .accessibilityHint("Adds someone when you're together, face to face.")
    }

    private func group(_ people: [String]) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(people.enumerated()), id: \.element) { i, who in
                if i > 0 {
                    Rectangle().fill(Color(0x1B2A5E, 0.08)).frame(height: 1).padding(.leading, 77)
                }
                CircleRow(model: model, who: who)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color.white.opacity(0.9)))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .floatShadow()
    }

    private var counts: some View {
        HStack(alignment: .top, spacing: 12) {
            count("3 Fridays", "You and Ana walked each other home")
            count("6 home safe", "Arrivals in your circle this month")
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func count(_ big: String, _ small: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(big).textStyle(.circleCount, Ink.navy)
            Text(small).textStyle(.circleSmall, Ink.body).fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Color.white.opacity(0.9))
                .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color(0xFFD9BD, 0.30)))
        )
        .floatShadow()
        .accessibilityElement(children: .combine)
    }

    // MARK: Sheets

    @ViewBuilder private var sheetContent: some View {
        switch model.sheet {
        case .card(let who) where who == "nia": NiaCard(model: model)
        case .card(let who): PersonCard(model: model, who: who)
        case .confirm(let who): RemoveConfirm(model: model, who: who)
        case .explainer: SharingExplainer(model: model)
        case .none: EmptyView()
        }
    }
}

/// One person: face, name, status, and their one quick action.
private struct CircleRow: View {
    var model: CircleModel
    var who: String

    var body: some View {
        HStack(spacing: 14) {
            Button { model.open(who) } label: {
                HStack(spacing: 14) {
                    Face(name: model.photo(who), size: 44, ring: 2.5)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(model.name(who)).textStyle(.personName, Ink.navy)
                        status
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityHint("Opens \(model.name(who))'s card.")
            trailing
        }
        .padding(.horizontal, 14)
        .frame(minHeight: who == "ana" || who == "nia" ? 80 : 72)
    }

    @ViewBuilder private var status: some View {
        switch who {
        case "ana":
            StatusLine(kind: .walking, text: "Walking home")
            Text("6 min from home").textStyle(.circleSmall, Ink.metaLine).padding(.leading, 20)
        case "lia": StatusLine(kind: .homeSafe, text: "Home safe · 9:58 PM")
        case "mom": StatusLine(kind: .standingBy, text: "Standing by")
        case "dad": StatusLine(kind: .takingBreak, text: "Taking a break · until 8 AM")
        default:
            HStack(spacing: 4) {
                Icon(name: .eyeoff, size: 14, color: Ink.metaLine, lineWidth: 1.02)
                Text("Soft view · 2 days").textStyle(.statusLine, Ink.metaLine)
            }
            .accessibilityElement(children: .combine)
            Text("Alerts only").textStyle(.circleSmall, Ink.metaLine).padding(.leading, 18)
        }
    }

    @ViewBuilder private var trailing: some View {
        switch who {
        case "ana":
            Button { model.takeOver(); model.onOpenWalk?() } label: {
                Text("Open walk").textStyle(.circleChip, .white)
                    .padding(.horizontal, 18)
                    .frame(minHeight: 36)
                    .background(Capsule().fill(LinearGradient(colors: [Color(0x5165C8), Color(0x4152B8)], startPoint: .top, endPoint: .bottom)))
                    .contentShape(Capsule())
            }
            .buttonStyle(Pressable())
            .accessibilityHint("Opens Ana's walk home.")
        case "lia", "mom":
            let emoji = who == "lia" ? "💜" : "👋"
            let done = model.sent == who
            Button { model.send(who) } label: {
                ZStack {
                    if done {
                        Icon(name: .check, size: 16, color: Ink.navy, lineWidth: 1.6).transition(.opacity)
                    } else {
                        Text(emoji).font(.system(size: 17)).transition(.opacity)
                    }
                }
                .frame(width: 55, height: 36)
                .background(Capsule().fill(Color.white))
                .overlay(Capsule().strokeBorder(Color(0x1B2A5E, 0.10), lineWidth: 1))
                .contentShape(Capsule())
            }
            .buttonStyle(Pressable())
            .accessibilityLabel(done ? "Sent" : (who == "lia" ? "Send love to Lia" : "Wave to Mom"))
        default:
            Icon(name: .chevron, size: 16, color: Ink.meta, lineWidth: 1.17)
                .accessibilityHidden(true)
        }
    }
}

/// The white sheet the cards and confirmations rise in.
private struct CircleSheet<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 0) {
            Capsule().fill(Color(0x1B2A5E, 0.20)).frame(width: 36, height: 5)
                .padding(.top, 10)
                .accessibilityHidden(true)
            content
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 34)
        .frame(width: 402)
        .background(Corners(tl: 32, tr: 32, br: 55, bl: 55).fill(Color.white.opacity(0.97)))
        .figmaShadow(Color(0x1B2A5E, 0.10), y: -8, blur: 32)
        .accessibilityAddTraits(.isModal)
    }
}

private struct CloseButton: View {
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            Circle().fill(Color(0x112E63, 0.06)).frame(width: 30, height: 30)
                .overlay(Icon(name: .xmark, size: 16, color: Ink.navy, lineWidth: 1.6))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(Pressable())
        .accessibilityLabel("Close")
    }
}

/// 11.2: Lia's card. Walks with you by default (for future walks), and Remove from circle.
private struct PersonCard: View {
    var model: CircleModel
    var who: String

    var body: some View {
        CircleSheet {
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
                            Text("Remove from circle").textStyle(.bodyMedium, Ink.coralInk)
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
                CloseButton { model.close() }.padding(.top, -4).padding(.trailing, -7)
            }
        }
    }

    @ViewBuilder private var statusLine: some View {
        switch who {
        case "ana": StatusLine(kind: .walking, text: "Walking home · 6 min from home")
        case "lia": StatusLine(kind: .homeSafe, text: "Home safe · 9:58 PM")
        case "mom": StatusLine(kind: .standingBy, text: "Standing by")
        default: StatusLine(kind: .takingBreak, text: "Taking a break · until 8 AM")
        }
    }
}

/// 11.6: Nia joined in person today, so for 2 days she gets alerts only.
private struct NiaCard: View {
    var model: CircleModel

    var body: some View {
        CircleSheet {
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
                            Text("Alerts only · no location").textStyle(.bodyMedium, Ink.navy)
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 16)
                        .frame(minHeight: 56)
                        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color(0x112E63, 0.05)))
                        .accessibilityElement(children: .combine)
                        .padding(.top, 8)
                        Text("New people start with alerts only. After 2 days, you can choose to share your location with Nia on a future walk. Nothing changes on its own.")
                            .textStyle(.circleSmall, Ink.body)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.top, 8)
                        Button { model.askRemove("nia") } label: {
                            Text("Remove from circle").textStyle(.bodyMedium, Ink.coralInk)
                                .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
                                .padding(.leading, 16)
                                .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color(0x112E63, 0.05)))
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("Asks first.")
                        .padding(.top, 16)
                        Text("SORA won't notify Nia.").textStyle(.circleSmall, Ink.body).padding(.top, 8)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 24)
                }
                .frame(maxWidth: .infinity)
                CloseButton { model.close() }.padding(.top, -4).padding(.trailing, -7)
            }
        }
    }
}

/// 11.3: Remove Lia? It says plainly what removal does. Keep Lia stays under her thumb.
private struct RemoveConfirm: View {
    var model: CircleModel
    var who: String

    var body: some View {
        CircleSheet {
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

/// 11.5: How sharing works, in five short lines.
private struct SharingExplainer: View {
    var model: CircleModel

    var body: some View {
        CircleSheet {
            VStack(alignment: .leading, spacing: 0) {
                Text("How sharing works").textStyle(.title, Ink.navy).padding(.top, 22)
                    .accessibilityAddTraits(.isHeader)
                VStack(alignment: .leading, spacing: 16) {
                    line(.lock, "Only you can start sharing.")
                    line(.people, "Only the people you choose can follow your walk.")
                    line(.shield, "No one can request your location in SORA.")
                    line(.eyeoff, "Between walks, SORA doesn't share your location.")
                    line(.house, "When you end the walk or reach your door, sharing ends, and your circle's map disappears.")
                }
                .padding(.top, 18)
                PrimaryButton(title: "Done") { model.showExplainer(false) }
                    .padding(.top, 28)
            }
        }
    }

    private func line(_ icon: IconName, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Icon(name: icon, size: 24, color: Ink.body, lineWidth: 1.6)
            Text(text).textStyle(.body, Ink.body).fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}
