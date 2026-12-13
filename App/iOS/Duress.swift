import SwiftUI

// MARK: - Stopping an alert with her PIN, and the duress PIN (flow 4: 4.5, 4.5d; M4.5d)

/// The two equal ways to stop an alert (4.5): Use Face ID and Use PIN, side by side, so no one
/// watching can tell which she picks. At accessibility sizes they stack.
struct CancelChoices: View {
    var model: WalkModel
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let ax = typeSize.isAccessibilitySize
        let layout = ax ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: 12))
        layout {
            choice("Use Face ID", hint: "Stops the alert with Face ID.") { model.useFaceID() }
            choice("Use PIN", hint: "Stops the alert with your SORA PIN.") { model.usePIN() }
        }
    }

    private func choice(_ title: String, hint: String, action: @escaping () -> Void) -> some View {
        let ax = typeSize.isAccessibilitySize
        return Button(action: action) {
            Text(title)
                .textStyle(.cancelChoice, Ink.coralDeep)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, ax ? 32 : 16).padding(.vertical, ax ? 12 : 6)
                .frame(maxWidth: .infinity, minHeight: ax ? 64 : 48)
                .background(Capsule().fill(Color.white))
                .overlay(Capsule().strokeBorder(Ink.coral.opacity(0.25), lineWidth: 1))
                .contentShape(Capsule())
        }
        .buttonStyle(Pressable())
        .accessibilityHint(hint)
    }
}

/// Her SORA PIN, typed on a plain keypad. The real PIN and the duress PIN look and feel the same:
/// both close the pad and go back to the walk with "I'm OK sent to Mom & Lia". Only Mom and Lia's
/// phones know the difference.
struct PINPad: View {
    var model: WalkModel
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var shake: CGFloat = 0

    var body: some View {
        ZStack(alignment: .bottom) {
            Color(0x1B2A5E, 0.28).ignoresSafeArea()
                .onTapGesture { model.closePIN() }
                .accessibilityHidden(true)
            VStack(spacing: 0) {
                Capsule().fill(Color(0x1B2A5E, 0.20)).frame(width: 36, height: 5)
                    .padding(.top, 10)
                    .accessibilityHidden(true)
                Text("Enter your PIN").textStyle(.title, Ink.navy)
                    .padding(.top, 22)
                    .accessibilityAddTraits(.isHeader)
                Text("To stop the alert to \(model.circleNames)").textStyle(.body, Ink.body)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 6)
                dots
                    .padding(.top, 22)
                    .offset(x: shake)
                ZStack {
                    if model.pinWrong {
                        Text("Wrong PIN. The alert is still on.").textStyle(.metaTight, Ink.coralDeep)
                            .transition(.opacity)
                    }
                }
                .frame(minHeight: 18)
                .padding(.top, 10)
                .animation(.easeOut(duration: 0.2), value: model.pinWrong)
                keypad.padding(.top, 14)
                // For teammates trying it by hand; never in recorded stills or video.
                if Launch.demo.isEmpty {
                    Text("In this prototype, 1234 stops the alert and 0000 is your duress PIN.")
                        .textStyle(.metaTight, Ink.body)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 18)
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 34)
            .frame(width: 402)
            .background(Corners(tl: 32, tr: 32, br: 55, bl: 55).fill(Color.white.opacity(0.97)))
            .figmaShadow(Color(0x1B2A5E, 0.10), y: -8, blur: 32)
            .accessibilityAddTraits(.isModal)
        }
        .ignoresSafeArea()
        .onChange(of: model.pinWrong) { _, wrong in
            guard wrong else { return }
            withAnimation(.spring(duration: 0.08)) { shake = -10 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) { withAnimation(.spring(duration: 0.08)) { shake = 10 } }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) { withAnimation(.spring(duration: 0.2, bounce: 0.5)) { shake = 0 } }
        }
    }

    private var dots: some View {
        HStack(spacing: 20) {
            ForEach(0..<4, id: \.self) { i in
                let on = i < model.pinDigits.count
                Circle()
                    .fill(on ? Ink.navy : Color.clear)
                    .overlay(Circle().strokeBorder(Ink.navy, lineWidth: 1.5))
                    .frame(width: 14, height: 14)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(model.pinDigits.count) of 4 digits entered")
    }

    private var keypad: some View {
        let rows = [["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"], ["Cancel", "0", "Delete"]]
        return VStack(spacing: 14) {
            ForEach(rows, id: \.self) { row in
                HStack(spacing: 28) {
                    ForEach(row, id: \.self) { key in keyView(key) }
                }
            }
        }
    }

    @ViewBuilder private func keyView(_ key: String) -> some View {
        let size: CGFloat = typeSize.isAccessibilitySize ? 84 : 76
        if key == "Cancel" || key == "Delete" {
            Button {
                if key == "Cancel" { model.closePIN() } else { model.deletePIN() }
            } label: {
                Text(key).textStyle(.bodyMedium, Ink.navy)
                    .frame(width: size, height: size)
                    .contentShape(Rectangle())
            }
            .buttonStyle(Pressable())
        } else {
            Button { model.typePIN(key) } label: {
                Text(key).textStyle(.pinDigit, Ink.navy)
                    .frame(width: size, height: size)
                    .background(Circle().fill(Color(0x112E63, 0.06)))
                    .contentShape(Circle())
            }
            .buttonStyle(Pressable())
            .accessibilityLabel(key)
        }
    }
}

extension TextStyle {
    /// Use Face ID and Use PIN (4.5).
    static let cancelChoice = TextStyle(manrope: false, weight: .semibold, size: 17, lineHeight: 22, tracking: 0, relativeTo: .headline)
    static let pinDigit = TextStyle(manrope: true, semibold: true, size: 30, lineHeight: 36, tracking: 0, relativeTo: .title)
    /// M4.5d: "She canceled with her duress PIN…" and, bolder, "Don't call her…".
    static let duressLine = TextStyle(manrope: false, size: 15, lineHeight: 20, tracking: 0, relativeTo: .subheadline)
    static let duressWarn = TextStyle(manrope: false, weight: .semibold, size: 15, lineHeight: 20, tracking: 0, relativeTo: .subheadline)
}
