import SwiftUI

// MARK: - Call me away, as iOS draws it (N2 and P7 on page 5.5)

/// Her contact poster, full length ("lia-poster"), where the app has one; else her face photo.
func posterName(_ face: String) -> String {
    UIImage(named: face + "-poster") != nil ? face + "-poster" : face
}

/// N2: Lia calls, drawn as iOS draws an incoming call: her photo full bleed, "mobile" over her name,
/// Remind Me and Message, then Decline and Accept. Lia isn't really calling.
struct IncomingCallScreen: View {
    var caller: String
    var face: String
    var onDecline: () -> Void
    var onAccept: () -> Void

    var body: some View {
        ZStack(alignment: .top) {
            LinearGradient(stops: [.init(color: Color(0x9C4470), location: 0), .init(color: Color(0x4A1A3C), location: 0.55),
                                   .init(color: Color(0x1C0B19), location: 1)], startPoint: .top, endPoint: .bottom)
            Image(posterName(face)).resizable().scaledToFill()
                .frame(width: 402, height: 874)
                .clipped()
                .accessibilityHidden(true)
            LinearGradient(stops: [.init(color: Color(0x0D0A14, 0.70), location: 0), .init(color: Color(0x0D0A14, 0.16), location: 0.28),
                                   .init(color: Color(0x0D0A14, 0.05), location: 0.55), .init(color: Color(0x0D0A14, 0.55), location: 0.78),
                                   .init(color: Color(0x0D0A14, 0.82), location: 1)], startPoint: .top, endPoint: .bottom)
            VStack(spacing: 2) {
                Text("mobile").font(.system(size: 17)).foregroundStyle(.white).frame(height: 22)
                Text(caller).font(.system(size: 60, weight: .bold)).foregroundStyle(.white).frame(height: 68)
                    .accessibilityAddTraits(.isHeader)
            }
            .padding(.top, 96)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(caller), mobile, calling")
            VStack(spacing: 0) {
                Spacer(minLength: 0)
                HStack(alignment: .top) {
                    smallAction("alarm.fill", "Remind Me")
                    Spacer()
                    smallAction("message.fill", "Message")
                }
                .padding(.leading, 66.5).padding(.trailing, 73)
                HStack(alignment: .top) {
                    callButton("phone.down.fill", fill: Color(0xFF3B30), label: "Decline", action: onDecline)
                    Spacer()
                    callButton("phone.fill", fill: Color(0x34C759), label: "Accept", action: onAccept)
                }
                .padding(.horizontal, 63)
                .padding(.top, 28)
                .padding(.bottom, 58)
            }
        }
        .frame(width: 402, height: 874)
        .ignoresSafeArea()
        .environment(\.colorScheme, .dark)
    }

