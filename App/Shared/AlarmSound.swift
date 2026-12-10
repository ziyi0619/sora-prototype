import AVFoundation

/// The sound at one minute after a missed check-in: a loud two-tone pulse that keeps going until
/// she says I'm OK. It plays in every mode.
@MainActor
final class AlarmSound {
    static let shared = AlarmSound()
    private var player: AVAudioPlayer?

    func play() {
        guard player?.isPlaying != true, let url = Bundle.main.url(forResource: "alarm", withExtension: "wav") else { return }
        #if os(iOS)
        try? AVAudioSession.sharedInstance().setCategory(.playback, options: [.duckOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        #endif
        player = try? AVAudioPlayer(contentsOf: url)
        player?.numberOfLoops = -1
        player?.volume = 1
        player?.play()
    }

    func stop() {
        player?.stop()
        player = nil
    }
}
