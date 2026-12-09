import SwiftUI

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: opacity)
    }
}

/// The only colours SORA uses.
enum Palette {
    static let ink = Color(hex: 0x171A21)
    /// Solid, not see-through, so it keeps its contrast on glass (about 8:1 on white).
    static let inkSecondary = Color(hex: 0x4A4E58)
    static let indigo = Color(hex: 0x4A56DB)   // brand and selection
    static let coral = Color(hex: 0xC93F38)    // Hold for help
    static let coralDeep = Color(hex: 0xA3302A) // the hold progress fill
    static let green = Color(hex: 0x1F7A4D)    // I'm OK
    static let greenDeep = Color(hex: 0x155C39) // the I'm OK hold progress fill
}

/// Story time is counted in seconds after midnight, so 10:34 PM is `Story.t(22, 34)`.
enum Story {
    static func t(_ hour: Int, _ minute: Int, _ second: Double = 0) -> Double {
        Double(hour * 3600 + minute * 60) + second
    }

    static let walkStart = t(22, 29)    // Mei leaves the gig at 72 St
    static let walking = t(22, 32, 1)   // first beat: "Check-in 4:59", due at 10:37
    static let due = t(22, 36, 32)      // check-in due, 0:28 left
    static let missed = t(22, 37)       // missed check-in, the circle is told
    static let imOK = t(22, 38)         // she taps I'm OK, next check-in in 4:59
    static let arrival = t(22, 42)      // home

    static let checkInInterval: Double = 299 // shows as 4:59

    static let walker = "Mei"
    static let circle = "Mom & Lia"
    static let momMessage = "I'm with you 💜 Text me when you're in."

    /// "10:42"
    static func clock(_ time: Double) -> String {
        let total = Int(time.rounded(.down))
        let hour = (total / 3600) % 24
        let minute = (total / 60) % 60
        let h12 = hour % 12 == 0 ? 12 : hour % 12
        return String(format: "%d:%02d", h12, minute)
    }

    /// "10:42 PM"
    static func clockWithPeriod(_ time: Double) -> String {
        let hour = (Int(time.rounded(.down)) / 3600) % 24
        return clock(time) + (hour >= 12 ? " PM" : " AM")
    }

    /// "4:59"
    static func countdown(_ seconds: Double) -> String {
        let s = max(0, Int(seconds.rounded(.up)))
        return String(format: "%d:%02d", s / 60, s % 60)
    }

    /// Whole minutes between two story times, rounded up ("8 min").
    static func minutes(from a: Double, to b: Double) -> Int {
        max(0, Int(((b - a) / 60).rounded(.up)))
    }
}
