import SwiftUI
import MapKit

// MARK: - Mei's phone during the walk

struct WalkerView: View {
    @Bindable var store: WalkStore

    var body: some View {
        ZStack(alignment: .top) {
            RouteMap(store: store)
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
            WalkSheet(store: store)
                .presentationDetents([detent])
                .presentationBackgroundInteraction(.enabled)
                .presentationDragIndicator(.hidden)
                .interactiveDismissDisabled()
        }
        .onAppear { store.start() }
    }

    private var detent: PresentationDetent {
        switch store.phase {
        case .walking: return .height(350)
        case .checkInDue: return .height(410)
        case .missed: return .height(440)
        case .confirmed: return .height(350)
        case .helpSent: return .height(400)
        case .arrived, .ended: return .height(360)
        }
    }
}

// MARK: Map

struct RouteMap: View {
    var store: WalkStore
    @State private var position: MapCameraPosition = .camera(
        MapCamera(centerCoordinate: Route.cameraCenter,
                  distance: Route.cameraDistance,
                  heading: Route.cameraHeading,
                  pitch: 0))

    var body: some View {
        let p = store.progress
        let walkedFrom = store.trim
        let ended = store.phase == .arrived || store.phase == .ended

        Map(position: $position, interactionModes: [.pan, .zoom]) {
            // The part behind her, faded. At arrival it trims away from the start to the door.
            if walkedFrom < 0.999 && p > walkedFrom {
                MapPolyline(coordinates: Route.slice(from: walkedFrom, to: ended ? 1 : p))
                    .stroke(Palette.indigo.opacity(ended ? 0.55 : 0.3),
                            style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round))
            }
            // The part ahead of her.
            if !ended && p < 1 {
                MapPolyline(coordinates: Route.slice(from: p, to: 1))
                    .stroke(.white, style: StrokeStyle(lineWidth: 10, lineCap: .round, lineJoin: .round))
                MapPolyline(coordinates: Route.slice(from: p, to: 1))
                    .stroke(Palette.indigo, style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round))
            }

            ForEach(Route.places) { place in
                Annotation(place.name, coordinate: place.coordinate, anchor: .leading) {
                    PlaceLabel(name: place.name)
                }
                .annotationTitles(.hidden)
            }

            Annotation("Home", coordinate: Route.home, anchor: .center) {
                HomeMarker()
            }
            .annotationTitles(.hidden)

            if !ended {
                Annotation("Mei", coordinate: Route.coordinate(at: p), anchor: .center) {
                    WalkerDot(heading: Route.bearing(at: p) - Route.cameraHeading)
                }
                .annotationTitles(.hidden)
            }
        }
        .mapStyle(.standard(elevation: .flat, emphasis: .muted, pointsOfInterest: .excludingAll, showsTraffic: false))
        .mapControls {
            MapCompass().mapControlVisibility(.hidden)
            MapScaleView().mapControlVisibility(.hidden)
        }
    }
}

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
        .accessibilityLabel("Mei")
    }
}

struct HomeMarker: View {
    var body: some View {
        VStack(spacing: 3) {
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
        .offset(y: 9)
        .accessibilityLabel("Home")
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
        .offset(x: -3)
    }
}

// MARK: Top status: next turn and who can see her

struct TopStatus: View {
    var store: WalkStore
    @Namespace private var glass

    var body: some View {
        GlassEffectContainer(spacing: 8) {
            if store.phase != .arrived && store.phase != .ended {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 10) {
                        Image(systemName: store.isPastTurn ? "house" : "arrow.turn.up.right")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(Palette.indigo)
                            .frame(width: 22)
                        Text(turnText)
                            .font(.callout.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(Palette.ink)
                            .contentTransition(.numericText())
                        Spacer(minLength: 0)
                    }
                    .frame(height: 44)

                    Divider()

                    HStack(spacing: 8) {
                        AvatarStack(names: ["mom", "lia"], size: 20)
                        Text("Mom & Lia can see you · until you're home")
                            .font(.footnote)
                            .foregroundStyle(Palette.inkSecondary)
                            .lineLimit(1)
                        Spacer(minLength: 0)
                    }
                    .frame(height: 36)
                }
                .padding(.horizontal, 16)
                .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                .glassEffectID("status", in: glass)
                .contextMenu { PrototypeMenu(store: store) }
            }
        }
        .animation(.smooth(duration: 0.5), value: store.phase == .arrived || store.phase == .ended)
    }

