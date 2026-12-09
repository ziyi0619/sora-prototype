import SwiftUI

// MARK: - Mom's phone

struct MomView: View {
    var store: MomStore

    var body: some View {
        ZStack {
            if store.phase == .app {
                CircleHomeView(name: "Mei", photo: "mei", time: Story.arrival,
                               loveSent: store.loveSent, onLove: { store.sendLove() })
                    .transition(.opacity.combined(with: .scale(scale: 1.02)))
            } else {
                LockScreenView(store: store)
                    .transition(.opacity)
            }
        }
        .onAppear { store.start() }
    }
}

/// A Lock Screen in the iOS style: clock, then SORA's notification, quiet and time sensitive.
struct LockScreenView: View {
    var store: MomStore
    @Namespace private var glass

    var body: some View {
        ZStack {
            Palette.ink.ignoresSafeArea()

            VStack(spacing: 0) {
                Text("Friday, December 11")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.85))
                    .padding(.top, 72)
                Text(Story.clock(store.clock))
                    .font(.system(size: 96, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .contentTransition(.numericText())

                Spacer().frame(height: 48)

                GlassEffectContainer(spacing: 10) {
                    if let note = notification {
                        NotificationCard(note: note, calling: store.calling, onCall: { store.callMei() })
                            .glassEffectID("note", in: glass)
                            .onTapGesture { store.tapNotification() }
                            .accessibilityAction(named: "Open") { store.tapNotification() }
                    }
                }
                .padding(.horizontal, 10)
                .animation(.smooth(duration: 0.45), value: store.phase)

                Spacer()

                HStack {
                    LockButton(systemImage: "flashlight.off.fill", label: "Flashlight")
                    Spacer()
                    LockButton(systemImage: "camera.fill", label: "Camera")
                }
                .padding(.horizontal, 46)
                .padding(.bottom, 12)
            }
        }
        .environment(\.colorScheme, .dark)
        .statusBarHidden(true)
        .onTapGesture { if store.phase == .locked { store.tapNotification() } }
    }

    private var notification: NotificationCard.Note? {
        switch store.phase {
        case .locked, .app: return nil
        case .missed:
            return .init(id: "missed", title: "Mei missed a check-in",
                         body: "\(Story.clockWithPeriod(Story.missed)) · 0.3 mi from home",
                         symbol: nil, action: "Call Mei")
        case .ok:
            return .init(id: "ok", title: "Mei tapped I'm OK at \(Story.clockWithPeriod(Story.imOK))",
                         body: "She's walking again. You can see her until she's home.",
                         symbol: "checkmark.circle.fill", action: nil)
        case .home:
            return .init(id: "home", title: "Mei is home",
                         body: "\(Story.clockWithPeriod(Story.arrival)) · Sharing ended",
                         symbol: "house.fill", action: nil)
        }
    }
}

struct NotificationCard: View {
    struct Note: Equatable {
        var id: String
        var title: String
        var body: String
        var symbol: String?
        var action: String?
    }

    var note: Note
    var calling: Bool
    var onCall: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                AppMark(size: 38)
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Text("SORA").font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
                        Spacer()
                        Text("now").font(.footnote).foregroundStyle(.secondary)
                    }
                    Text(note.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(note.body)
                        .font(.subheadline)
                        .foregroundStyle(.primary)
                }
            }
            if let action = note.action {
                Button {
                    onCall()
                } label: {
                    Label(calling ? "Calling Mei…" : action, systemImage: "phone.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 30)
                }
                .buttonStyle(.glassProminent)
                .tint(Palette.indigo)
                .controlSize(.large)
                .accessibilityHint("Calls Mei.")
            }
        }
        .padding(14)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .accessibilityElement(children: .contain)
        .id(note.id)
    }
}

struct LockButton: View {
    var systemImage: String
    var label: String
    var body: some View {
        Image(systemName: systemImage)
            .font(.system(size: 20, weight: .medium))
            .foregroundStyle(.white)
            .frame(width: 50, height: 50)
            .glassEffect(.regular, in: Circle())
            .accessibilityLabel(label)
    }
}

/// Placeholder app mark until the team's icon arrives.
struct AppMark: View {
    var size: CGFloat
    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)
            .fill(Palette.indigo)
            .frame(width: size, height: size)
            .overlay(
                Image(systemName: "figure.walk")
                    .font(.system(size: size * 0.5, weight: .semibold))
                    .foregroundStyle(.white)
            )
            .accessibilityHidden(true)
    }
}

/// Someone in the circle opens SORA after the walk ended: no map, and nothing to see.
/// Mom sees this for Mei, and Mei sees it for Ana.
struct CircleHomeView: View {
    var name: String
    var photo: String
    var time: Double
    var minutes: Int = 13
    var loveSent: Bool
    var onLove: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                Avatar(name: photo, size: 64)
                    .padding(.bottom, 8)
                Text("\(name) is home")
                    .font(.largeTitle.weight(.bold))
                    .accessibilityAddTraits(.isHeader)
                Text("\(Story.clockWithPeriod(time)) · Sharing ended")
                    .font(.subheadline)
                    .foregroundStyle(Palette.inkSecondary)
                Divider().padding(.vertical, 12)
                Label("You can't see her location now.", systemImage: "location.slash")
                    .font(.headline)
                Text("Her route is deleted. You walked with her for \(minutes) min.")
                    .font(.body)
                    .foregroundStyle(Palette.inkSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .padding(.horizontal, 24)
            .padding(.top, 72)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) {
            Button(action: onLove) {
                Label(loveSent ? "Love sent to \(name)" : "Send love",
                      systemImage: loveSent ? "checkmark" : "heart.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 36)
            }
            .buttonStyle(.glassProminent)
            .tint(Palette.indigo)
            .controlSize(.large)
            .accessibilityHint(loveSent ? "" : "Sends a heart to \(name).")
            .padding(.horizontal, 24)
            .padding(.bottom, 16)
        }
        .background(Color.white.ignoresSafeArea())
        .foregroundStyle(Palette.ink)
    }
}
