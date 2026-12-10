import Testing
@testable import GentleNightCore

struct ManualFadeTests {
    @Test func dimNowHoldsBlackUntilInput() {
        var fade = ManualFade.dimNow(now: 100)
        fade.update(now: 102.5, inputIdle: 2.5, schedule: .standard)
        #expect(fade.progress == 0.5)
        for elapsed in [5.0, 10, 3600, 86_400] {
            fade.update(now: 100 + elapsed, inputIdle: elapsed, schedule: .standard)
            #expect(fade.progress == 1)
            #expect(!fade.recovering)
        }
        fade.update(now: 90_000, inputIdle: 0, schedule: .standard)
        #expect(fade.recovering)
        #expect(fade.progress == 1)
        // Further inactivity must not cancel a recovery that has begun.
        fade.update(now: 90_000.4, inputIdle: 0.4, schedule: .standard)
        #expect(abs(fade.progress - 0.5) < 1e-9)
        fade.update(now: 90_001, inputIdle: 1, schedule: .standard)
        #expect(fade.progress == 0)
        #expect(fade.finished)
    }
    @Test func dimNowIgnoresOnlyInputRightAfterStart() {
        var fade = ManualFade.dimNow(now: 0)
        fade.update(now: 0.8, inputIdle: 0, schedule: .standard)
        fade.update(now: 3, inputIdle: 2.2, schedule: .standard)
        #expect(!fade.recovering)
        fade.update(now: 3.1, inputIdle: 0, schedule: .standard)
        #expect(fade.recovering)
    }
    @Test func previewRestoresWithoutInput() {
        var fade = ManualFade.preview(now: 0)
        fade.update(now: 8, inputIdle: 8, schedule: .standard)
        #expect(fade.progress == 1)
        #expect(!fade.recovering)
        fade.update(now: 10, inputIdle: 10, schedule: .standard)
        #expect(fade.recovering)
        fade.update(now: 11, inputIdle: 11, schedule: .standard)
        #expect(fade.finished)
    }
}
