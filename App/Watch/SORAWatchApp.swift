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
                WatchHoldButton(store: store, kind: .ok)
                WatchHoldButton(store: store, kind: .help)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var due: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(store.phase == .missed ? "You missed a check-in" : "Check-in")
                .font(.headline)
                .foregroundStyle(.white)
            Text(dueLine)
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.65))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 4)
            WatchHoldButton(store: store, kind: .ok, height: 64)
            if store.offersEmergencyCall {
                WatchButton(title: "Call 911", systemImage: "phone.fill", color: Palette.coralDeep,
                            height: 40, hint: "Calls 911. SORA never calls for you.") {}
            } else {
                WatchHoldButton(store: store, kind: .help, height: 40)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var dueLine: String {
        if store.phase != .missed { return "Hold I'm OK in the next \(Story.countdown(store.countdown))." }
        if store.offersEmergencyCall { return "It's been 2 minutes. You can call 911." }
        if store.secondsSinceMissed >= 60 { return "Your phone is playing a loud sound." }
        return "Mom & Lia were told quietly at \(Story.clock(store.missedAt))."
    }

    private var holding: some View {
        let help = store.holding == .help
        return VStack(spacing: 8) {
            ZStack {
                Circle().stroke(.white.opacity(0.15), lineWidth: 7)
                Circle()
                    .trim(from: 0, to: store.holdFraction)
                    .stroke(help ? Palette.coral : Palette.green, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Image(systemName: help ? "hand.raised.fill" : "checkmark")
                    .font(.system(size: 30, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .frame(width: 96, height: 96)
            Text("Keep holding")
                .font(.headline)
                .foregroundStyle(.white)
            Text(help ? "Help goes to Mom & Lia" : "Tells Mom & Lia you're safe")
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.6))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var helpSent: some View {
        let failed = store.helpStatus == .failed
        return VStack(alignment: .leading, spacing: 4) {
            Image(systemName: failed ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                .font(.title2)
                .foregroundStyle(Palette.coral)
                .accessibilityHidden(true)
            Text(failed ? "Couldn't send. Trying again…" : "Help sent quietly")
                .font(.headline)
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
            Text(helpLine)
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.65))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 4)
            if failed {
                WatchButton(title: "Call 911", systemImage: "phone.fill", color: Palette.coralDeep,
                            height: 40, hint: "Calls 911.") {}
            }
            WatchHoldButton(store: store, kind: .ok, height: failed ? 40 : 44)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var helpLine: String {
        switch store.helpStatus {
        case .sending: return "Sending to Mom & Lia…"
        case .sent: return "Sent to Mom & Lia"
        case .delivered: return "Delivered · Mom & Lia have your live location"
        case .failed: return "SORA keeps trying"
        }
    }

    private var confirmed: some View {
        VStack(alignment: .leading, spacing: 4) {
            Image(systemName: "checkmark.circle.fill")
                .font(.title2)
                .foregroundStyle(Palette.green)
            Text("You're safe")
                .font(.headline)
                .foregroundStyle(.white)
            Text("Mom & Lia know. The alert has stopped.")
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

/// Hold for 1.5 s. Hold for help sends help; I'm OK tells Mom and Lia she's safe and stops
/// the alert. The press starts here and the ring on the hold screen shows progress.
struct WatchHoldButton: View {
    var store: WalkStore
    var kind: WalkStore.HoldKind
    var height: CGFloat = 44
    @ScaledMetric(relativeTo: .footnote) var scale: CGFloat = 1

    var body: some View {
        let help = kind == .help
        Label(help ? "Hold for help" : "I'm OK", systemImage: help ? "hand.raised.fill" : "checkmark")
            .labelStyle(.titleAndIcon)
            .font(height > 50 ? .title3.weight(.semibold) : .footnote.weight(.semibold))
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: height * scale)
            .background(help ? Palette.coral : Palette.green, in: Capsule())
            .contentShape(Capsule())
            .onLongPressGesture(minimumDuration: WalkStore.holdDuration, maximumDistance: 12) {
            } onPressingChanged: { pressing in
                if pressing { store.beginHold(kind, fromUser: true) } else { store.endHold(fromUser: true) }
            }
            .accessibilityElement()
            .accessibilityLabel(help ? "Hold for help" : "I'm OK")
            .accessibilityHint(help ? "Touch and hold to send help quietly to Mom and Lia."
                                    : "Touch and hold to tell Mom and Lia you're safe and stop the alert.")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction(named: help ? "Send help" : "Tell them I'm OK") { store.beginHold(kind, fromUser: true) }
    }
}