    private func smallAction(_ symbol: String, _ label: String) -> some View {
        Button { PrototypeNote.show() } label: {
            VStack(spacing: 8) {
                Circle().fill(Color.white.opacity(0.20)).frame(width: 56, height: 56)
                    .overlay(Image(systemName: symbol).font(.system(size: 20, weight: .medium)).foregroundStyle(.white))
                Text(label).font(.system(size: 13)).foregroundStyle(.white).frame(height: 20).fixedSize()
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(Pressable())
        .accessibilityLabel(label)
    }

    private func callButton(_ symbol: String, fill: Color, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Circle().fill(fill).frame(width: 76, height: 76)
                    .overlay(Image(systemName: symbol).font(.system(size: 30, weight: .medium)).foregroundStyle(.white))
                Text(label).font(.system(size: 15)).foregroundStyle(.white).frame(height: 20)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(Pressable())
        .accessibilityLabel(label)
    }
}

/// P7: the call, answered, as iOS draws it: "< SORA" at the top left goes back to the walk with the
/// call still going, then her name, the time from 0:00, her face, and the call buttons.
struct InCallScreen: View {
    var caller: String
    var face: String
    var startedAt: Date
    var onEnd: () -> Void
    var onBack: () -> Void

    @State private var speaker = false
    @State private var muted = false

    var body: some View {
        ZStack(alignment: .top) {
            LinearGradient(stops: [.init(color: Color(0x6A2A52), location: 0), .init(color: Color(0x2E1029), location: 0.6),
                                   .init(color: Color(0x160912), location: 1)], startPoint: .top, endPoint: .bottom)
            Image(posterName(face)).resizable().scaledToFill()
                .frame(width: 402, height: 874)
                .blur(radius: 20)
                .clipped()
                .accessibilityHidden(true)
            Color(0x14081A, 0.60)
            HStack {
                Button(action: onBack) {
                    HStack(spacing: 6) {
                        Image(systemName: "chevron.left").font(.system(size: 14, weight: .semibold)).foregroundStyle(.white)
                            .frame(width: 16, height: 16)
                        Icon(name: .glass, size: 16, color: Color(0xF29BBB), filled: true, lineWidth: 1.3)
                        Text("SORA").font(.system(size: 15, weight: .semibold)).foregroundStyle(.white)
                    }
                    .padding(.leading, 17).padding(.trailing, 19)
                    .frame(height: 44)
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .glassEffect(.regular.tint(Color(0x1A2238, 0.72)).interactive(), in: Capsule())
                .accessibilityLabel("Back to SORA")
                .accessibilityHint("The call keeps going.")
                Spacer()
            }
            .padding(.leading, 16)
            .padding(.top, 58)
            VStack(spacing: 4) {
                Text(caller).font(.system(size: 34, weight: .semibold)).foregroundStyle(.white).frame(height: 41)
                    .accessibilityAddTraits(.isHeader)
                TimelineView(.periodic(from: startedAt, by: 1)) { context in
                    Text(Self.elapsed(from: startedAt, to: context.date))
                        .font(.system(size: 17)).monospacedDigit()
                        .foregroundStyle(.white.opacity(0.70))
                        .frame(height: 22)
                }
            }
            .padding(.top, 132)
            Image(face).resizable().scaledToFill()
                .frame(width: 120, height: 120)
                .clipShape(Circle())
                .overlay(Circle().strokeBorder(Color.white.opacity(0.5), lineWidth: 2))
                .padding(.top, 236)
                .accessibilityHidden(true)
            VStack(spacing: 24) {
                Spacer(minLength: 0)
                HStack(spacing: 44) {
                    toggleButton("speaker.wave.2.fill", "Speaker", on: $speaker)
                    callButton("video.fill", "FaceTime", fill: Color.white.opacity(0.20), enabled: false) {}
                    toggleButton("mic.slash.fill", "Mute", on: $muted)
                }
                HStack(spacing: 44) {
                    callButton("ellipsis", "More", fill: Color.white.opacity(0.20)) { PrototypeNote.show() }
                    callButton("phone.down.fill", "End", fill: Color(0xFF3B30), action: onEnd)
                    callButton("circle.grid.3x3.fill", "Keypad", fill: Color.white.opacity(0.20)) { PrototypeNote.show() }
                }
                .padding(.bottom, 94)
            }
        }
        .frame(width: 402, height: 874)
        .ignoresSafeArea()
        .environment(\.colorScheme, .dark)
    }

    /// "0:12", "1:05", "12:40".
    static func elapsed(from start: Date, to now: Date) -> String {
        let s = max(0, Int(now.timeIntervalSince(start)))
        return "\(s / 60):" + String(format: "%02d", s % 60)
    }

    private func toggleButton(_ symbol: String, _ label: String, on: Binding<Bool>) -> some View {
        Button { on.wrappedValue.toggle() } label: {
            VStack(spacing: 8) {
                Circle().fill(on.wrappedValue ? Color.white : Color.white.opacity(0.20)).frame(width: 76, height: 76)
                    .overlay(Image(systemName: symbol).font(.system(size: 26, weight: .medium))
                        .foregroundStyle(on.wrappedValue ? Color(0x1C0B19) : .white))
                Text(label).font(.system(size: 13)).foregroundStyle(.white).frame(height: 20)
            }
            .frame(width: 76)
            .contentShape(Rectangle())
        }
        .buttonStyle(Pressable())
        .accessibilityLabel(label)
        .accessibilityAddTraits(on.wrappedValue ? [.isSelected] : [])
    }

    private func callButton(_ symbol: String, _ label: String, fill: Color, enabled: Bool = true,
                            action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Circle().fill(fill).frame(width: 76, height: 76)
                    .overlay(Image(systemName: symbol).font(.system(size: 26, weight: .medium)).foregroundStyle(.white))
                Text(label).font(.system(size: 13)).foregroundStyle(.white).frame(height: 20).fixedSize()
            }
            .frame(width: 76)
            .contentShape(Rectangle())
        }
        .buttonStyle(Pressable())
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.55)
        .accessibilityLabel(label)
    }
}

// MARK: - Demo

/// The calls demo: Lia calls (N2), she accepts, and the call runs (P7).
@MainActor
@Observable
final class CallsDemoModel {
    enum Step { case incoming, answered, ended }
    var step: Step = .incoming
    var startedAt = Date()
    let director = Director()

    func takeOver() { director.stop() }

    func accept(fromUser: Bool = true) {
        if fromUser { takeOver() }
        startedAt = Date()
        withAnimation(.easeOut(duration: 0.25)) { step = .answered }
    }

    func end(fromUser: Bool = true) {
        if fromUser { takeOver() }
        withAnimation(.easeOut(duration: 0.25)) { step = .ended }
    }
}

struct CallsDemoHost: View {
    var model: CallsDemoModel

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            switch model.step {
            case .incoming:
                IncomingCallScreen(caller: "Lia", face: "lia", onDecline: { model.end() }, onAccept: { model.accept() })
                    .transition(.opacity)
            case .answered:
                InCallScreen(caller: "Lia", face: "lia", startedAt: model.startedAt, onEnd: { model.end() }, onBack: { model.end() })
                    .transition(.opacity)
            case .ended:
                EmptyView()
            }
        }
    }
}

extension PhoneDemos {
    /// N2, then Accept, and P7 twelve seconds into the call (the board's 0:12).
    static func calls(_ m: CallsDemoModel) -> [Cue] {
        let d = m.director
        var cues: [Cue] = []
        func at(_ t: Double, _ a: @escaping () -> Void) { cues.append(Cue(t: t, action: a)) }
        func shot(_ t: Double, _ name: String) { at(t) { d.shot(name) } }
        at(0) { d.time("10:52"); m.step = .incoming }
        shot(1.2, "N2")
        at(2.0) {
            m.accept(fromUser: false)
            // The board's timer reads 0:12.
            m.startedAt = Date().addingTimeInterval(-11)
        }
        shot(3.2, "P7")
        at(4.2) { d.end() }
        return cues
    }
}

/// Call me away on its own (from Protect): Lia calls (N2), then the answered call (P7).
struct CallMeAwayScreens: View {
    var onEnd: () -> Void
    @State private var answeredAt: Date?

    var body: some View {
        if let answeredAt {
            InCallScreen(caller: "Lia", face: "lia", startedAt: answeredAt, onEnd: onEnd, onBack: onEnd)
        } else {
            IncomingCallScreen(caller: "Lia", face: "lia", onDecline: onEnd,
                               onAccept: { withAnimation(.easeOut(duration: 0.25)) { answeredAt = Date() } })
        }
    }
}
