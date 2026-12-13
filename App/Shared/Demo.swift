import Foundation

/// Launch arguments: `-demo walking`, `-theme midnight`, `-seek 4.2`, `-sync 1`, `-stills 1`, `-reduceMotion 1`.
enum Launch {
    static var demo: String { UserDefaults.standard.string(forKey: "demo") ?? "" }
    static var midnight: Bool {
        UserDefaults.standard.string(forKey: "theme") == "midnight" || demo == "midnight" || demo == "home-midnight"
            || demo == "nightout-midnight" || demo == "commute-midnight"
    }
    /// Wait for the recorder's go signal before the timeline starts.
    static var waitsForGo: Bool { UserDefaults.standard.bool(forKey: "sync") }
    /// Freeze at each beat until the recorder has taken its screenshot.
    static var takesStills: Bool { UserDefaults.standard.bool(forKey: "stills") }
    /// Which walk a demo shows: Commute for flow 10 (and Mom's M10.3), Dating & Nights Out for flow 16.
    static var walk: Walk {
        switch demo {
        case "commute", "commute-10", "mom-nosignal", "mom-privacy", "home-commute", "mom-offroute", "commute-midnight": return .commute
        case "dating", "home-nightout", "nightout": return .dating
        case "home-traveling", "travel": return .tokyo
        default: return .nightwalk
        }
    }
    /// For one still (1.2): the faces' lift runs slowly, so the frozen frame catches them mid-lift.
    @MainActor static var slowLift = false
    /// Jump to this second of the demo and hold it (accessibility audit, side-by-sides).
    static var seek: Double { UserDefaults.standard.double(forKey: "seek") }
    /// How early the video pass announces a status bar time: on CI the bar changes about 1.45 s
    /// after the app asks (measured in the arrival capture), so the clock turns at its beat. Stills
    /// wait for the bar and need no lead.
    /// The status bar changes 1.5 to 2.2 s after the app asks on CI (measured in the arrival
    /// captures). The video pass asks 1.5 s early, so the bar never turns before its beat.
    static var statusLead: Double { takesStills || seek > 0 ? 0 : 1.5 }
    /// Crossfades instead of movement, for recording the Reduce Motion version.
    static var reduceMotion: Bool { UserDefaults.standard.bool(forKey: "reduceMotion") || demo.hasSuffix("-rm") }
}

/// A clock that keeps counting while the simulator is busy and never jumps with the wall clock.
func uptime() -> Double { ProcessInfo.processInfo.systemUptime }

/// Writes one line per event to Documents/beats.log ("<epoch> <kind> <value>"). The recorder follows it:
/// `time 10:37` sets the status bar, `shot <name>` takes a screenshot, `end` stops the video.
final class BeatLog: @unchecked Sendable {
    static let shared = BeatLog()
    let folder: URL
    private let url: URL
    private let lock = NSLock()

    private init() {
        folder = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        url = folder.appendingPathComponent("beats.log")
        FileManager.default.createFile(atPath: url.path, contents: Data())
    }

    /// True once the recorder has dropped a file with this name beside the log (the file is removed).
    func consume(_ name: String) -> Bool {
        let path = folder.appendingPathComponent(name).path
        guard FileManager.default.fileExists(atPath: path) else { return false }
        try? FileManager.default.removeItem(atPath: path)
        return true
    }

    func write(_ event: String) {
        lock.lock()
        defer { lock.unlock() }
        let line = String(format: "%.3f ", Date().timeIntervalSince1970) + event + "\n"
        guard let data = line.data(using: .utf8), let handle = try? FileHandle(forWritingTo: url) else { return }
        handle.seekToEndOfFile()
        handle.write(data)
        try? handle.close()
    }
}

struct Cue {
    let t: Double
    let action: () -> Void
}

/// Plays a list of cues on a timeline. In stills mode a shot freezes the timeline until the
/// recorder says it has the picture. With `-seek` it plays every cue up to that moment at once
/// and holds there. A person's tap stops it, and the prototype carries on by hand.
@MainActor
final class Director {
    private(set) var isRunning = false
    private(set) var isSeeking = false
    private var isWaiting = false
    private var base: Double = 0
    private var segmentStart: Double?
    private var cues: [Cue] = []
    private var next = 0
    private var pendingShot: String?
    private var waitingForGo = false
    private var timer: Timer?
    private let stills = Launch.takesStills
    var surface = "phone"
    /// Called before each cue while seeking, so time-based animations can settle.
    var settle: (Double) -> Void = { _ in }

    func run(_ cues: [Cue]) {
        // Cues at the same moment keep their written order.
        self.cues = cues.enumerated().sorted { ($0.element.t, $0.offset) < ($1.element.t, $1.offset) }.map(\.element)
        next = 0
        base = 0
        isRunning = true
        BeatLog.shared.write("ready")
        let seek = Launch.seek
        if seek > 0 {
            isSeeking = true
            while next < self.cues.count, self.cues[next].t <= seek {
                let cue = self.cues[next]
                next += 1
                base = cue.t
                settle(cue.t)
                cue.action()
            }
            base = seek
            settle(seek)
            isSeeking = false
            isRunning = false
            return
        }
        if Launch.waitsForGo {
            waitingForGo = true
            isWaiting = true
        } else {
            BeatLog.shared.write("go")
            segmentStart = uptime()
        }
        let timer = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func stop() {
        guard isRunning else { return }
        isRunning = false
        timer?.invalidate()
        BeatLog.shared.write("event takeover")
    }

    /// Seconds of timeline played, not counting frozen moments.
    var elapsed: Double { base + (segmentStart.map { uptime() - $0 } ?? 0) }

    /// A beat worth a screenshot.
    func shot(_ name: String) {
        guard !isSeeking else { return }
        let full = surface == "watch" ? "watch-" + name : name
        if stills {
            base = elapsed
            segmentStart = nil
            isWaiting = true
            pendingShot = full
            BeatLog.shared.write("shot \(full)")
        } else {
            BeatLog.shared.write("mark \(full)")
        }
    }

    /// Story time for the status bar, announced a moment early in the video pass.
    func time(_ text: String) {
        BeatLog.shared.write("time \(text)")
    }

    func end() {
        BeatLog.shared.write("end")
    }

    /// Signal bars in the status bar (flow 10's No signal).
    func bars(_ n: Int) {
        BeatLog.shared.write("bars \(n)")
    }

    private func tick() {
        guard isRunning else { return }
        if waitingForGo {
            guard BeatLog.shared.consume("go") else { return }
            waitingForGo = false
            isWaiting = false
            BeatLog.shared.write("go")
            segmentStart = uptime()
        }
        if let name = pendingShot {
            guard BeatLog.shared.consume("ack-\(name)") else { return }
            pendingShot = nil
            isWaiting = false
            segmentStart = uptime()
        }
        let now = elapsed
        while isRunning, !isWaiting, next < cues.count, cues[next].t <= now {
            let cue = cues[next]
            next += 1
            cue.action()
        }
        if next >= cues.count, !isWaiting { timer?.invalidate(); isRunning = false }
    }
}
