import SwiftUI

@main
struct SORAWatchApp: App {
    @State private var store = WalkStore(mode: DemoMode.current, surface: "watch")

    var body: some Scene {
        WindowGroup {
            WatchWalkView(store: store)
        }
    }
}

/// Mei's watch during the walk. True black, and every control has a label.
struct WatchWalkView: View {
    var store: WalkStore
    @ScaledMetric(relativeTo: .largeTitle) private var timerSize: CGFloat = 58

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            content
                .padding(.horizontal, 6)
            // The hold screen sits on top without replacing the button,
            // so the finger that started the hold keeps holding it.
            if store.isHolding {
                Color.black.ignoresSafeArea().allowsHitTesting(false)
                holding.allowsHitTesting(false)
            }
        }
        .animation(.smooth(duration: 0.35), value: store.phase)
        .animation(.smooth(duration: 0.25), value: store.isHolding)
        .onAppear { store.start() }
    }

    @ViewBuilder private var content: some View {
        switch store.phase {
        case .walking: walking
        case .checkInDue, .missed: due
        case .confirmed: confirmed
        case .helpSent: helpSent
        case .arrived, .ended: arrived
        }
    }

    private var modeLabel: some View {
        Label("Nightwalk", systemImage: "moon.fill")
            .font(.footnote.weight(.semibold))
            .foregroundStyle(.white.opacity(0.7))
            .labelStyle(.titleAndIcon)
    }

    private var walking: some View {
        VStack(alignment: .leading, spacing: 0) {
            modeLabel
            Spacer(minLength: 2)
            Text("Check-in")
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.6))
            Text(Story.countdown(store.countdown))
                .font(.system(size: timerSize, weight: .semibold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .foregroundStyle(.white)
                .contentTransition(.numericText())
                .accessibilityLabel("Check-in in \(Int(store.countdown.rounded(.up)) / 60) minutes \(Int(store.countdown.rounded(.up)) % 60) seconds")
            Text("Home \(Story.clock(store.arrivalClock)) · Mom & Lia")
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.6))
                .lineLimit(1)
            Spacer(minLength: 6)
            HStack(spacing: 6) {
                WatchButton(title: "I'm OK", systemImage: "checkmark", color: Palette.green,
                            hint: "Lets Mom and Lia know you're OK.",
                            pressed: store.pressed == "imok") { store.imOK(fromUser: true) }
                WatchHoldButton(store: store)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var due: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(store.phase == .missed ? "You missed a check-in" : "Check-in")
                .font(.headline)
                .foregroundStyle(.white)
            Text(store.phase == .missed
                 ? "Mom & Lia were told quietly at \(Story.clock(store.missedAt))."
                 : "Tap I'm OK in the next \(Story.countdown(store.countdown)).")
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.65))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 4)
            WatchButton(title: "I'm OK", systemImage: "checkmark", color: Palette.green, height: 64,
                        hint: "Lets Mom and Lia know you're OK.",
                        pressed: store.pressed == "imok") { store.imOK(fromUser: true) }
            WatchHoldButton(store: store, height: 40, wide: true)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var holding: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle().stroke(.white.opacity(0.15), lineWidth: 7)
                Circle()
                    .trim(from: 0, to: store.holdFraction)
                    .stroke(Palette.coral, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Image(systemName: "hand.raised.fill")
                    .font(.system(size: 30, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .frame(width: 96, height: 96)
            Text("Keep holding")
                .font(.headline)
                .foregroundStyle(.white)
            Text("Help goes to Mom & Lia")
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.6))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var helpSent: some View {
        VStack(alignment: .leading, spacing: 4) {
            Image(systemName: "checkmark.circle.fill")
                .font(.title2)
                .foregroundStyle(Palette.coral)
            Text("Help sent quietly")
                .font(.headline)
                .foregroundStyle(.white)
            Text("Mom & Lia have your live location")
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.65))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 4)
            WatchButton(title: "I'm OK", systemImage: "checkmark", color: Palette.green,
                        hint: "Lets Mom and Lia know you're OK.",
                        pressed: store.pressed == "imok") { store.imOK(fromUser: true) }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var confirmed: some View {
        VStack(alignment: .leading, spacing: 4) {
            Image(systemName: "checkmark.circle.fill")
                .font(.title2)
                .foregroundStyle(Palette.green)
            Text("Thanks")
                .font(.headline)
                .foregroundStyle(.white)
            Text("Mom & Lia can see you tapped I'm OK")
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.65))
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var arrived: some View {
        VStack(alignment: .leading, spacing: 4) {
            Image(systemName: "house.fill")
                .font(.title2)
                .foregroundStyle(.white)
            Text("Home safe")
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white)
            Text("Sharing ended")
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.65))
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

struct WatchButton: View {
    var title: String
    var systemImage: String
    var color: Color
    var height: CGFloat = 44
    var hint: String = ""
    var pressed: Bool = false
    var action: () -> Void
    @ScaledMetric(relativeTo: .footnote) private var scale: CGFloat = 1

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .labelStyle(.titleAndIcon)
                .font(height > 50 ? .title3.weight(.semibold) : .footnote.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: height * scale)
                .background(color, in: Capsule())
        }
        .buttonStyle(.plain)
        .scaleEffect(pressed ? 0.96 : 1)
        .accessibilityHint(hint)
    }
}

/// Hold for 1.5 s to send help. The press starts here and the ring shows progress.
struct WatchHoldButton: View {
    var store: WalkStore
    var height: CGFloat = 44
    var wide: Bool = false
    @ScaledMetric(relativeTo: .footnote) private var scale: CGFloat = 1

    var body: some View {
        Text("Hold for help")
            .font(.footnote.weight(.semibold))
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: height * scale)
            .background(Palette.coral, in: Capsule())
            .contentShape(Capsule())
            .onLongPressGesture(minimumDuration: WalkStore.holdDuration, maximumDistance: 12) {
            } onPressingChanged: { pressing in
                if pressing { store.beginHold(fromUser: true) } else { store.endHold(fromUser: true) }
            }
            .accessibilityLabel("Hold for help")
            .accessibilityHint("Touch and hold to send help quietly to Mom and Lia.")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction(named: "Send help") { store.beginHold(fromUser: true) }
    }
}