    private var turnText: String {
        if store.isPastTurn {
            return "\(distanceText(miles: Route.milesToHome(from: store.progress))) · Home on the right"
        }
        return "\(distanceText(miles: store.milesToTurn)) · Right on W 84th St"
    }
}

/// Long-press the top card to jump around while trying the prototype by hand.
struct PrototypeMenu: View {
    var store: WalkStore
    var body: some View {
        Button("Miss a check-in", systemImage: "clock.badge.exclamationmark") { store.skipToCheckIn() }
        Button("Arrive home", systemImage: "house") { store.skipToArrival() }
        Button("Restart walk", systemImage: "arrow.counterclockwise") { store.restart() }
    }
}

// MARK: - The sheet

struct WalkSheet: View {
    @Bindable var store: WalkStore
    @State private var confirmEnd = false

    var body: some View {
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
        .padding(.bottom, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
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
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(store.minutesToHome) min")
                        .font(.system(size: 34, weight: .semibold))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                    Text("Home at \(Story.clock(store.arrivalClock))")
                        .font(.subheadline)
                        .foregroundStyle(Palette.inkSecondary)
                }
                Spacer()
                CheckInTimer(store: store)
            }

            Divider().padding(.vertical, 16)

            MessageRow(store: store)

            Spacer(minLength: 16)

            if store.phase == .checkInDue {
                ActionButton(title: "I'm OK", systemImage: "checkmark", color: Palette.green,
                             pressed: store.pressed == "imok") { store.imOK(fromUser: true) }
                    .padding(.bottom, 10)
                    .transition(.opacity.combined(with: .scale(scale: 0.98)))
            }

            HoldForHelpButton(store: store)

            Button("End walk") { confirmEnd = true }
                .font(.body)
                .foregroundStyle(Palette.inkSecondary)
                .frame(maxWidth: .infinity)
                .padding(.top, 24)
        }
    }

    // Missed check-in: calm, one large green I'm OK.
    private var missed: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Check-in missed · \(Story.clock(store.missedAt))")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Palette.coral)
            Text("You missed a check-in")
                .font(.title2.weight(.semibold))
            Text("Mom & Lia were told quietly at \(Story.clock(store.missedAt)).")
                .font(.body)
            Text("At \(Story.clock(store.missedAt + 60)) your phone plays the audio deterrent.")
                .font(.subheadline)
                .foregroundStyle(Palette.inkSecondary)
            Spacer(minLength: 16)
            ActionButton(title: "I'm OK", systemImage: "checkmark", color: Palette.green, height: 64,
                         pressed: store.pressed == "imok") { store.imOK(fromUser: true) }
            HoldForHelpButton(store: store)
                .padding(.top, 4)
        }
    }

    private var confirmed: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 34))
                .foregroundStyle(Palette.green)
            Text("Thanks. Mom & Lia can see you tapped I'm OK.")
                .font(.title3.weight(.semibold))
            Text("Tapped at \(Story.clockWithPeriod(store.okAt)). Next check-in in 4:59.")
                .font(.subheadline)
                .foregroundStyle(Palette.inkSecondary)
        }
    }

    private var helpSent: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 34))
                .foregroundStyle(Palette.coral)
            Text("Help sent quietly")
                .font(.title2.weight(.semibold))
            Text("Mom & Lia have your live location.")
                .font(.body)
                .foregroundStyle(Palette.inkSecondary)
            Spacer(minLength: 16)
            ActionButton(title: "I'm OK", systemImage: "checkmark", color: Palette.green,
                         pressed: store.pressed == "imok") { store.imOK(fromUser: true) }
            Button("Call 911") {}
                .font(.body.weight(.semibold))
                .foregroundStyle(Palette.coral)
                .frame(maxWidth: .infinity)
                .padding(.top, 14)
        }
    }

    // Home safe: the route is already gone from the map.
    private var home: some View {
        VStack(alignment: .leading, spacing: 6) {
            AvatarStack(names: ["mom", "lia"], size: 36)
                .padding(.bottom, 6)
            Text(store.phase == .ended ? "Walk ended" : "Home safe")
                .font(.largeTitle.weight(.bold))
            Text("\(Story.clockWithPeriod(store.arrivalClock)) · 13 min with Mom & Lia")
                .font(.subheadline)
                .foregroundStyle(Palette.inkSecondary)
            Divider().padding(.vertical, 10)
            Label("Sharing ended. Your route is deleted.", systemImage: "checkmark.circle.fill")
                .font(.headline)
            Spacer(minLength: 16)
            Button {
                store.sendLove(fromUser: true)
            } label: {
                Label(store.loveSent ? "Love sent to Mom & Lia" : "Send love back",
                      systemImage: store.loveSent ? "checkmark" : "heart.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 36)
            }
            .buttonStyle(.glassProminent)
            .tint(Palette.indigo)
            .controlSize(.large)
            .scaleEffect(store.pressed == "love" ? 0.97 : 1)
            .disabled(store.loveSent)
        }
    }
}

