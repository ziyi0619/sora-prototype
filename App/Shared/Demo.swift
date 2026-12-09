import Foundation

/// Chosen with a launch argument, for example `-demo walker`. Without one the app runs freely.
enum DemoMode: String {
    case walker, help, helpfail, missed, mom, friend, interactive

    static var current: DemoMode {
        DemoMode(rawValue: UserDefaults.standard.string(forKey: "demo") ?? "") ?? .interactive
    }

    /// `-sync 1`: wait for the recorder's go signal before the timeline starts.
    static var waitsForGo: Bool { UserDefaults.standard.bool(forKey: "sync") }
    /// `-stills 1`: freeze the timeline at each beat until the recorder has taken its screenshot.
    static var takesStills: Bool { UserDefaults.standard.bool(forKey: "stills") }
    /// `-seek 18.8`: jump straight to that moment of the demo and hold it (UI tests, a11y passes).
    static var seekTo: Double { UserDefaults.standard.double(forKey: "seek") }
}

/// A clock that keeps counting while the screen is locked or the simulator is busy,
/// and never jumps if the system time changes.
func uptime() -> Double { ProcessInfo.processInfo.systemUptime }

/// Writes one line per event to Documents/beats.log. The recorder in CI follows this file:
/// `time 10:37` sets the status bar, `shot <name>` takes a screenshot, `end` stops the video.
final class BeatLog {
    static let shared = BeatLog()
    private let url: URL
    let folder: URL
    private let lock = NSLock()

    private init() {
        folder = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        url = folder.appendingPathComponent("beats.log")
        FileManager.default.createFile(atPath: url.path, contents: Data())
    }

    /// True once the recorder has dropped a file with this name next to the log, which is then removed.
    func consume(_ name: String) -> Bool {
        let path = folder.appendingPathComponent(name).path
        guard FileManager.default.fileExists(atPath: path) else { return false }
        try? FileManager.default.removeItem(atPath: path)
        return true
    }

    /// Each line starts with the wall-clock time, which the simulator shares with the Mac,
    /// so the recorder can line beats up with its video.
    func write(_ event: String) {
        lock.lock()
        defer { lock.unlock() }
        let line = String(format: "%.3f ", Date().timeIntervalSince1970) + event + "\n"
        guard let data = line.data(using: .utf8),
              let handle = try? FileHandle(forWritingTo: url) else { return }
        handle.seekToEndOfFile()
        handle.write(data)
        try? handle.close()
    }
}

/// One point on a demo's timeline. Between two keys the values move in a straight line,
/// or with an ease when the later key is a time-lapse.
struct Keyframe {
    var t: Double
    var clock: Double
    var countdown: Double
    var progress: Double
    var lapse: Bool = false
}

struct Track {
    var keys: [Keyframe]

    func sample(_ time: Double) -> Keyframe? {
        guard let first = keys.first else { return nil }
        if time <= first.t { return first }
        for i in 1..<keys.count where time <= keys[i].t {
            let a = keys[i - 1], b = keys[i]
            var u = b.t > a.t ? (time - a.t) / (b.t - a.t) : 1
            if b.lapse { u = u * u * (3 - 2 * u) }
            return Keyframe(t: time,
                            clock: a.clock + (b.clock - a.clock) * u,
                            countdown: a.countdown + (b.countdown - a.countdown) * u,
                            progress: a.progress + (b.progress - a.progress) * u)
        }
        return keys[keys.count - 1]
    }
}

struct Cue {
    let t: Double
    let action: () -> Void
}

/// Plays a timeline: applies the values for this moment, then fires the cues that are due.
/// In stills mode a shot cue freezes the timeline until the recorder says it has the picture.
/// With `-seek` it jumps to one moment and holds it. A tap from a person stops it, and the
/// prototype carries on from where it was.
@MainActor
final class Director {
    private(set) var isRunning = false
    private(set) var isWaiting = false // waiting for go, or for a screenshot
    private(set) var isSeeking = false
    private var base: Double = 0
    private var segmentStart: Double?
    private var cues: [Cue] = []
    private var next = 0
    private var track = Track(keys: [])
    private var apply: (Keyframe) -> Void = { _ in }
    private var onTime: (Double) -> Void = { _ in }
    private var pendingShot: String?
    private var waitingForGo = false
    private let stills = DemoMode.takesStills

    /// `onTime` lets the store finish anything that runs on time, such as a hold in progress,
    /// before each cue when seeking.
    func run(track: Track, cues: [Cue], apply: @escaping (Keyframe) -> Void,
             onTime: @escaping (Double) -> Void = { _ in }) {
        self.track = track
        self.cues = cues.sorted { $0.t < $1.t }
        self.apply = apply
        self.onTime = onTime
        next = 0
        base = 0
        isRunning = true
        let seek = DemoMode.seekTo
        if seek > 0 {
            // Play every cue up to that moment at its own time, then hold.
            isSeeking = true
            while next < self.cues.count, self.cues[next].t <= seek {
                let cue = self.cues[next]
                next += 1
                base = cue.t
                if let key = track.sample(cue.t) { apply(key) }
                onTime(cue.t)
                cue.action()
            }
            base = seek
            if let key = track.sample(seek) { apply(key) }
            onTime(seek)
            isSeeking = false
            segmentStart = nil
            return
        }
        if DemoMode.waitsForGo {
            waitingForGo = true
            isWaiting = true
            segmentStart = nil
        } else {
            BeatLog.shared.write("go")
            segmentStart = uptime()
        }
    }

    func stop() { isRunning = false }

    /// Seconds of timeline played so far, not counting the frozen moments.
    var elapsed: Double { base + (segmentStart.map { uptime() - $0 } ?? 0) }

    private func freeze() { base = elapsed; segmentStart = nil; isWaiting = true }
    private func resume() { segmentStart = uptime(); isWaiting = false }

    /// A beat worth a screenshot.
    func shot(_ name: String) {
        if isSeeking { return }
        if stills {
            freeze()
            pendingShot = name
            BeatLog.shared.write("shot \(name)")
        } else {
            BeatLog.shared.write("mark \(name)")
        }
    }

    /// The timeline's values a little ahead of now, for announcing status bar times early.
    func peek(_ ahead: Double) -> Keyframe? {
        guard isRunning, !isWaiting, segmentStart != nil else { return nil }
        return track.sample(elapsed + ahead)
    }

    /// In the video pass the recorder needs a moment to change the status bar, so minutes are
    /// announced this much early. The stills pass freezes for each picture, so it needs none.
    var statusLead: Double { stills ? 0 : 0.6 }

    func update() {
        guard isRunning else { return }
        if waitingForGo {
            guard BeatLog.shared.consume("go") else { return }
            waitingForGo = false
            BeatLog.shared.write("go")
            resume()
        }
        if let name = pendingShot {
            guard BeatLog.shared.consume("ack-\(name)") else { return }
            pendingShot = nil
            resume()
        }
        let now = elapsed
        if let key = track.sample(now) { apply(key) }
        while isRunning, !isWaiting, next < cues.count, cues[next].t <= now {
            let cue = cues[next]
            next += 1
            cue.action()
        }
    }
}
