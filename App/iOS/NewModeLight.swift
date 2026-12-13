import SwiftUI

// MARK: - Modes, New mode (the light sheet, page 5.5)

private extension TextStyle {
    static let nmLabel = TextStyle(manrope: false, weight: .semibold, size: 13, lineHeight: 18, tracking: 0, relativeTo: .footnote)
    static let nmTitle = TextStyle(manrope: false, weight: .semibold, size: 17, lineHeight: 22, tracking: 0, relativeTo: .headline)
    static let nmField = TextStyle(manrope: false, size: 17, lineHeight: 22, tracking: 0, relativeTo: .body)
    static let nmSub = TextStyle(manrope: false, size: 15, lineHeight: 20, tracking: 0, relativeTo: .subheadline)
    static let nmLink = TextStyle(manrope: false, weight: .semibold, size: 15, lineHeight: 20, tracking: 0, relativeTo: .subheadline)
    static let nmFace = TextStyle(manrope: false, size: 13, lineHeight: 18, tracking: 0, relativeTo: .footnote)
}

/// New mode: a name, a glyph and a color, who walks with her, and three tools. Save mode keeps it.
/// Its state lives here until she saves.
struct NewModeSheet: View {
    var onClose: () -> Void
    var onSave: () -> Void

    @State private var name = "Late shift"
    @State private var glyph = 2
    @State private var color = 2
    @State private var walkers: Set<String> = ["mom"]
    @State private var checkIns = true
    @State private var quietWay = true
    @State private var localHelp = false

    private static let colors: [UInt32] = [0x3F52A8, 0xB4477F, 0x1F8A6A, 0x5B3FB5, 0xC77A1E]
    private static let colorNames = ["Blue", "Rose", "Green", "Violet", "Amber"]
    private static let people = [("mom", "Mom"), ("lia", "Lia"), ("ana", "Ana")]
    private let labelInk = Color(0x5A6180)
    private let mint = Color(0x17664F)

    private var chosen: Color { Color(Self.colors[color]) }

