import SwiftUI

// MARK: - Not in this prototype yet

/// Rows and buttons for screens that aren't built yet say so for a moment, so a teammate on the
/// public link doesn't think the app is broken.
@MainActor
@Observable
final class PrototypeNote {
    static let shared = PrototypeNote()
    var shown = false
    var text = "Not in this prototype yet"
    private var hide: DispatchWorkItem?

    static func show(_ text: String = "Not in this prototype yet") {
        Haptic.tick()
        let n = shared
        n.text = text
        withAnimation(.easeOut(duration: 0.2)) { n.shown = true }
        n.hide?.cancel()
        let w = DispatchWorkItem { withAnimation(.easeIn(duration: 0.2)) { n.shown = false } }
        n.hide = w
        DispatchQueue.main.asyncAfter(deadline: .now() + (text.count > 30 ? 2.6 : 1.8), execute: w)
        UIAccessibility.post(notification: .announcement, argument: text)
    }
}

struct PrototypeNoteToast: View {
    var note = PrototypeNote.shared
    var body: some View {
        if note.shown {
            Text(note.text).textStyle(.bodyMedium, .white)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 18).padding(.vertical, 9).frame(minHeight: 40)
                .background(Capsule().fill(Color(0x1B2A5E, 0.92)))
                .floatShadow()
                .padding(.top, 60)
                .transition(.opacity.combined(with: .move(edge: .top)))
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}
