import SwiftUI

// MARK: - 2.1 Pick who walks with you

struct PickSheet: View {
    var model: WalkModel

    var body: some View {
        VStack(spacing: 0) {
            Spacer()
            VStack(alignment: .leading, spacing: 0) {
                Capsule().fill(Color(0x1B2A5E, 0.15)).frame(width: 36, height: 5)
                    .frame(maxWidth: .infinity).padding(.top, 10)
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Walk home").textStyle(.section, Ink.navy)
                        Text("From \(model.fromLabel)").textStyle(.meta, Ink.body)
                    }
                    Spacer()
                    Button {} label: { Text("Change").textStyle(.bodyMedium, Ink.body) }
                        .buttonStyle(Pressable())
                        .accessibilityHint("Pick another place to walk to.")
                }
                .padding(.top, 15)
                // Both tiles take the taller one's height, so their titles stay aligned when a note wraps.
                HStack(alignment: .top, spacing: 10) {
                    routeTile(selected: true, time: "13 min", via: Route.via, icon: .store, note: model.placesNote, noteColor: Ink.placeInk)
                        .frame(width: 173)
                    routeTile(selected: false, time: Route.altTime, via: Route.altVia, icon: .museum, note: "Fewer open places", noteColor: Ink.body)
                        .frame(width: 171)
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 18)
                Text("Who walks with you").textStyle(.pillTitle, Ink.navy).padding(.top, 18)
                HStack(spacing: 18) {
                    pick("mom", "Mom", selected: model.pickedMom) { model.togglePick("mom") }
                    pick("lia", "Lia", selected: model.pickedLia) { model.togglePick("lia") }
                    pick("ana", "Ana", selected: false) {}
                    VStack(spacing: 8) {
                        Circle().fill(Ink.tile).frame(width: 56, height: 56)
                            .overlay(Icon(name: .plus, size: 24, color: Ink.navy, lineWidth: 1.8))
                        Text("Add").textStyle(.meta, Ink.navy).fixedSize()
                    }
                    .frame(width: 56)
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(.isButton)
                }
                .padding(.top, 14)
                Text("Only \(namesSentence), and only until you're home.")
                    .textStyle(.meta, Ink.body)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 12)
                PrimaryButton(title: model.pickedNames.isEmpty ? "Choose who walks with you" : "Start walk with \(model.pickedNames)",
                              hint: "Sharing and directions start now.") { model.homeB1 ? model.startFromPick() : model.startWalk() }
                    .disabled(model.pickedNames.isEmpty)
                    .padding(.top, 14)
                    .padding(.bottom, 35)
            }
            .padding(.horizontal, 24)
            .frame(width: 402)
            .background(Corners(tl: 32, tr: 32, br: 55, bl: 55).fill(Ink.sheetSolid))
            .figmaShadow(Color(0x1B2A5E, 0.1), y: -8, blur: 32)
        }
        .ignoresSafeArea()
    }

    private var namesSentence: String {
        switch (model.pickedMom, model.pickedLia) {
        case (true, true): return "Mom and Lia see you"
        case (true, false): return "Mom sees you"
        case (false, true): return "Lia sees you"
        default: return "the people you pick see you"
        }
    }

    private func routeTile(selected: Bool, time: String, via: String, icon: IconName, note: String, noteColor: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(time).textStyle(.section, Ink.navy)
                Spacer()
                if selected {
                    Circle().fill(Ink.periwinkle).frame(width: 22, height: 22)
                        .overlay(Icon(name: .check, size: 14, color: .white, lineWidth: 1.3))
                }
            }
            Text(via).textStyle(.meta, Ink.body)
            HStack(spacing: 5) {
                Icon(name: icon, size: 15, color: noteColor, lineWidth: 1.5)
                Text(note).textStyle(.meta, noteColor).fixedSize(horizontal: false, vertical: true)
            }
            .frame(minHeight: 24)
        }
        .padding(.horizontal, selected ? 16 : 14)
        .padding(.vertical, selected ? 16 : 14)
        .frame(maxWidth: .infinity, minHeight: 100, maxHeight: .infinity, alignment: .topLeading)
        .background {
            let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
            if selected {
                shape.fill(.white).overlay(shape.strokeBorder(Ink.periwinkle, lineWidth: 2)).floatShadow()
            } else {
                shape.fill(Ink.tile)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
    }

    private func pick(_ photo: String, _ name: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                ZStack {
                    Face(name: photo, size: 52, ring: 2, shadow: false)
                    if selected {
                        Circle().strokeBorder(Ink.periwinkle, lineWidth: 2.5).frame(width: 64, height: 64)
                        Circle().fill(Ink.love).frame(width: 18, height: 18)
                            .overlay(Icon(name: .heart, size: 12, color: .white, filled: true, lineWidth: 1.3))
                            .overlay(Circle().strokeBorder(Ink.sheetSolid, lineWidth: 2).padding(-2))
                            .offset(x: 19 + 2, y: 19 + 2)
                    }
                }
                .frame(width: 56, height: 56)
                Text(name).textStyle(.meta, Ink.navy).fixedSize()
            }
            .frame(width: 56)
        }
        .buttonStyle(Pressable())
        .accessibilityLabel(name)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityHint(selected ? "Walks with you. Tap to leave out." : "Tap to walk with them.")
    }
}
