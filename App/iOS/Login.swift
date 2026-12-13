import SwiftUI

// MARK: - Login (Login, Nightwalk and Login, Midnight on page 5.4)

/// The login demo's state: which ground is up. The screen itself only needs `midnight`.
@MainActor
@Observable
final class LoginModel {
    var midnight = false
    let director = Director()

    func takeOver() { director.stop() }
}

private extension TextStyle {
    /// Her line under the wordmark: DM Sans Medium 20/28.
    static let loginLine = TextStyle(manrope: false, weight: .medium, size: 20, lineHeight: 28, tracking: 0, relativeTo: .title3)
}

/// Login: the wordmark and her line over a faint street with one porch light, then Sign in and
/// I don't have an account. Nightwalk's periwinkle sky, or Midnight's deep navy.
struct LoginScreen: View {
    var midnight: Bool
    var onSignIn: () -> Void

    var body: some View {
        ZStack(alignment: .top) {
            LoginGround(midnight: midnight)
            VStack(spacing: 0) {
                // The wordmark's glyphs sit in the 84 pt line box at 236.
                Image("wordmark")
                    .renderingMode(.template)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 172, height: 54)
                    .foregroundStyle(.white)
                    .shadow(color: midnight ? Color(0x8FA2FF, 0.35) : Color.white.opacity(0.28), radius: 15)
                    .frame(height: 84)
                    .padding(.top, 236)
                    .accessibilityLabel("Sora")
                    .accessibilityAddTraits(.isHeader)
                Text("SORA does not surveil.\nIt accompanies.")
                    .textStyle(.loginLine, .white)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 18)
                    .padding(.horizontal, 24)
                Spacer(minLength: 24)
                VStack(spacing: 12) {
                    Button(action: onSignIn) {
                        Text("Sign in")
                            .textStyle(.button, midnight ? Color(0x141A3C) : Color(0x2E3A8C))
                            .frame(maxWidth: .infinity, minHeight: 56)
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .glassEffect(.regular.tint(Color.white.opacity(midnight ? 0.94 : 0.97)).interactive(), in: Capsule())
                    .figmaShadow(Color(0x10183F, midnight ? 0.40 : 0.22), y: 10, blur: 26)
                    Button { PrototypeNote.show() } label: {
                        Text("I don't have an account")
                            .textStyle(.button, .white)
                            .frame(maxWidth: .infinity, minHeight: 56)
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .glassEffect(.regular.tint(Color(0x141A3C, midnight ? 0.55 : 0.24)).interactive(), in: Capsule())
                    .overlay(
                        Capsule().strokeBorder(LinearGradient(colors: [Color.white.opacity(0.22), Color.white.opacity(0.04)],
                                                              startPoint: .top, endPoint: .bottom), lineWidth: 1)
                            .allowsHitTesting(false)
                    )
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 34)
            }
            .frame(width: 402, height: 874)
        }
        .frame(width: 402, height: 874)
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 0.5), value: midnight)
    }
}

/// The sky, its violet glow, the faint street and the porch light.
private struct LoginGround: View {
    var midnight: Bool

