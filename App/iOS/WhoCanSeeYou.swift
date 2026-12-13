import SwiftUI
import CoreLocation

// MARK: - Shared safety settings (You, and Who can see you)

/// Her protections. They apply to every walk, not just this one, so You (board 17) and Who can see
/// you (board 18) read and change the same values.
@MainActor
@Observable
final class SafetySettings {
    static let shared = SafetySettings()
    /// When on, people following her walk see an area within 200 m, not her door (18.4).
    var homePrivacy = false
    var duressPIN = true
    var checkInMinutes = 5
    var doubleTap = true
    var showWhoWalks = true
}

// MARK: - Sheet chrome shared by Your circle, Who can see you and You

/// The white sheet that rises over a dimmed screen: a grabber, 24 pt sides, 34 pt above the bottom.
struct SoraSheet<Content: View>: View {
    var sides: CGFloat = 24
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 0) {
            Capsule().fill(Color(0x1B2A5E, 0.20)).frame(width: 36, height: 5)
                .padding(.top, 10)
                .accessibilityHidden(true)
            content
        }
        .padding(.horizontal, sides)
        .padding(.bottom, 34)
        .frame(width: 402)
        .background(Corners(tl: 32, tr: 32, br: 55, bl: 55).fill(Color.white.opacity(0.97)))
        .figmaShadow(Color(0x1B2A5E, 0.10), y: -8, blur: 32)
        .accessibilityAddTraits(.isModal)
    }
}

struct SheetCloseButton: View {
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

/// How sharing works, in five short lines (11.5), from Your circle and from You.
struct HowSharingWorksSheet: View {
    var onDone: () -> Void