struct CheckInTimer: View {
    var store: WalkStore
    var body: some View {
        let due = store.phase == .checkInDue
        let fraction = max(0, min(1, store.countdown / Story.checkInInterval))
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
            .frame(width: 36, height: 36)
        }
        .accessibilityElement(children: .combine)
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
                    .fixedSize(horizontal: false, vertical: true)
                if let reply = store.lastReply {
                    Text("You: \(reply)")
                        .font(.footnote)
                        .foregroundStyle(Palette.inkSecondary)
                }
            }
            Spacer(minLength: 8)
            Button {
                store.reply("Almost home", fromUser: true)
            } label: {
                Image(systemName: "arrowshape.turn.up.left.fill")
                    .font(.body.weight(.semibold))
                    .frame(width: 24, height: 24)
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .accessibilityLabel("Reply to Mom")
        }
    }
}

// MARK: - Controls

/// Press and hold for 1.5 s. The fill shows progress, ticks get stronger, then help is sent.
struct HoldForHelpButton: View {
    var store: WalkStore
    var height: CGFloat = 56

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Palette.coral)
                Rectangle()
                    .fill(Palette.coralDeep)
                    .frame(width: geo.size.width * store.holdFraction)
                HStack(spacing: 8) {
                    Image(systemName: "hand.raised.fill")
                    Text(store.isHolding ? "Keep holding" : "Hold for help")
                }
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
            }
            .clipShape(Capsule())
        }
        .frame(height: height)
        .contentShape(Capsule())
        .scaleEffect(store.isHolding ? 0.985 : 1)
        .animation(.easeOut(duration: 0.12), value: store.isHolding)
        .onLongPressGesture(minimumDuration: WalkStore.holdDuration, maximumDistance: 12) {
            // Completion is handled by the store's clock so the demo and a finger behave the same.
        } onPressingChanged: { pressing in
            if pressing { store.beginHold(fromUser: true) } else { store.endHold(fromUser: true) }
        }
        .accessibilityElement()
        .accessibilityLabel("Hold for help")
        .accessibilityHint("Press and hold to quietly tell Mom and Lia you need help.")
        .accessibilityAddTraits(.isButton)
    }
}

struct ActionButton: View {
    var title: String
    var systemImage: String
    var color: Color
    var height: CGFloat = 56
    var pressed: Bool = false
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(height > 60 ? .title3.weight(.semibold) : .headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: height)
                .background(color, in: Capsule())
        }
        .buttonStyle(.plain)
        .scaleEffect(pressed ? 0.97 : 1)
        .brightness(pressed ? -0.06 : 0)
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