    var body: some View {
        ZStack(alignment: .topLeading) {
            LinearGradient(stops: midnight
                           ? [.init(color: Color(0x070B24), location: 0), .init(color: Color(0x111743), location: 0.55),
                              .init(color: Color(0x191D55), location: 1)]
                           : [.init(color: Color(0x4A5FC0), location: 0), .init(color: Color(0x5763C3), location: 0.55),
                              .init(color: Color(0x5F5DC0), location: 1)],
                           startPoint: .top, endPoint: .bottom)
            // The street, faint: the walk sheet's map under a wash, from 297 down.
            FaintStreet()
                .overlay(midnight ? Color(0x070B24, 0.25) : Color(0x2B347E, 0.25))
                .frame(width: 638, height: 958)
                .offset(x: -167, y: 297)
                .opacity(midnight ? 0.30 : 0.42)
            // The sky over the street, which lets the street through lower down.
            LinearGradient(stops: midnight
                           ? [.init(color: Color(0x070B24), location: 0), .init(color: Color(0x0B1030, 0.95), location: 0.36),
                              .init(color: Color(0x111743, 0.25), location: 0.60), .init(color: Color(0x191D55, 0.45), location: 0.86),
                              .init(color: Color(0x191D55, 0.70), location: 1)]
                           : [.init(color: Color(0x4A5FC0), location: 0), .init(color: Color(0x5060C1, 0.95), location: 0.36),
                              .init(color: Color(0x5763C3, 0.22), location: 0.60), .init(color: Color(0x5F5DC0, 0.45), location: 0.86),
                              .init(color: Color(0x5F5DC0, 0.70), location: 1)],
                           startPoint: .top, endPoint: .bottom)
                .frame(width: 402, height: 874)
            glow(midnight ? [Color(0x7B5FD0, 0.42), Color(0x5B4FC0, 0.18), Color(0x9C82E8, 0)]
                          : [Color(0xB88AE6, 0.62), Color(0x9C82E8, 0.26), Color(0x9C82E8, 0)],
                 x: -149, y: 90, w: 700, h: 640)
            // The porch light: its pool on the street, its glow, then the lamp.
            glow([Color(0xFFD9A8, midnight ? 0.20 : 0.26), Color(0xFFD9A8, 0)], x: 177, y: 624, w: 150, h: 50)
            glow([Color(0xFFC27E, midnight ? 0.40 : 0.50), Color(0xFFC98A, midnight ? 0.12 : 0.16), Color(0xFFC98A, 0)],
                 x: 197, y: 581, w: 110, h: 110)
            Ellipse()
                .fill(RadialGradient(stops: [.init(color: Color(0xFFF6EA), location: 0), .init(color: Color(0xFFF1DC, 0.9), location: 0.55),
                                             .init(color: Color(0xFFF1DC, 0), location: 1)],
                                     center: .center, startRadius: 0, endRadius: 7))
                .frame(width: 14, height: 14)
                .offset(x: 245, y: 629)
        }
        .frame(width: 402, height: 874, alignment: .topLeading)
        .clipped()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func glow(_ colors: [Color], x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat) -> some View {
        Ellipse()
            .fill(EllipticalGradient(colors: colors, center: .center, startRadiusFraction: 0, endRadiusFraction: 0.5))
            .frame(width: w, height: h)
            .offset(x: x, y: y)
    }
}

/// A Manhattan street grid in pale lines, standing in for the walk sheet's map picture: avenues
/// run up to the right, streets cross them, and the park's edge curves along the left.
private struct FaintStreet: View {
    var body: some View {
        Canvas { ctx, size in
            ctx.translateBy(x: size.width / 2, y: size.height / 2)
            ctx.rotate(by: .degrees(-29))
            let span = max(size.width, size.height) * 1.2
            let line = Color(0xE9EDFF)
            // Avenues every 74 pt, streets every 22 pt.
            var x = -span
            while x <= span {
                var p = Path(); p.move(to: CGPoint(x: x, y: -span)); p.addLine(to: CGPoint(x: x, y: span))
                ctx.stroke(p, with: .color(line.opacity(0.55)), lineWidth: 4)
                x += 74
            }
            var y = -span
            while y <= span {
                var p = Path(); p.move(to: CGPoint(x: -span, y: y)); p.addLine(to: CGPoint(x: span, y: y))
                ctx.stroke(p, with: .color(line.opacity(0.35)), lineWidth: 2.2)
                y += 22
            }
        }
        .overlay(alignment: .topLeading) {
            // The park's edge: a soft band along the left of the street.
            Path { p in
                p.move(to: CGPoint(x: 150, y: 0))
                p.addCurve(to: CGPoint(x: 210, y: 560), control1: CGPoint(x: 120, y: 200), control2: CGPoint(x: 240, y: 380))
            }
            .stroke(Color(0xE9EDFF, 0.4), lineWidth: 10)
        }
    }
}

/// Login's demo host: the screen with the demo's ground, stopping the demo at a touch.
struct LoginRoot: View {
    @Bindable var model: LoginModel
    var onSignIn: () -> Void

    var body: some View {
        LoginScreen(midnight: model.midnight) {
            model.takeOver()
            onSignIn()
        }
        .simultaneousGesture(TapGesture().onEnded { model.takeOver() })
    }
}

extension PhoneDemos {
    /// Login, Nightwalk, then the same screen on Midnight's ground.
    static func login(_ m: LoginModel) -> [Cue] {
        let d = m.director
        var cues: [Cue] = []
        func at(_ t: Double, _ a: @escaping () -> Void) { cues.append(Cue(t: t, action: a)) }
        func shot(_ t: Double, _ name: String) { at(t) { d.shot(name) } }
        at(0) { d.time("10:28"); m.midnight = false }
        shot(1.2, "Login")
        at(2.2) { withAnimation(.easeInOut(duration: 0.5)) { m.midnight = true } }
        shot(3.4, "Login-midnight")
        at(4.4) { d.end() }
        return cues
    }
}