    var body: some View {
        SoraSheet {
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
                PrimaryButton(title: "Done") { onDone() }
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

extension TextStyle {
    static let sheetSection = TextStyle(manrope: true, size: 17, lineHeight: 22, tracking: 0, relativeTo: .headline)
    static let sheetSub = TextStyle(manrope: false, size: 15, lineHeight: 20, tracking: 0, relativeTo: .subheadline)
    static let sheetSmall = TextStyle(manrope: false, size: 13, lineHeight: 18, tracking: 0, relativeTo: .footnote)
    static let sheetAction = TextStyle(manrope: false, weight: .semibold, size: 15, lineHeight: 20, tracking: 0, relativeTo: .subheadline)
}

/// A grouped list row's switch, in the boards' periwinkle.
struct SafetyToggle: View {
    var title: String
    var detail: String?
    @Binding var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn) {
            VStack(alignment: .leading, spacing: 0) {
                Text(title).textStyle(.bodyMedium, Ink.navy)
                if let detail {
                    Text(detail).textStyle(.sheetSmall, Ink.body).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .tint(Ink.periwinkle)
        .padding(.leading, 16).padding(.trailing, 12).padding(.vertical, 9)
        .frame(minHeight: 58)
    }
}

/// A grouped list row that opens its own screen: a title, a line, an optional value and a chevron.
struct SafetyLinkRow: View {
    var title: String
    var detail: String?
    var value: String?
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(title).textStyle(.bodyMedium, Ink.navy)
                    if let detail {
                        Text(detail).textStyle(.sheetSmall, Ink.body).fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer(minLength: 0)
                if let value { Text(value).textStyle(.body, Ink.body) }
                Icon(name: .chevron, size: 16, color: Ink.meta, lineWidth: 1.17)
            }
            .padding(.leading, 16).padding(.trailing, 12).padding(.vertical, 9)
            .frame(minHeight: 58)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct GroupedList<Content: View>: View {
    var radius: CGFloat = 24
    @ViewBuilder var content: Content
    var body: some View {
        VStack(spacing: 0) { content }
            .background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(Color(0x112E63, 0.05)))
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
    }
}

struct ListRule: View {
    var inset: CGFloat = 16
    var body: some View {
        Rectangle().fill(Color(0x1B2A5E, 0.08)).frame(height: 1).padding(.leading, inset)
            .accessibilityHidden(true)
    }
}

// MARK: - 18.2 Who can see you

/// During a walk, the line that says who can see her opens one sheet: who sees her now, who opened
/// her walk, and her protections, with Quick exit at the top and Stop sharing with everyone at the
/// bottom. It rises in 350 ms over a dimmed map; a tap on the map closes it.
struct WhoCanSeeYouSheet: View {
    var model: WalkModel
    @Bindable private var safety = SafetySettings.shared
    @Environment(\.dynamicTypeSize) private var typeSize

    private let opened: [(who: String, time: String)] = [("mom", "10:29 PM"), ("lia", "10:31 PM")]

    var body: some View {
        ZStack(alignment: .bottom) {
            Color(0x1B2A5E, 0.30).ignoresSafeArea()
                .onTapGesture { model.closeWho() }
                .accessibilityHidden(true)
            SoraSheet(sides: 20) {
                ScrollView {
                    content.padding(.top, 10)
                }
                .scrollDisabled(!typeSize.isAccessibilitySize)
                .frame(height: 719)
            }
        }
        .ignoresSafeArea()
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            Text("Quick exit hides SORA at once. Sharing continues.").textStyle(.sheetSmall, Ink.body)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 6)
            if !model.circle.isEmpty {
                section("Live location").padding(.top, 12)
                GroupedList {
                    ForEach(Array(model.circle.enumerated()), id: \.element) { i, who in
                        if i > 0 { ListRule(inset: 64) }
                        person(who, safety.homePrivacy ? "Live location · door hidden" : "Exact location · until home") {
                            model.removeFromWalk(who)
                        }
                        .transition(.opacity)
                    }
                }
                .padding(.top, 6)
            }
            if !model.alertsOnly.isEmpty {
                section("Alerts only").padding(.top, 12)
                GroupedList {
                    ForEach(model.alertsOnly, id: \.self) { who in
                        person(who, "Gets alerts, never your location") { model.removeAlertsOnly(who) }
                            .transition(.opacity)
                    }
                }
                .padding(.top, 6)
            }
            section("Who opened your walk").padding(.top, 12)
            GroupedList {
                ForEach(Array(opened.enumerated()), id: \.offset) { i, entry in
                    if i > 0 { ListRule() }
                    HStack(spacing: 12) {
                        Text(name(entry.who)).textStyle(.bodyMedium, Ink.navy)
                        Spacer(minLength: 0)
                        Text("Opened at \(entry.time)").textStyle(.sheetSub, Ink.body)
                    }
                    .padding(.horizontal, 16)
                    .frame(minHeight: 44)
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(.top, 6)
            section("Protections").padding(.top, 12)
            Text("These apply to every walk, not just this one.").textStyle(.sheetSmall, Ink.body)
                .fixedSize(horizontal: false, vertical: true)
            GroupedList {
                SafetyToggle(title: "Home privacy", detail: "When on, viewers see an area, not your door", isOn: $safety.homePrivacy)
                ListRule()
                SafetyLinkRow(title: "Duress PIN", detail: "Looks canceled. SORA keeps sending it.", value: safety.duressPIN ? "On" : "Off") {
                    model.openSafety(.duress)
                }
                ListRule()
                SafetyLinkRow(title: "Safety reset", detail: "Remove everyone, sign out other devices") {
                    model.openSafety(.reset)
                }
            }
            .padding(.top, 6)
            Button { model.stopSharingWithEveryone() } label: {
                Text("Stop sharing with everyone").textStyle(.button, Ink.coralInk)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 27)
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .background(Capsule().fill(Ink.coralWash))
                    .contentShape(Capsule())
            }
            .buttonStyle(Pressable())
            .padding(.top, 16)
            .accessibilityHint("Everyone stops seeing this walk at once.")
        }
        .animation(.easeOut(duration: 0.2), value: model.circle)
        .animation(.easeOut(duration: 0.2), value: model.alertsOnly)
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 0) {
                Text("Who can see you").textStyle(.title, Ink.navy)
                    .accessibilityAddTraits(.isHeader)
                Text("Only for this walk").textStyle(.sheetSub, Ink.body)
            }
            Spacer(minLength: 0)
            Button { model.quickExitNow() } label: {
                HStack(spacing: 6) {
                    Icon(name: .xmark, size: 14, color: Ink.navy, lineWidth: 1.4)
                    Text("Quick exit").textStyle(.sheetAction, Ink.navy)
                }
                .padding(.horizontal, 22)
                .frame(minHeight: 44)
                .background(Capsule().fill(Color(0x112E63, 0.07)))
                .contentShape(Capsule())
            }
            .buttonStyle(Pressable())
            .accessibilityHint("Hides SORA at once. Sharing continues.")
        }
    }

    private func section(_ title: String) -> some View {
        Text(title).textStyle(.sheetSection, Ink.navy)
            .accessibilityAddTraits(.isHeader)
    }

    private func name(_ who: String) -> String {
        who == "mom" ? "Mom" : (who == "lia" ? "Lia" : who.capitalized)
    }

    private func person(_ who: String, _ detail: String, remove: @escaping () -> Void) -> some View {
        HStack(spacing: 12) {
            Face(name: who == "ana" ? "ana-close" : who, size: 36, ring: 2)
            VStack(alignment: .leading, spacing: 0) {
                Text(name(who)).textStyle(.personName, Ink.navy)
                Text(detail).textStyle(.sheetSmall, Ink.body).fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
            Spacer(minLength: 0)
            Button(action: remove) {
                Text("Remove").textStyle(.sheetAction, Ink.coralInk)
                    .padding(.horizontal, 10)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(Pressable())
            .accessibilityLabel("Remove \(name(who))")
            .accessibilityHint("Their access ends at once. SORA won't notify them.")
        }
        .padding(.leading, 12).padding(.trailing, 8)
        .frame(minHeight: 52)
    }
}

// MARK: - 18.3 Quick exit

/// Quick exit hides SORA at once behind a plain screen: no animation, the swap happens in one
/// frame, and sharing continues. In the prototype a tap stands in for reopening SORA, which asks
/// for Face ID first.
struct QuickExitScreen: View {
    var reopening: Bool
    var onReopen: () -> Void

    var body: some View {
        ZStack {
            Color(0xF2F2F7).ignoresSafeArea()
            if reopening {
                FaceIDHUD().transition(.opacity)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { onReopen() }
        .accessibilityElement()
        .accessibilityLabel("Plain screen")
        .accessibilityHint("Double-tap to reopen SORA. It asks for Face ID first.")
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: - 18.4 Home privacy on Mom's map

/// With Home privacy on, Mom sees Mei arrive somewhere inside an area around her home: a dashed
/// circle, offset so neither its centre nor the route gives away her door. The route stops at its edge.
struct ArrivalArea: View {
    static let size = CGSize(width: 176, height: 182)
    /// Where the area's centre sits in this view.
    static let anchor = CGPoint(x: 0.5, y: 97 / 182)

    var body: some View {
        ZStack(alignment: .top) {
            Circle()
                .fill(Color(0xE6E9F6))
                .overlay(Circle().strokeBorder(Color(0x4558BF, 0.9), style: StrokeStyle(lineWidth: 2, dash: [6, 4])))
                .frame(width: 168, height: 168)
                .padding(.top, 13)
            Text("Approximate arrival area").textStyle(.chipLabel, Ink.navy)
                .padding(.horizontal, 8)
                .frame(height: 26)
                .background(Capsule().fill(Color.white))
                .floatShadow()
        }
        .frame(width: Self.size.width, height: Self.size.height, alignment: .top)
        .accessibilityHidden(true)
    }

    /// The area's centre for tonight's walk: about 60 m east and 28 m north of her door, 150 m across
    /// the board's frame. Neither the centre nor the edge sits on her door.
    static var center: CLLocationCoordinate2D {
        let home = Route.home
        return .init(latitude: home.latitude + 28.4 / 110_574,
                     longitude: home.longitude + 60.4 / (111_320 * cos(home.latitude * .pi / 180)))
    }
}
