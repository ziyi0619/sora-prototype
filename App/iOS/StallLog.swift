import QuartzCore
import UIKit

/// In the video pass, writes every gap of more than 100 ms between frames to the capture log
/// ("event stall 540ms"), so a jump in the footage can be matched to what the app was doing.
@MainActor
final class StallLog: NSObject {
    static let shared = StallLog()
    private var link: CADisplayLink?
    private var last: CFTimeInterval = 0

    func start() {
        guard link == nil, !Launch.demo.isEmpty, !Launch.takesStills, Launch.seek == 0 else { return }
        let l = CADisplayLink(target: self, selector: #selector(tick(_:)))
        l.add(to: .main, forMode: .common)
        link = l
    }

    @objc private func tick(_ l: CADisplayLink) {
        let now = l.timestamp
        if last > 0, now - last > 0.1 {
            BeatLog.shared.write(String(format: "event stall %.0fms", (now - last) * 1000))
        }
        last = now
    }
}
