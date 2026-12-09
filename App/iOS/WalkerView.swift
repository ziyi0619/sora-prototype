import SwiftUI
import MapKit

extension Notification.Name {
    /// Posted by the Start walk intent (Siri, Shortcuts, the Action button).
    static let soraStartWalk = Notification.Name("SORAStartWalk")
}

// MARK: - Mei's phone during the walk

struct WalkerView: View {
    @Bindable var store: WalkStore
    @State var sheetHeight: CGFloat = 360

    var body: some View {
        ZStack(alignment: .top) {
            RouteMap(progress: store.progress,
                     trim: store.trim,
                     ended: store.phase == .arrived || store.phase == .ended,
                     walkerName: "You")
                .ignoresSafeArea()

            // A calm veil over the map while a check-in is missed.
            Color.white
                .opacity(store.phase == .missed ? 0.35 : 0)
                .ignoresSafeArea()
                .allowsHitTesting(false)
                .animation(.easeInOut(duration: 0.4), value: store.phase)

            TopStatus(store: store)
                .padding(.horizontal, 12)
                .padding(.top, 4)
        }
        .sheet(isPresented: .constant(true)) {
            WalkSheet(store: store) { height in sheetHeight = height }
                .presentationDetents([.height(sheetHeight)])
                .presentationBackgroundInteraction(.enabled)
                .presentationDragIndicator(.hidden)
                .interactiveDismissDisabled()
        }
        .onAppear { store.start() }
        .onReceive(NotificationCenter.default.publisher(for: .soraStartWalk)) { _ in store.restart() }
    }
}

// MARK: Map pieces (drawn inside the UIKit map, see RouteMapView.swift)

struct WalkerDot: View {
    var heading: Double
    var body: some View {
        ZStack {
            // Heading: a flat wedge, no gradient.
            Path { path in
                path.move(to: CGPoint(x: 22, y: 22))
                path.addArc(center: CGPoint(x: 22, y: 22), radius: 22,
                            startAngle: .degrees(-90 - 28), endAngle: .degrees(-90 + 28), clockwise: false)
                path.closeSubpath()
            }
            .fill(Palette.indigo.opacity(0.22))
            .frame(width: 44, height: 44)
            .rotationEffect(.degrees(heading))

            Circle().fill(.white).frame(width: 20, height: 20)
            Circle().fill(Palette.indigo).frame(width: 14, height: 14)
        }
        .frame(width: 44, height: 44)
    }
}

/// A friend's face on the map, so you know whose walk it is.
struct PhotoPin: View {
    var name: String
    var body: some View {
        Avatar(name: name, size: 36)
            .overlay(Circle().stroke(.white, lineWidth: 3))
            .frame(width: 44, height: 44)
    }
}

struct HomeMarker: View {
    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: "house.fill")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 28, height: 28)
                .background(Palette.ink, in: Circle())
                .overlay(Circle().stroke(.white, lineWidth: 2))
            Text("Home")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Palette.ink)
        }
        .frame(width: 80, height: 28, alignment: .leading)
    }
}

struct PlaceLabel: View {
    var name: String
    var body: some View {
        HStack(spacing: 5) {
            Circle().fill(Palette.ink.opacity(0.55)).frame(width: 6, height: 6)
            Text(name)
                .font(.caption)
                .foregroundStyle(Palette.inkSecondary)
        }
    }
}

// MARK: Top status: next turn and who can see her

struct TopStatus: View {
    var store: WalkStore
    @Namespace private var glass
    @ScaledMetric(relativeTo: .callout) private var rowHeight: CGFloat = 44
    @ScaledMetric(relativeTo: .footnote) private var avatarSize: CGFloat = 20

    var body: some View {
        GlassEffectContainer(spacing: 8) {
            if store.phase != .arrived && store.phase != .ended {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 10) {
                        Image(systemName: store.isPastTurn ? "house" : "arrow.turn.up.right")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(Palette.indigo)
                            .accessibilityHidden(true)
                        Text(turnText)
                            .font(.callout.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(Palette.ink)
                            .contentTransition(.numericText())
                        Spacer(minLength: 0)
                    }
                    .frame(minHeight: rowHeight)

                    Divider()

                    HStack(spacing: 8) {
                        AvatarStack(names: ["mom", "lia"], size: avatarSize)
                            .accessibilityHidden(true)
                        Text("Mom & Lia can see you · until you're home")
                            .font(.footnote)
                            .foregroundStyle(Palette.inkSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                    }
                    .padding(.vertical, 9)
                }
                .padding(.horizontal, 16)
                .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                .glassEffectID("status", in: glass)
                .accessibilityElement(children: .combine)
                .accessibilityHint("Touch and hold for prototype shortcuts.")
                .contextMenu { PrototypeMenu(store: store) }
            }
        }
        .animation(.smooth(duration: 0.5), value: store.phase == .arrived || store.phase == .ended)
    }