    var body: some View {
        ZStack(alignment: .top) {
            Color(0xF4F5FB).ignoresSafeArea()
            ScrollView {
                content
                    .padding(.horizontal, 20)
                    .padding(.top, 118)
                    .padding(.bottom, 132)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .ignoresSafeArea()
            topBar
            VStack {
                Spacer()
                Button {
                    Haptic.success()
                    onSave()
                } label: {
                    Text("Save mode").textStyle(.nmTitle, .white)
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .glassEffect(.regular.tint(mint.opacity(0.9)).interactive(), in: Capsule())
                .figmaShadow(Color(0x0B0D2E, 0.18), y: 6, blur: 18)
                .padding(.horizontal, 20)
                .padding(.bottom, 32)
            }
            .ignoresSafeArea()
        }
        .environment(\.colorScheme, .light)
    }

    private var topBar: some View {
        ZStack {
            Text("New mode").textStyle(.nmTitle, Ink.navy).accessibilityAddTraits(.isHeader)
            HStack {
                Button(action: onClose) {
                    Icon(name: .xmark, size: 18, color: Ink.navy, lineWidth: 1.6)
                        .frame(width: 44, height: 44)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .glassEffect(.regular.tint(Color.white.opacity(0.78)).interactive(), in: Circle())
                .accessibilityLabel("Close")
                Spacer()
            }
            .padding(.leading, 16)
        }
        .frame(height: 44)
        .padding(.top, 58)
        .padding(.bottom, 8)
        .frame(maxWidth: .infinity)
        .background(Color(0xF4F5FB, 0.96))
        .ignoresSafeArea()
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                label("Name")
                TextField("", text: $name)
                    .font(TextStyle.nmField.font)
                    .foregroundStyle(Ink.navy)
                    .tint(mint)
                    .padding(.horizontal, 16)
                    .frame(height: 48)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(.white))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color(0x1B2A5E, 0.10), lineWidth: 1))
                    .accessibilityLabel("Name")
            }
            VStack(alignment: .leading, spacing: 8) {
                label("Glyph")
                HStack(spacing: 12) {
                    ForEach(0..<5, id: \.self) { i in glyphButton(i) }
                }
                HStack(spacing: 14) {
                    ForEach(0..<Self.colors.count, id: \.self) { i in colorButton(i) }
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                label("Who walks with you")
                HStack(alignment: .top, spacing: 20) {
                    ForEach(Self.people, id: \.0) { person in faceButton(person.0, person.1) }
                    Button { PrototypeNote.show() } label: {
                        VStack(spacing: 6) {
                            Circle().fill(.white).frame(width: 36, height: 36)
                                .overlay(Icon(name: .plus, size: 18, color: Ink.navy, lineWidth: 1.5))
                            Text("Add").textStyle(.nmFace, labelInk)
                        }
                    }
                    .buttonStyle(Pressable())
                    .accessibilityLabel("Add someone")
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                label("Tools")
                VStack(spacing: 0) {
                    tool(.clock, "Check-ins", ["Every 10 min"], link: false, isOn: $checkIns)
                    Rectangle().fill(Color(0x1B2A5E, 0.08)).frame(height: 1)
                    tool(.eyeoff, "Quiet on my usual way", ["Bus to W 74 St", "Mom sees you only if you leave it"], link: true, isOn: $quietWay)
                    Rectangle().fill(Color(0x1B2A5E, 0.08)).frame(height: 1)
                    tool(.shield, "Local help", ["Numbers and a help phrase"], link: false, isOn: $localHelp)
                }
                .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(.white))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Color(0x1B2A5E, 0.10), lineWidth: 1))
            }
        }
    }

    private func label(_ text: String) -> some View {
        Text(text).textStyle(.nmLabel, labelInk).accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder private func glyphArt(_ i: Int, ink: Color) -> some View {
        switch i {
        case 0: Icon(name: .moon, size: 24, color: ink, filled: true, lineWidth: 1.75)
        case 1: Icon(name: .glass, size: 24, color: ink, filled: true, lineWidth: 1.75)
        case 2: Image(systemName: "bus").font(.system(size: 19, weight: .medium)).foregroundStyle(ink)
        case 3: Icon(name: .suitcase, size: 24, color: ink, filled: true, lineWidth: 1.75)
        default: Icon(name: .heart, size: 24, color: ink, filled: true, lineWidth: 1.75)
        }
    }

    private func glyphButton(_ i: Int) -> some View {
        let on = glyph == i
        return Button { withAnimation(.easeOut(duration: 0.2)) { glyph = i } } label: {
            Circle().fill(on ? chosen : .white)
                .overlay(Circle().strokeBorder(on ? Color.clear : Color(0x1B2A5E, 0.10), lineWidth: 1))
                .frame(width: 52, height: 52)
                .overlay(glyphArt(i, ink: on ? .white : Ink.navy))
                .figmaShadow(on ? chosen.opacity(0.30) : .clear, y: 4, blur: 10)
        }
        .buttonStyle(Pressable())
        .accessibilityLabel(["Moon", "Glass", "Bus", "Suitcase", "Heart"][i])
        .accessibilityAddTraits(on ? [.isSelected] : [])
    }

    private func colorButton(_ i: Int) -> some View {
        let on = color == i
        let c = Color(Self.colors[i])
        return Button { withAnimation(.easeOut(duration: 0.2)) { color = i } } label: {
            Circle().fill(c).frame(width: 32, height: 32)
                .overlay { if on { Circle().strokeBorder(.white, lineWidth: 3) } }
                .overlay { if on { Circle().stroke(c.opacity(0.55), lineWidth: 2).padding(-1) } }
                .frame(width: 44, height: 44)
                .contentShape(Circle())
        }
        .buttonStyle(Pressable())
        .padding(.horizontal, -6)
        .padding(.vertical, -6)
        .accessibilityLabel(Self.colorNames[i])
        .accessibilityAddTraits(on ? [.isSelected] : [])
    }

    private func faceButton(_ who: String, _ name: String) -> some View {
        let on = walkers.contains(who)
        return Button {
            withAnimation(.easeOut(duration: 0.2)) {
                if on { walkers.remove(who) } else { walkers.insert(who) }
            }
        } label: {
            VStack(spacing: 6) {
                Face(name: who == "ana" ? "ana-close" : who, size: 36, ring: on ? 2.5 : 0, ringColor: chosen, shadow: false)
                    .opacity(on ? 1 : 0.55)
                    .frame(width: 41, height: 41)
                Text(name).textStyle(on ? .nmLabel : .nmFace, on ? Ink.navy : labelInk)
            }
        }
        .buttonStyle(Pressable())
        .accessibilityLabel(name)
        .accessibilityAddTraits(on ? [.isSelected] : [])
    }

    private func tool(_ icon: IconName, _ title: String, _ lines: [String], link: Bool, isOn: Binding<Bool>) -> some View {
        HStack(spacing: 12) {
            Circle().fill(Color(0xD6F0E5)).frame(width: 32, height: 32)
                .overlay(Icon(name: icon, size: 18, color: mint, lineWidth: 1.5))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).textStyle(.nmTitle, Ink.navy)
                ForEach(lines, id: \.self) { line in
                    Text(line).textStyle(.nmSub, labelInk).fixedSize(horizontal: false, vertical: true)
                }
                if link {
                    Button { PrototypeNote.show() } label: {
                        Text("Change").textStyle(.nmLink, mint)
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Toggle("", isOn: isOn)
                .labelsHidden()
                .tint(Color(0x34C759))
                .accessibilityLabel(title)
        }
        .padding(.leading, 14).padding(.trailing, 16).padding(.vertical, 12)
    }
}

// MARK: - Demo

@MainActor
@Observable
final class NewModeDemoModel {
    let director = Director()
    func takeOver() { director.stop() }
}

/// The sheet on its own, for the demo. Close and Save only stop the demo.
struct NewModeDemoHost: View {
    var model: NewModeDemoModel
    var body: some View {
        NewModeSheet(onClose: { model.takeOver() }, onSave: { model.takeOver() })
            .simultaneousGesture(TapGesture().onEnded { model.takeOver() })
    }
}

extension PhoneDemos {
    /// The light New mode sheet, as drawn (the board "Modes, New mode").
    static func newModeLight(_ m: NewModeDemoModel) -> [Cue] {
        let d = m.director
        var cues: [Cue] = []
        func at(_ t: Double, _ a: @escaping () -> Void) { cues.append(Cue(t: t, action: a)) }
        at(0) { d.time("10:45") }
        at(1.2) { d.shot("NM-light") }
        at(2.2) { d.end() }
        return cues
    }
}
