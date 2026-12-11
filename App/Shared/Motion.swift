import SwiftUI

enum FaceStage: Equatable { case away, landed, left }

/// The motion spec, in one place.
enum Motion {
    /// Sheet height changes: one spring.
    static let sheet = Animation.spring(response: 0.35, dampingFraction: 0.9)
    /// Content crossfading inside a sheet as it changes height.
    static let content = Animation.easeOut(duration: 0.15)
    /// A block of text appearing: 200 ms ease-out with a 6 pt rise.
    static let text = Animation.easeOut(duration: 0.2)
    static let textRise: CGFloat = 6
    /// Faces landing beside hers.
    static let land = Animation.spring(response: 0.45, dampingFraction: 0.8)
    /// The one camera move: ease-in-out, 600 ms.
    static let camera: TimeInterval = 0.6
}

extension AnyTransition {
    /// Sheet content swaps in turn: the old fades out in 120 ms while the height springs,
    /// then the new fades in over 200 ms with a 6 pt rise.
    static var sheetSwap: AnyTransition {
        .asymmetric(
            insertion: .opacity.combined(with: .offset(y: Motion.textRise)).animation(.easeOut(duration: 0.2).delay(0.12)),
            removal: .opacity.animation(.easeOut(duration: 0.12)))
    }

    /// A block of text: fades in over 200 ms with a 6 pt rise, fades out in place.
    static var textBlock: AnyTransition {
        .asymmetric(insertion: .opacity.combined(with: .offset(y: Motion.textRise)), removal: .opacity)
    }
}


/// Moves a value at 60 fps (for her pin on the route, which MapKit can't animate on its own).
@MainActor
final class Glide {
    private var timer: Timer?

    func run(from a: Double, to b: Double, duration: Double, easeOut: Bool = false, _ set: @escaping @MainActor (Double) -> Void) {
        timer?.invalidate()
        if Launch.seek > 0 { set(b); return }
        let t0 = ProcessInfo.processInfo.systemUptime
        let t = Timer(timeInterval: 1.0 / 60.0, repeats: true) { timer in
            MainActor.assumeIsolated {
                let f = min(1, (ProcessInfo.processInfo.systemUptime - t0) / duration)
                let e = easeOut ? 1 - (1 - f) * (1 - f) : f * f * (3 - 2 * f)
                set(a + (b - a) * e)
                if f >= 1 { timer.invalidate() }
            }
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }
}
