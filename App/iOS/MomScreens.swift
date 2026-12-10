import SwiftUI

/// Mom's phone: the invite on her Lock Screen, Mei's walk, the alerts, and Mei is home.
@MainActor
@Observable
final class MomModel: MapDriving {
    enum Screen: Equatable { case lockInvite, watching, home }
    enum Card: Equatable { case none, help, missed }

    var screen: Screen = .watching
    var mapPreset: MapPreset = .start
    var progress: Double = Route.atStart
    var theme: Theme = .day
    var routeDrawn: Double = 0
    var arriving = false
    var card: Card = .none
    var pillTitle = "Mei · 13 min · home 10:42 PM"
    var toast: WalkModel.Toast?
    var clock = "10:29"
    var loveSent = false
    let director = Director()

    var mapFolded: Bool { false }
    var isMomView: Bool { true }
    var showsCompanions: Bool { false }
    var companionsLeft: Bool { false }
    var facesLanded: Bool { true }
    var wordsOnMap: Bool { false }
    var homeLabel: String? { "Mei's home" }
    var pickRoutes: Bool { false }
    var lastStretch: Bool { arriving }

    func takeOver() { director.stop() }

    func show(_ t: WalkModel.Toast) {
        withAnimation(.easeOut(duration: 0.25)) { toast = t }
        Haptic.tick()
        let id = t.id
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
            guard let self, self.toast?.id == id, !self.director.isRunning else { return }
            withAnimation(.easeIn(duration: 0.25)) { self.toast = nil }
        }
    }

    func sendLove(fromUser: Bool = true) {
        if fromUser { takeOver() }
        Haptic.success()
    }

    func openWalk(fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(.easeOut(duration: 0.35)) { screen = .watching }
    }
}

struct MomScreen: View {
    @Bindable var model: MomModel

    var body: some View {
        ZStack(alignment: .top) {
            switch model.screen {
            case .lockInvite:
                MomLockScreen(model: model).transition(.opacity)
            case .watching:
                watching.transition(.opacity)
            case .home:
                MeiIsHome(model: model).transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.45), value: model.screen)
    }

    private var watching: some View {
        ZStack(alignment: .top) {
            Ink.ground.ignoresSafeArea()
            MapStage(model: model, signature: model.mapSignature).ignoresSafeArea()
                .accessibilityLabel("Map of Mei's walk home")

            VStack(spacing: 6) {
                MeiPill(title: model.arriving ? "Mei is walking home" : model.pillTitle)
                if model.card != .none {
                    alertCard.transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 56)
            .ignoresSafeArea()

            if let toast = model.toast {
                ToastView(toast: toast)
                    .position(x: 201, y: 132 + 20.5)
                    .ignoresSafeArea()
                    .transition(.opacity.combined(with: .offset(y: -6)))
                    .id(toast.id)
            }

            VStack {
                Spacer()
                if model.card != .none {
                    PrimaryButton(title: "Call Mei", fill: Ink.coral, hint: "Calls Mei now.") {}
                        .padding(.horizontal, 16)
                        .padding(.bottom, 52)
                        .transition(.opacity)
                } else if model.arriving {
                    FloatingSheet(grabber: false, topPadding: 21) {
                        VStack(alignment: .leading, spacing: 16) {
                            ETABlock(eta: "1 min", sub: "Home at 10:42 · 0.1 mi")
                            HStack(spacing: 12) {
                                QuietButton(title: "Call Mei", height: 54) {}.frame(width: 132)
                                PrimaryButton(title: "Send love") { model.sendLove() }
                            }
                        }
                    }
                    .padding(.horizontal, 16).padding(.bottom, 16)
                } else {
                    FloatingSheet(grabber: false, topPadding: 17) {
                        HStack(spacing: 12) {
                            PrimaryButton(title: "Send love") { model.sendLove() }.frame(width: 184)
                            QuietButton(title: "Call Mei", height: 54) {}
                        }
                    }
                    .padding(.horizontal, 16).padding(.bottom, 16)
                }
            }
            .ignoresSafeArea()
        }
        .animation(.easeOut(duration: 0.3), value: model.card)
    }

    private var alertCard: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(model.card == .help ? "Mei asked for help at 10:34." : "Mei missed her 10:36 check-in.")
                .textStyle(.button, Ink.coralDeep)
            Text("Last shared spot: Amsterdam Ave at W 80th St · \(model.card == .help ? "10:34" : "10:36")")
                .textStyle(.body, Ink.coralDeep)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity, minHeight: 102, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Ink.coralWash.opacity(0.96)))
        .floatShadow()
        .accessibilityElement(children: .combine)
    }
}