    private var turnText: String {
        if store.isPastTurn {
            return "\(distanceText(miles: Route.milesToHome(from: store.progress))) · Home on the right"
        }
        return "\(distanceText(miles: store.milesToTurn)) · \(Route.mei.turnText)"
    }
}

/// Touch and hold the top card to jump around while trying the prototype by hand.
struct PrototypeMenu: View {
    var store: WalkStore
    var body: some View {
        Button("Miss a check-in", systemImage: "clock.badge.exclamationmark") { store.skipToCheckIn() }
        Button("Arrive home", systemImage: "house") { store.skipToArrival() }
        Button("Restart walk", systemImage: "arrow.counterclockwise") { store.restart() }
    }
}

// MARK: - The sheet

/// The sheet sizes itself to its content, so it still fits at large text sizes.
/// Past 740 pt (about 85% of an iPhone 17 Pro screen) it scrolls.
struct WalkSheet: View {
    @Bindable var store: WalkStore
    var onHeight: (CGFloat) -> Void
    @State private var confirmEnd = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        GeometryReader { screen in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    switch store.phase {
                    case .walking, .checkInDue: walking
                    case .missed: missed
                    case .confirmed: confirmed
                    case .helpSent: helpSent
                    case .arrived, .ended: home
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 24)
                .padding(.bottom, 12)
                .foregroundStyle(Palette.ink)
                .frame(maxWidth: .infinity, alignment: .topLeading)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
                    onHeight(min(height, 740))
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollClipDisabled()
            .frame(width: screen.size.width, height: screen.size.height)
        }
        .animation(.smooth(duration: 0.35), value: store.phase)
        .confirmationDialog("End walk?", isPresented: $confirmEnd, titleVisibility: .visible) {
            Button("End walk", role: .destructive) { store.endWalk(fromUser: true) }
            Button("Keep walking", role: .cancel) {}
        } message: {
            Text("Mom & Lia will stop seeing you.")
        }
    }

    // Walking: ETA once, the check-in, Mom's message, Hold for help, End walk.
    private var walking: some View {
        VStack(alignment: .leading, spacing: 0) {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 12) { eta; CheckInTimer(store: store) }
            } else {
                HStack(alignment: .center) { eta; Spacer(); CheckInTimer(store: store) }
            }

            Divider().padding(.vertical, 16)

            MessageRow(store: store)

            Spacer(minLength: 20)

            if store.phase == .checkInDue {
                HoldButton(store: store, kind: .ok)
                    .padding(.bottom, 10)
                    .transition(.opacity.combined(with: .scale(scale: 0.98)))
            }

            HoldForHelpButton(store: store)

            Button {
                confirmEnd = true
            } label: {
                Text("End walk")
                    .font(.body)
                    .foregroundStyle(Palette.inkSecondary)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.top, 12)
            .accessibilityHint("Stops sharing your location with Mom and Lia.")
        }
    }

    private var eta: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("\(store.minutesToHome) min")
                .font(.largeTitle.weight(.semibold))
                .monospacedDigit()
                .contentTransition(.numericText())
            Text("Home at \(Story.clock(store.arrivalClock))")
                .font(.subheadline)
                .foregroundStyle(Palette.inkSecondary)
        }
        .accessibilityElement(children: .combine)
    }

    // Missed check-in: calm, one large green I'm OK.
    private var missed: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Check-in missed · \(Story.clock(store.missedAt))")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Palette.coral)
            Text("You missed a check-in")
                .font(.title2.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            Text("Mom & Lia were told quietly at \(Story.clock(store.missedAt)).")
                .font(.body)
            if store.secondsSinceMissed >= 60 {
                Label("Your phone is playing a loud sound.", systemImage: "speaker.wave.3.fill")
                    .font(.subheadline)
                    .foregroundStyle(Palette.inkSecondary)
            } else {
                Text("At \(Story.clock(store.missedAt + 60)) your phone will play a loud sound.")
                    .font(.subheadline)
                    .foregroundStyle(Palette.inkSecondary)
            }
            if store.offersEmergencyCall {
                Text("It's been 2 minutes. If you need help now, you can call 911.")
                    .font(.subheadline)
                    .foregroundStyle(Palette.inkSecondary)
            }
            Spacer(minLength: 20)
            HoldButton(store: store, kind: .ok, height: 64)
            if store.offersEmergencyCall {
                CallButton(title: "Call 911", hint: "Calls 911. SORA never calls for you.")
                    .padding(.top, 4)
            }
            HoldForHelpButton(store: store)
                .padding(.top, 4)
        }
    }

    private var confirmed: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .font(.largeTitle)
                .foregroundStyle(Palette.green)
                .accessibilityHidden(true)
            Text("Mom & Lia know you're safe. The alert has stopped.")
                .font(.title3.weight(.semibold))
            Text("You held I'm OK at \(Story.clockWithPeriod(store.okAt)). Next check-in 4:59.")
                .font(.subheadline)
                .foregroundStyle(Palette.inkSecondary)
        }
    }

    private var helpSent: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(helpTitle)
                .font(.title2.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            Label(helpLine, systemImage: helpSymbol)
                .font(.body)
                .foregroundStyle(store.helpStatus == .failed ? Palette.coralDeep : Palette.inkSecondary)
            Spacer(minLength: 20)
            if store.helpStatus == .failed {
                CallButton(title: "Call 911", hint: "Calls 911.")
                    .padding(.bottom, 4)
            }
            HoldButton(store: store, kind: .ok)
            if store.helpStatus != .failed {
                Button {} label: {
                    Text("Call 911")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(Palette.coralDeep)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.top, 8)
                .accessibilityHint("Calls 911.")
            }
        }
    }

    private var helpTitle: String {
        switch store.helpStatus {
        case .sending: return "Sending help quietly…"
        case .sent, .delivered: return "Help sent quietly"
        case .failed: return "Couldn't send. Trying again…"
        }
    }

    private var helpLine: String {
        switch store.helpStatus {
        case .sending: return "To Mom & Lia"
        case .sent: return "Sent to Mom & Lia at \(Story.clock(store.helpSentAt))"
        case .delivered: return "Delivered. Mom & Lia have your live location."
        case .failed: return "SORA keeps trying. You can call 911 now."
        }
    }

    private var helpSymbol: String {
        switch store.helpStatus {
        case .sending: return "arrow.up.circle"
        case .sent: return "checkmark"
        case .delivered: return "checkmark.circle.fill"
        case .failed: return "exclamationmark.triangle.fill"
        }
    }

    // Home safe: the route is already gone from the map.
    private var home: some View {
        VStack(alignment: .leading, spacing: 6) {
            AvatarStack(names: ["mom", "lia"], size: 36)
                .padding(.bottom, 6)
                .accessibilityHidden(true)
            Text(store.phase == .ended ? "Walk ended" : "Home safe")
                .font(.largeTitle.weight(.bold))
                .accessibilityAddTraits(.isHeader)
            Text("\(Story.clockWithPeriod(store.arrivalClock)) · 13 min with Mom & Lia")
                .font(.subheadline)
                .foregroundStyle(Palette.inkSecondary)
            Divider().padding(.vertical, 10)
            Label("Sharing ended. Your route is deleted.", systemImage: "checkmark.circle.fill")
                .font(.headline)
            Label("Sharing ended · Tracking off", systemImage: "location.slash")
                .font(.subheadline)
                .foregroundStyle(Palette.inkSecondary)
                .padding(.top, 2)
            Spacer(minLength: 20)
            ActionButton(title: store.loveSent ? "Love sent to Mom & Lia" : "Send love back",
                         systemImage: store.loveSent ? "checkmark" : "heart.fill",
                         color: Palette.indigo,
                         hint: store.loveSent ? "" : "Sends a heart to Mom and Lia.",
                         pressed: store.pressed == "love") { store.sendLove(fromUser: true) }
        }
    }
}

