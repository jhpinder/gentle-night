import Foundation

/// A fade started from the menu instead of by inactivity. Times are monotonic seconds.
public struct ManualFade: Sendable {
    public let startedAt: Double
    public let fadeDuration: Double
    /// Seconds after the start to restore without input; nil holds black until input.
    public let restoreAfter: Double?
    /// Input this soon after the start is ignored, such as letting go of the mouse.
    public let inputGrace: Double
    public private(set) var progress = 0.0
    public private(set) var recovering = false
    public private(set) var finished = false
    private var recoveryStart = 0.0
    private var recoveryFrom = 0.0

    public static func preview(now: Double) -> ManualFade {
        ManualFade(startedAt: now, fadeDuration: 8, restoreAfter: 10, inputGrace: 0.15)
    }
    public static func dimNow(now: Double) -> ManualFade {
        ManualFade(startedAt: now, fadeDuration: 5, restoreAfter: nil, inputGrace: 1)
    }
    private init(startedAt: Double, fadeDuration: Double, restoreAfter: Double?, inputGrace: Double) {
        self.startedAt = startedAt; self.fadeDuration = fadeDuration
        self.restoreAfter = restoreAfter; self.inputGrace = inputGrace
    }

    public mutating func update(now: Double, inputIdle: Double, schedule: FadeSchedule) {
        guard !finished else { return }
        let elapsed = now - startedAt
        if !recovering {
            progress = unitProgress(elapsed / fadeDuration)
            let input = elapsed > inputGrace + 0.15 && inputIdle < elapsed - inputGrace
            let expired = restoreAfter.map { elapsed >= $0 } ?? false
            if input || expired { recovering = true; recoveryStart = now; recoveryFrom = progress }
        }
        if recovering {
            progress = schedule.recoveryProgress(from: recoveryFrom, elapsed: now - recoveryStart)
            finished = progress == 0
        }
    }
}
