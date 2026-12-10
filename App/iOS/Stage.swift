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
                HStack {
                    circleButton("flashlight.off.fill")
                    Spacer()
                    circleButton("camera.fill")
                }
                .padding(.horizontal, 46)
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
            LockScreenFrame(time: model.clock) {
                LiveActivityCard(status: model.status)
                    .background(RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .fill(model.status.coral ? Ink.coralWash.opacity(0.92) : Color.white.opacity(0.7)))
                    .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(.ultraThinMaterial))
                    .padding(.horizontal, 16)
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
            // As on a device, the compact Island grows around the camera: the ring on its left,
            // the status on its right.
            HStack(spacing: 0) {
                IslandRing(status: s).frame(width: sideWidth(s), alignment: .leading).padding(.leading, 8)
                Color.clear.frame(width: 126)
                IslandCompactTrailing(status: s).frame(width: sideWidth(s), alignment: .trailing).padding(.trailing, 12)
            }
            .frame(height: 37)
            .background(Capsule().fill(.black))
            .padding(.top, 11)
        case .expanded:
            // The expanded Island keeps its content below the camera.
            IslandExpanded(status: s)
                .padding(.horizontal, 22)
                .padding(.top, 38)
                .frame(width: 371, height: (s.kind == .due ? 72 : 68) + 30, alignment: .top)
                .background(RoundedRectangle(cornerRadius: 44, style: .continuous).fill(.black))
                .padding(.top, 11)
        case .minimal:
            // Two activities: the timer takes the Island around the camera, SORA's ring sits beside it.
            HStack(spacing: 8) {
                HStack(spacing: 0) {
                    Text("Timer").font(.dmSans(13, .medium)).foregroundStyle(Color(0xFF9F0A))
                        .frame(width: 52, alignment: .leading).padding(.leading, 12)
                    Color.clear.frame(width: 126)
                    Text("4:12").font(.dmSans(13, .medium)).foregroundStyle(Color(0xFF9F0A)).monospacedDigit()
                        .frame(width: 40, alignment: .trailing).padding(.trailing, 12)
                }
                .frame(height: 37)
                .background(Capsule().fill(.black))
                IslandRing(status: s, size: 25)
                    .frame(width: 37, height: 37)
                    .background(Circle().fill(.black))
            }
            .padding(.top, 11)
        }
    }
}

/// Width of each side of the compact Island: wide enough for the longer of the two.
private func sideWidth(_ s: ActivityStatus) -> CGFloat {
    switch s.kind {
    case .due: return 104
    case .missed: return 86
    case .sound, .call: return 116
    case .home: return 90
    default: return 44
    }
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
            HStack {
                Text(time).font(.system(size: 17, weight: .semibold)).foregroundStyle(.white).monospacedDigit()
                    .padding(.leading, 52)
                Spacer()
                SystemIndicators().padding(.trailing, 28)
            }
            .padding(.top, 20)
            content
        }
        .ignoresSafeArea()
        .statusBarHidden()
        .animation(.spring(duration: 0.35), value: time)
    }
}