struct CheckInTimer: View {
    var store: WalkStore
    @ScaledMetric(relativeTo: .title3) private var ring: CGFloat = 36

    var body: some View {
        let due = store.phase == .checkInDue
        let fraction = max(0, min(1, store.countdown / Story.checkInInterval))
        let seconds = max(0, Int(store.countdown.rounded(.up)))
        HStack(spacing: 10) {
            VStack(alignment: .trailing, spacing: 1) {
                Text("Check-in")
                    .font(.footnote)
                    .foregroundStyle(Palette.inkSecondary)
                Text(Story.countdown(store.countdown))
                    .font(.title3.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(due ? Palette.green : Palette.ink)
            }
            ZStack {
                Circle().stroke(Palette.ink.opacity(0.1), lineWidth: 4)
                Circle()
                    .trim(from: 0, to: fraction)
                    .stroke(due ? Palette.green : Palette.indigo,
                            style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            .frame(width: ring, height: ring)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Check-in in \(seconds / 60) minutes \(seconds % 60) seconds")
    }
}

struct MessageRow: View {
    var store: WalkStore
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Avatar(name: "mom", size: 36)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text("Mom").font(.subheadline.weight(.semibold))
                    Text("just now").font(.subheadline).foregroundStyle(Palette.inkSecondary)
                }
                Text(Story.momMessage)
                    .font(.body)
                    .foregroundStyle(Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
                if let reply = store.lastReply {
                    Text("You: \(reply)")
                        .font(.footnote)
                        .foregroundStyle(Palette.inkSecondary)
                }
            }
            .accessibilityElement(children: .combine)
            Spacer(minLength: 8)
            Button {
                store.reply("Almost home", fromUser: true)
            } label: {
                Image(systemName: "arrowshape.turn.up.left.fill")
                    .font(.body.weight(.semibold))
                    .frame(width: 30, height: 30)
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .accessibilityLabel("Reply to Mom")
            .accessibilityHint("Sends Mom \"Almost home\".")
        }
    }
}

// MARK: - Controls

/// Press and hold for 1.5 s. The fill shows progress and the ticks get stronger.
/// Hold for help then sends help; I'm OK tells Mom and Lia she's safe and stops the alert.
struct HoldButton: View {
    var store: WalkStore
    var kind: WalkStore.HoldKind
    @ScaledMetric(relativeTo: .headline) var height: CGFloat = 56

    init(store: WalkStore, kind: WalkStore.HoldKind, height: CGFloat = 56) {
        self.store = store
        self.kind = kind
        _height = ScaledMetric(wrappedValue: height, relativeTo: .headline)
    }

    private var holding: Bool { store.holding == kind }
    private var title: String { kind == .help ? "Hold for help" : "I'm OK" }
    private var symbol: String { kind == .help ? "hand.raised.fill" : "checkmark" }
    private var fill: Color { kind == .help ? Palette.coral : Palette.green }
    private var progressFill: Color { kind == .help ? Palette.coralDeep : Palette.greenDeep }
    private var hint: String {
        kind == .help
            ? "Touch and hold to send help quietly to Mom and Lia."
            : "Touch and hold to tell Mom and Lia you're safe and stop the alert."
    }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(fill)
                Rectangle()
                    .fill(progressFill)
                    .frame(width: geo.size.width * (holding ? store.holdFraction : 0))
                HStack(spacing: 8) {
                    Image(systemName: symbol)
                    Text(holding ? "Keep holding" : title)
                }
                .font(height > 60 ? .title3.weight(.semibold) : .headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
            }
            .clipShape(Capsule())
        }
        .frame(height: height)
        .contentShape(Capsule())
        .scaleEffect(holding ? 0.985 : 1)
        .animation(.easeOut(duration: 0.12), value: holding)
        .onLongPressGesture(minimumDuration: WalkStore.holdDuration, maximumDistance: 12) {
            // The store's clock finishes the hold, so the demo and a finger behave the same.
        } onPressingChanged: { pressing in
            if pressing { store.beginHold(kind, fromUser: true) } else { store.endHold(fromUser: true) }
        }
        .accessibilityElement()
        .accessibilityLabel(title)
        .accessibilityHint(hint)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction(named: kind == .help ? "Send help" : "Tell them I'm OK") {
            store.beginHold(kind, fromUser: true)
        }
    }
}

