import Foundation

/// Chosen with a launch argument, for example `-demo walker`. Without one the app runs freely.
enum DemoMode: String {
    case walker, help, mom, interactive

    static var current: DemoMode {
        DemoMode(rawValue: UserDefaults.standard.string(forKey: "demo") ?? "") ?? .interactive
    }
}

/// Writes one line per event to Documents/beats.log. The recorder in CI follows this file:
/// `time 10:37` sets the status bar, `shot <name>` takes a screenshot, `end` stops the video.
final class BeatLog {
    static let shared = BeatLog()
    private let url: URL
    private let started = Date()
    private let lock = NSLock()

    private init() {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        url = dir.appendingPathComponent("beats.log")
        FileManager.default.createFile(atPath: url.path, contents: Data())
    }

    func write(_ event: String) {
        lock.lock()
        defer { lock.unlock() }
        let line = String(format: "%.2f ", Date().timeIntervalSince(started)) + event + "\n"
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

/// Plays a timeline: fires cues on time and hands back the sampled values.
/// A tap from a person stops it, and the prototype carries on from where it was.
@MainActor
final class Director {
    private(set) var isRunning = false
    private var start = Date()
    private var cues: [Cue] = []
    private var next = 0
    private var track = Track(keys: [])

    func run(track: Track, cues: [Cue]) {
        self.track = track
        self.cues = cues.sorted { $0.t < $1.t }
        next = 0
        start = Date()
        isRunning = true
    }

    func stop() { isRunning = false }

    var elapsed: Double { Date().timeIntervalSince(start) }

    func update() -> Keyframe? {
        guard isRunning else { return nil }
        let now = elapsed
        while isRunning, next < cues.count, cues[next].t <= now {
            let cue = cues[next]
            next += 1
            cue.action()
        }
        return isRunning ? track.sample(now) : nil
    }
}
