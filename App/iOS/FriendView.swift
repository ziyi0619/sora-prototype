import SwiftUI
import Observation

/// `-demo friend`: Mei watches Ana walk home later that night. Mei is now the one in the circle.
@MainActor
@Observable
final class FriendStore {
    enum Phase: Equatable { case watching, home }

    var phase: Phase = .watching
    var clock: Double = Story.t(22, 55)
    var progress: Double = Route.ana.fraction(atPoint: 4) // Ana at W 81st St
    var loveSent = false
    var calling = false

    let mode: DemoMode
    @ObservationIgnored private let director = Director()
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var loggedMinute = -1
    @ObservationIgnored private var started = false

    static let anaHome = Story.t(23, 1)

    init(mode: DemoMode) { self.mode = mode }

    func start() {
        guard !started else { return }
        started = true
        BeatLog.shared.write("ready")
        logMinute()
        if mode == .friend {
            director.run(track: Self.track, cues: cues()) { [weak self] key in
                // Assign only on change, so a held moment leaves the screen idle.
                guard let self else { return }
                if self.clock != key.clock { self.clock = key.clock }
                if abs(self.progress - key.progress) >= 0.0004 || (key.progress >= 1 && self.progress < 1) {
                    self.progress = key.progress
                }
            }
        }
        let timer = Timer(timeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func tick() {
        if director.isRunning { director.update() }
        logMinute()
    }

    private func logMinute() {
        let t = max(director.peek(director.statusLead)?.clock ?? clock, clock)
        let minute = Int(t) / 60
        if minute != loggedMinute {
            loggedMinute = minute
            BeatLog.shared.write("time \(Story.clock(t))")
        }
    }

    func anaArrived() {
        withAnimation(.smooth(duration: 0.45)) { phase = .home }
        Haptics.success()
    }

    func callAna() {
        director.stop()
        calling = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { [weak self] in
            MainActor.assumeIsolated { self?.calling = false }
        }
    }

    func sendLove() {
        director.stop()
        loveSent = true
        Haptics.success()
    }

    // Two states: watching Ana at 10:55, then "Ana is home" at 11:01.
    static let track = Track(keys: [
        Keyframe(t: 0, clock: Story.t(22, 55), countdown: 0, progress: Route.ana.fraction(atPoint: 4)),
        Keyframe(t: 4, clock: Story.t(22, 55, 4), countdown: 0, progress: Route.ana.fraction(atPoint: 4) + 0.004),
        Keyframe(t: 6, clock: anaHome, countdown: 0, progress: 1, lapse: true),
        Keyframe(t: 30, clock: anaHome + 24, countdown: 0, progress: 1),
    ])

    private func cues() -> [Cue] {
        [
            Cue(t: 1.5, action: { [weak self] in self?.director.shot("friend-1-watching-ana") }),
            Cue(t: 6.0, action: { [weak self] in self?.anaArrived() }),
            Cue(t: 8.5, action: { [weak self] in self?.director.shot("friend-2-ana-is-home") }),
            Cue(t: 10.0, action: { BeatLog.shared.write("end") }),
        ]
    }
}

struct FriendView: View {
    var store: FriendStore
    @State var sheetHeight: CGFloat = 260

    var body: some View {
        Group {
            if store.phase == .home {
                CircleHomeView(name: "Ana", photo: "ana", time: FriendStore.anaHome, minutes: 14,
                               loveSent: store.loveSent, onLove: { store.sendLove() })
                    .transition(.opacity)
            } else {
                watching
            }
        }
        .onAppear { store.start() }
    }

    private var watching: some View {
        ZStack(alignment: .top) {
            RouteMap(path: Route.ana, progress: store.progress, trim: 0, ended: false,
                     walkerPhoto: "ana", walkerName: "Ana")
                .ignoresSafeArea()

            HStack(spacing: 10) {
                Avatar(name: "ana", size: 28)
                Text("You can see Ana until she's home")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .accessibilityElement(children: .combine)
            .padding(.horizontal, 12)
            .padding(.top, 4)
        }
        .sheet(isPresented: .constant(store.phase == .watching)) {
            FriendSheet(store: store) { sheetHeight = $0 }
                .presentationDetents([.height(sheetHeight)])
                .presentationBackgroundInteraction(.enabled)
                .presentationDragIndicator(.hidden)
                .interactiveDismissDisabled()
        }
    }
}

struct FriendSheet: View {
    var store: FriendStore
    var onHeight: (CGFloat) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                Text("Ana is walking home")
                    .font(.title2.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                Text("Home at \(Story.clock(FriendStore.anaHome)) · \(distanceText(miles: Route.ana.milesToHome(from: store.progress))) to go")
                    .font(.subheadline)
                    .foregroundStyle(Palette.inkSecondary)
                Spacer(minLength: 20)
                HStack(spacing: 12) {
                    Button {
                        store.sendLove()
                    } label: {
                        Image(systemName: store.loveSent ? "checkmark" : "heart.fill")
                            .font(.title3.weight(.semibold))
                            .frame(width: 30, height: 30)
                    }
                    .buttonStyle(.glass)
                    .buttonBorderShape(.circle)
                    .controlSize(.large)
                    .accessibilityLabel(store.loveSent ? "Love sent to Ana" : "Send love")
                    .accessibilityHint(store.loveSent ? "" : "Sends a heart to Ana.")

                    ActionButton(title: store.calling ? "Calling Ana…" : "Call Ana", systemImage: "phone.fill",
                                 color: Palette.indigo, hint: "Calls Ana.") { store.callAna() }
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 24)
            .padding(.bottom, 12)
            .foregroundStyle(Palette.ink)
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { onHeight(min($0, 740)) }
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollClipDisabled()
    }
}