struct HoldForHelpButton: View {
    var store: WalkStore
    var body: some View { HoldButton(store: store, kind: .help) }
}

/// A call the person makes herself. SORA never places it on its own.
struct CallButton: View {
    var title: String
    var hint: String
    @State private var calling = false

    var body: some View {
        ActionButton(title: calling ? "Calling…" : title, systemImage: "phone.fill",
                     color: Palette.coralDeep, hint: hint) {
            calling = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { calling = false }
        }
    }
}

struct ActionButton: View {
    var title: String
    var systemImage: String
    var color: Color
    var height: CGFloat = 56
    var hint: String = ""
    var pressed: Bool = false
    var action: () -> Void

    @ScaledMetric(relativeTo: .headline) var scale: CGFloat = 1

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(height > 60 ? .title3.weight(.semibold) : .headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: height * scale)
                .background(color, in: Capsule())
        }
        .buttonStyle(.plain)
        .scaleEffect(pressed ? 0.97 : 1)
        .brightness(pressed ? -0.06 : 0)
        .accessibilityHint(hint)
    }
}

struct Avatar: View {
    var name: String
    var size: CGFloat
    var body: some View {
        Image(name)
            .resizable()
            .scaledToFill()
            .frame(width: size, height: size)
            .clipShape(Circle())
            .accessibilityHidden(true)
    }
}

struct AvatarStack: View {
    var names: [String]
    var size: CGFloat
    var body: some View {
        HStack(spacing: -size * 0.3) {
            ForEach(names, id: \.self) { name in
                Avatar(name: name, size: size)
                    .overlay(Circle().stroke(.white, lineWidth: 1.5))
            }
        }
    }
}