struct MeiPill: View {
    var title: String

    var body: some View {
        HStack(spacing: 12) {
            Face(name: "mei", size: 44, ring: 2.5, shadow: false)
            VStack(alignment: .leading, spacing: 0) {
                Text(title).textStyle(.button, Ink.navy).monospacedDigit()
                Text("You can see her until she's home").textStyle(.meta, Ink.meta)
            }
            .lineLimit(1)
            Spacer(minLength: 0)
        }
        .padding(.leading, 11)
        .frame(height: 70)
        .glass(Capsule(), fill: Color.white.opacity(0.78))
        .accessibilityElement(children: .combine)
    }
}

/// M1.2: the map dissolves and a note rises. Sharing has ended.
struct MeiIsHome: View {
    var model: MomModel

    var body: some View {
        ZStack(alignment: .topLeading) {
            LinearGradient(stops: [.init(color: Color(0xF7E3F1), location: 0), .init(color: Color(0xECE6FA), location: 0.45),
                                   .init(color: Color(0xE4EAFC), location: 1)], startPoint: .top, endPoint: .bottom)
            Circle()
                .fill(RadialGradient(colors: [Ink.periwinkle.opacity(0.16), .clear], center: .center, startRadius: 0, endRadius: 140))
                .frame(width: 280, height: 280)
                .offset(x: 61, y: 168)
            Face(name: "mei", size: 96, ring: 3).offset(x: 150, y: 257)
            VStack(spacing: 8) {
                Text("Mei is home").textStyle(.display, Ink.navy)
                Text("10:42 PM · Sharing ended").textStyle(.body, Ink.body)
            }
            .frame(width: 402)
            .offset(y: 396)
            .accessibilityElement(children: .combine)
            PrimaryButton(title: "Send love", hint: "Sends Mei a heart.") { model.sendLove() }
                .frame(width: 354)
                .offset(x: 24, y: 516)
            Button {} label: {
                Text("Done").textStyle(.button, Ink.navy.opacity(0.8)).frame(width: 120, height: 44)
            }
            .buttonStyle(Pressable())
            .offset(x: 141, y: 575)
            if let toast = model.toast {
                ToastView(toast: toast).frame(width: 402).offset(y: 132).transition(.opacity)
            }
        }
        .frame(width: 402, height: 874, alignment: .topLeading)
        .ignoresSafeArea()
    }
}

/// M2.1: the invite on Mom's Lock Screen.
struct MomLockScreen: View {
    var model: MomModel

    var body: some View {
        LockScreenFrame(time: model.clock) {
            VStack(spacing: 0) {
                HStack(alignment: .top, spacing: 12) {
                    Image("mei").resizable().scaledToFill().frame(width: 40, height: 40).clipShape(Circle())
                    VStack(alignment: .leading, spacing: 1) {
                        HStack {
                            Text("Mei").font(.system(size: 15, weight: .semibold)).foregroundStyle(Color(0x1A1A1F))
                            Spacer()
                            Text("now").font(.system(size: 13)).foregroundStyle(Color(0x1A1A1F, 0.5))
                        }
                        Text("Walking home. Home about 10:42 PM.").font(.system(size: 15)).foregroundStyle(Color(0x1A1A1F, 0.9))
                    }
                }
                Button { model.openWalk() } label: {
                    Text("View Mei's walk").font(.system(size: 15, weight: .semibold)).foregroundStyle(Color(0x1A1A1F))
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(Capsule().fill(Color.white.opacity(0.75)))
                }
                .buttonStyle(Pressable())
                .padding(.top, 13)
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(Color.white.opacity(0.66)))
            .padding(.horizontal, 16)
            .padding(.bottom, 116)
        }
    }
}
