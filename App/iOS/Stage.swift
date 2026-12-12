import SwiftUI

/// Flow 7 on the screen it lives on. The system Lock Screen and Dynamic Island can't be scripted
/// in the Simulator, so the film shows these stages; the real Live Activity uses the same views.
@MainActor
@Observable
final class StageModel {
    enum Surface: Equatable { case lock, island }
    enum Island: Equatable { case compact, expanded, minimal }
    var surface: Surface = .lock
    var island: Island = .compact
    var status = ActivityStatus(kind: .walking)
    var clock = "10:34"
    let director = Director()
}

struct LockScreenFrame<Content: View>: View {
    var time: String
    /// Flow 7's boards leave out the flashlight and camera buttons; Mom's Lock Screen (M2.1) keeps them.
    var showsButtons = true
    @ViewBuilder var content: Content
    @ScaledMetric(relativeTo: .title3) private var dateSize: CGFloat = 20
    @ScaledMetric(relativeTo: .largeTitle) private var clockSize: CGFloat = 96

    var body: some View {
        ZStack {
            LinearGradient(stops: [.init(color: Color(0x2E3A78), location: 0), .init(color: Color(0x5B5FA8), location: 0.55),
                                   .init(color: Color(0xB497C9), location: 1)], startPoint: .top, endPoint: .bottom)
            VStack(spacing: 0) {
                SystemIndicators().frame(maxWidth: .infinity, alignment: .trailing).padding(.trailing, 28).padding(.top, 18)
                    .frame(height: 36, alignment: .top)
                Icon(name: .lock, size: 16, color: .white, lineWidth: 1.5).padding(.top, 22)
                Text("Wednesday, December 9").font(.system(size: dateSize, weight: .semibold)).foregroundStyle(.white)
                    .frame(minHeight: 24).padding(.top, 10)
                Text(time).font(.system(size: min(clockSize, 128), weight: .semibold)).foregroundStyle(.white)
                    .monospacedDigit().frame(minHeight: 115).padding(.top, -4)
                Spacer()
                content
                // Without the buttons their row keeps its height, so the card sits where it does on a device.
                HStack {
                    circleButton("flashlight.off.fill")
                    Spacer()
                    circleButton("camera.fill")
                }
                .padding(.horizontal, 46)
                .opacity(showsButtons ? 1 : 0)
                Capsule().fill(.white.opacity(0.9)).frame(width: 134, height: 5).padding(.top, 35).padding(.bottom, 8)
            }
        }
        .ignoresSafeArea()
        .statusBarHidden()
    }

    private func circleButton(_ symbol: String) -> some View {
        Circle().fill(.white.opacity(0.18)).frame(width: 50, height: 50)
            .overlay(Image(systemName: symbol).font(.system(size: 19, weight: .semibold)).foregroundStyle(.white))
            .accessibilityHidden(true)
    }
}

struct SystemIndicators: View {
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "cellularbars")
            Image(systemName: "wifi")
            Image(systemName: "battery.100percent")
        }
        .font(.system(size: 15, weight: .semibold))
        .foregroundStyle(.white)
        .accessibilityHidden(true)
    }
}

struct StageScreen: View {
    var model: StageModel

    var body: some View {
        switch model.surface {
        case .lock:
            LockScreenFrame(time: model.clock, showsButtons: false) {
                // Apple's Lock Screen card: 380 wide, radius 22, 84 or 140 tall.
                LiveActivityCard(status: model.status)
                    .frame(width: 380)
                    .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color.white.opacity(0.78)))
                    .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Color.white.opacity(0.5), lineWidth: 1))
                    // The status row never moves: the card grows to 140 below it and shrinks back to 84.
                    .frame(height: 140, alignment: .top)
                    .padding(.bottom, -8)
                    .animation(.easeOut(duration: 0.3), value: model.status)
            }
        case .island:
            HomeScreenFrame(time: model.clock) {
                islandView
            }
        }
    }

    @ViewBuilder private var islandView: some View {
        let s = model.status
        switch model.island {
        case .compact:
            // 214 x 36.67 around the 126 pt camera: each side 44, the ring with an even 7.33 margin,
            // the trailing item ending 10 pt from the curve, nothing under the camera.
            HStack(spacing: 0) {
                IslandRing(status: s).padding(.leading, 7.33).frame(width: 44, alignment: .leading)
                Color.clear.frame(width: 126)
                IslandCompactTrailing(status: s).padding(.trailing, 9).frame(width: 44, alignment: .trailing)
            }
            .frame(width: 214, height: 36.67)
            .background(Capsule().fill(.black))
            .padding(.top, Self.islandTop)
        case .expanded:
            // 380 x 120 in every state, radius 42: nothing jumps.
            IslandExpanded(status: s)
                .background(RoundedRectangle(cornerRadius: 42, style: .continuous).fill(.black))
                .padding(.top, Self.islandTop)
        case .minimal:
            // Two activities: the timer takes the Island around the camera (its glyph in the left ear),
            // and SORA's ring sits beside it, 6 pt away, still draining.
            ZStack(alignment: .topLeading) {
                Capsule().fill(.black)
                    .frame(width: 163, height: 36.67)
                    .overlay(alignment: .leading) {
                        Icon(name: .clock, size: 16, color: Color(0xFF9F0A), lineWidth: 1.6).padding(.leading, 11)
                    }
                    .offset(x: 102)
                IslandRing(status: s)
                    .frame(width: 36.67, height: 36.67)
                    .background(Circle().fill(.black))
                    .offset(x: 271)
            }
            .frame(width: 402, height: 36.67, alignment: .topLeading)
            .padding(.top, Self.islandTop)
        }
    }

    /// Where the iPhone 17 Pro Simulator's own island sits (measured from its screenshots: y 14 to
    /// 50.67, x 138.3 to 263.7), so the drawn Island covers it exactly.
    static let islandTop: CGFloat = 14
}

struct HomeScreenFrame<Content: View>: View {
    var time: String
    @ViewBuilder var content: Content

    var body: some View {
        ZStack(alignment: .top) {
            LinearGradient(stops: [.init(color: Color(0x3B4A8F), location: 0), .init(color: Color(0x6E6DB5), location: 0.55),
                                   .init(color: Color(0xB8A2D6), location: 1)], startPoint: .top, endPoint: .bottom)
            VStack(spacing: 28) {
                ForEach(0..<4, id: \.self) { _ in
                    HStack(spacing: 35) {
                        ForEach(0..<4, id: \.self) { _ in
                            RoundedRectangle(cornerRadius: 15, style: .continuous).fill(.white.opacity(0.22)).frame(width: 62, height: 62)
                        }
                    }
                }
            }
            .padding(.top, 160)
            .accessibilityHidden(true)
            // The status bar sits in the ears either side of the Island, as on the boards.
            HStack {
                Text(time).font(.system(size: 17, weight: .semibold)).foregroundStyle(.white).monospacedDigit()
                    .padding(.leading, 46)
                Spacer()
                SystemIndicators().padding(.trailing, 15)
            }
            .padding(.top, 21)
            content
        }
        .ignoresSafeArea()
        .statusBarHidden()
        .animation(.spring(duration: 0.35), value: time)
    }
}
