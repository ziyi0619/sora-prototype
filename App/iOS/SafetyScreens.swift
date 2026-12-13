import SwiftUI

// MARK: - Safety screens: Duress PIN (17.3), See what happens (17.3b, 17.3c), Safety reset (17.4, 17.4b)

/// A 56 pt tinted disc with the screen's glyph, above each safety sheet's title.
private struct SafetyDisc: View {
    var icon: IconName
    var fill: Color
    var ink: Color

    var body: some View {
        Circle().fill(fill).frame(width: 56, height: 56)
            .overlay(Icon(name: icon, size: 26, color: ink, lineWidth: 1.6))
            .accessibilityHidden(true)
    }
}

/// 17.3: the duress PIN, what it does, a preview, and Change PIN.
struct DuressPINSheet: View {
    var onSeeWhatHappens: () -> Void
    var onClose: () -> Void

    var body: some View {
        SoraSheet {
            ZStack(alignment: .topTrailing) {
                VStack(spacing: 0) {
                    SafetyDisc(icon: .lock, fill: Color(0x5972C3, 0.12), ink: Color(0x4558BF)).padding(.top, 22)
                    Text("Duress PIN").textStyle(.title, Ink.navy).padding(.top, 14)
                        .accessibilityAddTraits(.isHeader)
                    Text("Use it if someone makes you cancel an alert. On your phone, the alert looks canceled. SORA keeps sending it to the people walking with you.")
                        .textStyle(.body, Ink.body)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 6)
                    Button(action: onSeeWhatHappens) {
                        Text("See what happens").textStyle(.button, Color(0x4558BF))
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(Pressable())
                    .padding(.top, 22)
                    .accessibilityHint("Shows both phones. Preview only. No one is notified.")
                    Text("Preview only. No one is notified.").textStyle(.sheetSmall, Ink.body)
                        .multilineTextAlignment(.center)
                    PrimaryButton(title: "Change PIN", hint: "Not in this prototype.") {}
                        .padding(.top, 8)
                }
                .frame(maxWidth: .infinity)
                SheetCloseButton(action: onClose).padding(.top, 4).padding(.trailing, -7)
            }
        }
    }
}

/// 17.4 and 17.4b: Safety reset asks once, then says plainly what it could do. When a reset only
/// partly works, the words crossfade in 200 ms in the same sheet, with a neutral clock.
struct SafetyResetSheet: View {
    var partlyDone: Bool
    var onCancel: () -> Void
    var onReset: () -> Void
    var onDone: () -> Void

    var body: some View {
        SoraSheet {
            ZStack {
                if partlyDone { done.transition(.opacity) } else { ask.transition(.opacity) }
            }
            .animation(.easeOut(duration: 0.2), value: partlyDone)
        }
    }

    private var ask: some View {
        VStack(spacing: 0) {
            SafetyDisc(icon: .people, fill: Color(0xB22E44, 0.10), ink: Ink.coralInk).padding(.top, 22)
            Text("Remove everyone from your circle and sign out of your other devices?")
                .textStyle(.title, Ink.navy)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 14)
                .accessibilityAddTraits(.isHeader)
            Text("Everyone stops seeing your walks, including one in progress. They aren't told why.")
                .textStyle(.body, Ink.body)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 6)
            Button(action: onCancel) {
                Text("Cancel").textStyle(.button, Ink.navy).frame(maxWidth: .infinity, minHeight: 48)
                    .contentShape(Rectangle())
            }
            .buttonStyle(Pressable())
            .padding(.top, 22)
            Button(action: onReset) {
                Text("Remove and sign out").textStyle(.button, Ink.coralInk)
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .background(Capsule().fill(Ink.coralWash))
                    .contentShape(Capsule())
            }
            .buttonStyle(Pressable())
            .padding(.top, 8)
        }
    }

    private var done: some View {
        VStack(spacing: 0) {
            SafetyDisc(icon: .clock, fill: Color(0x112E63, 0.07), ink: Ink.navy).padding(.top, 22)
            Text("Reset partly done").textStyle(.title, Ink.navy)
                .multilineTextAlignment(.center)
                .padding(.top, 14)
                .accessibilityAddTraits(.isHeader)
            Text("Everyone is removed. Couldn't sign out your iPad yet. Trying again.")
                .textStyle(.body, Ink.body)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 6)
            PrimaryButton(title: "Done") { onDone() }
                .padding(.top, 30)
        }
    }
}

/// See what happens (from 17.3): both phones at the moment she uses her duress PIN. Her phone looks
/// exactly like a real cancel (4.5d); Mom's says she may not be safe (M4.5d). Preview only: no one
/// is notified, and nothing here can be tapped.
struct DuressPreview: View {
    var onDone: () -> Void
    @State private var page = 0
    @State private var her: WalkModel = DuressPreview.herPhone()
    @State private var mom: MomModel = DuressPreview.momPhone()

    var body: some View {
        ZStack {
            Color(0xE4EAFC).ignoresSafeArea()
            Group {
                if page == 0 {
                    WalkerScreen(model: her).transition(.opacity)
                } else {
                    MomScreen(model: mom).transition(.opacity)
                }
            }
            .frame(width: 402, height: 874)
            .clipShape(RoundedRectangle(cornerRadius: 55, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 55, style: .continuous).strokeBorder(Color(0x1B2A5E, 0.10), lineWidth: 2))
            .scaleEffect(0.6)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            VStack(spacing: 6) {
                Text("Preview only. No one is notified.").textStyle(.chipLabel, Ink.navy)
                    .padding(.horizontal, 12).frame(height: 28)
                    .background(Capsule().fill(Color.white.opacity(0.9)))
                Text(page == 0 ? "On your phone" : "On Mom's phone").textStyle(.section, Ink.navy)
                    .padding(.top, 6)
                    .accessibilityAddTraits(.isHeader)
                Text(page == 0 ? "It looks exactly like a real cancel: I'm OK sent to Mom & Lia."
                               : "The alert stays on: Mei may not be safe. Don't call her.")
                    .textStyle(.sheetSub, Ink.body)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 32)
                Spacer()
                PrimaryButton(title: page == 0 ? "Next" : "Done") {
                    if page == 0 { withAnimation(.easeOut(duration: 0.25)) { page = 1 } } else { onDone() }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 40)
            }
            .padding(.top, 54)
            .ignoresSafeArea()
        }
        .environment(\.colorScheme, .light)
        .onReceive(NotificationCenter.default.publisher(for: .soraPreviewNext)) { _ in
            withAnimation(.easeOut(duration: 0.25)) { page = 1 }
        }
    }

    private static func herPhone() -> WalkModel {
        let m = WalkModel()
        m.screen = .walking; m.chromeShown = true; m.startPreset = false; m.walkStarted = true
        m.progress = Route.at1034; m.eta = "7 min"; m.homeAt = "Home at 10:42"; m.miles = "0.4 mi"
        m.turnDistance = "0.3 mi"; m.turnStreet = "Right on W 84th St"; m.turnIsHome = false
        m.words = .inSheet
        m.setCountdown(299)
        m.etaNote = "I'm OK sent to \(m.circleNames)"
        return m
    }

    private static func momPhone() -> MomModel {
        let m = MomModel()
        m.screen = .watching; m.eta = "7 min"; m.miles = "0.4 mi"; m.card = .duress
        return m
    }
}

extension Notification.Name {
    /// The You demo turns the duress preview to Mom's phone.
    static let soraPreviewNext = Notification.Name("soraPreviewNext")
}
