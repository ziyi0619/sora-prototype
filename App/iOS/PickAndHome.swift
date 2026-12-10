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
                        Text("To 122 W 84th St · from \(model.fromLabel)").textStyle(.meta, Ink.body)
                    }
                    Spacer()
                    Button {} label: { Text("Change").textStyle(.bodyMedium, Ink.body) }
                        .buttonStyle(Pressable())
                        .accessibilityHint("Pick another place to walk to.")
                }
                .padding(.top, 15)
                HStack(alignment: .top, spacing: 10) {
                    routeTile(selected: true, time: "13 min", via: "Via Amsterdam", icon: .store, note: model.placesNote, noteColor: Ink.placeInk)
                        .frame(width: 173)
                    routeTile(selected: false, time: "12 min", via: "Via Columbus", icon: .museum, note: "Quiet by the museum", noteColor: Ink.body)
                        .frame(width: 171)
                }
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
                              hint: "Sharing and directions start now.") { model.startWalk() }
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
        .frame(minHeight: 100, alignment: .top)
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

// MARK: - 1.3 Tonight's walk

/// Behind the map: the dusk ground and the white card the map folds into.
struct HomeSafeGround: View {
    var model: WalkModel

    var body: some View {
        ZStack(alignment: .topLeading) {
            if model.commute {
                LinearGradient(stops: [.init(color: Color(0xDCF3EA), location: 0), .init(color: Color(0xE6EFF6), location: 0.5),
                                       .init(color: Color(0xE4EAFC), location: 1)], startPoint: .top, endPoint: .bottom)
            } else {
                LinearGradient(stops: [.init(color: Color(0xF7E3F1), location: 0), .init(color: Color(0xECE6FA), location: 0.45),
                                       .init(color: Color(0xE4EAFC), location: 1)], startPoint: .top, endPoint: .bottom)
            }
            RoundedRectangle(cornerRadius: 24, style: .continuous).fill(.white)
                .frame(width: 354, height: 256)
                .floatShadow()
                .offset(x: 24, y: 352)
        }
        .frame(width: 402, height: 874, alignment: .topLeading)
        .ignoresSafeArea()
    }
}

/// Over the map: Home safe!, the faces, the card's words, and Send love back.
struct HomeSafeContent: View {
    var model: WalkModel

    var body: some View {
        ZStack(alignment: .topLeading) {
            Circle()
                .fill(RadialGradient(colors: [model.commute ? Color(0x36B98F, 0.22) : Ink.periwinkle.opacity(0.16), .clear], center: .center, startRadius: 0, endRadius: 140))
                .frame(width: 280, height: 280)
                .offset(x: 60, y: 38)
            Circle().fill(.white).frame(width: 44, height: 44)
                .overlay(Icon(name: .house, size: 24, color: Ink.navy, cut: .white, filled: true, lineWidth: 1.8))
                .figmaShadow(Color(0x1B2A5E, 0.12), y: 2, blur: 6)
                .offset(x: 178, y: 92)
            Face(name: "mom", size: 50, ring: 2.5).offset(x: 110.5, y: 188.5)
            if model.circle.contains("lia") { Face(name: "lia", size: 50, ring: 2.5).offset(x: 234.5, y: 158.5) }
            Face(name: "mei", size: 72, ring: 3).offset(x: 161, y: 139)
            // Mom's love: one heart rises from her face.
            Icon(name: .heart, size: model.heartFromMom ? 28 : 12, color: Ink.love, filled: true, lineWidth: 1.3)
                .offset(x: model.heartFromMom ? 96 : 132, y: model.heartFromMom ? 104 : 210)
                .opacity(model.heartFromMom ? 1 : 0)

            VStack(spacing: 8) {
                Text("Home safe!").textStyle(.display, Ink.navy)
                Text("\(model.homeSafeTime) · 13 min with \(model.circleNames)").textStyle(.body, Ink.body)
            }
            .frame(width: 402)
            .offset(y: 276)
            .accessibilityElement(children: .combine)

            // The card's words under its map.
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Tonight's walk").textStyle(.button, Ink.navy)
                    Spacer()
                    Text("0.7 mi").textStyle(.button, Ink.navy)
                    Text("· 13 min").textStyle(.meta, Ink.body)
                }
                HStack(spacing: 6) {
                    Icon(name: .eyeoff, size: 14, color: Ink.meta, lineWidth: 1.3)
                    Text("Only on your phone · gone in 24 hours").textStyle(.meta, Ink.body)
                }
            }
            .frame(width: 326)
            .offset(x: 38, y: 544)
            .accessibilityElement(children: .combine)

            HStack(spacing: 10) {
                ZStack(alignment: .leading) {
                    Face(name: "mom", size: 20, ring: 1.5, shadow: false)
                    if model.circle.contains("lia") {
                        Face(name: "lia", size: 20, ring: 1.5, shadow: false).padding(2).background(Circle().fill(Color(0xEEE8F8))).offset(x: 12)
                    }
                }
                .opacity(0.8)
                .frame(width: 39, alignment: .leading)
                VStack(alignment: .leading, spacing: 0) {
                    Text("\(model.circleNames) can't see you now").textStyle(.body, Ink.navy)
                    Text(model.homeSafeTime).textStyle(.meta, Ink.body)
                }
            }
            .offset(x: 70, y: 624)
            .accessibilityElement(children: .combine)

            PrimaryButton(title: "Send love back", hint: "Sends a heart to Mom and Lia.") { model.sendLoveBack() }
                .frame(width: 354)
                .offset(x: 24, y: 742)
            Button { model.done() } label: {
                Text("Done").textStyle(.button, Ink.navy).frame(width: 120, height: 44)
            }
            .buttonStyle(Pressable())
            .offset(x: 141, y: 801)
        }
        .frame(width: 402, height: 874, alignment: .topLeading)
        .ignoresSafeArea()
        .animation(.easeOut(duration: 1.2), value: model.heartFromMom)
    }
}
