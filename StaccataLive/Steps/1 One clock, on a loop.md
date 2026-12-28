# Step 1: one clock, on a loop

Today `LiveStore.run()` counts laps, but only while the app is open, and the time is always 9:41. Widgets and a Live Activity cannot see that counter. Replace it with something everyone can work out from the real time alone.

## The loop

Ten minutes, then again from the start:

| Real time in the loop | What happens | Sample time |
|---|---|---|
| 0:00 to 0:30 | Countdown to the start in Austria. Only the Live Activity shows it. The app stays on lap 32 | 9:41 |
| 0:30 to 8:30 | Laps 32 to 71, 12 seconds each | 9:41:00 to 10:29:45, 75 seconds per lap |
| 2:06 to 2:54 | Safety car, laps 40 to 43 | |
| 8:30 to 10:00 | Austria is finished. Only the Live Activity and the widgets show it. The app stays on lap 71 | App 10:29:45, widgets 10:30 |

With 75 seconds per lap, Austria reaches the last lap exactly when the last 49 minutes at Spa are over, so everything on screen agrees.

```swift
nonisolated struct SampleLoop: Sendable {
    enum Phase: Equatable, Sendable { case countdown(until: Date), racing, finished }

    struct Moment: Equatable, Sendable {
        let phase: Phase
        let lap: Int
        /// The time in the sample.
        let now: Date
        let isSafetyCar: Bool
    }

    static let countdown = 30.0, secondsPerLap = 12.0, finish = 90.0
    static let laps = 32...71, safetyCar = 40...43
    static let sampleSecondsPerLap = 75.0
    /// 600 seconds.
    static let length = countdown + Double(laps.count) * secondsPerLap + finish

    let start: Date

    func moment(at date: Date) -> Moment {
        let passed = max(0, date.timeIntervalSince(start)).truncatingRemainder(dividingBy: Self.length)
        let index = min(Self.laps.count - 1, max(0, Int((passed - Self.countdown) / Self.secondsPerLap)))
        let lap = Self.laps.lowerBound + index
        let isFinished = passed >= Self.length - Self.finish
        let phase: Phase = passed < Self.countdown
            ? .countdown(until: date.addingTimeInterval(Self.countdown - passed))
            : isFinished ? .finished : .racing
        return Moment(
            phase: phase, lap: lap,
            now: FixedDateProvider.defaultDate.addingTimeInterval(Double(index) * Self.sampleSecondsPerLap),
            isSafetyCar: phase == .racing && Self.safetyCar.contains(lap)
        )
    }
}
```

Read the first and last lap from `live.json` instead of writing them down twice, and add the safety car there: `"safetyCar": { "from": 40, "to": 43 }` on Austria.

`start` is saved in the App Group as `sample.loopStart`. Turning Live Activities on sets it to now, so the loop begins at the countdown. If nothing is saved, use a fixed date, so the app and the widgets still agree.

## The gaps

- **Austria:** as now, `gap + gapChangePerLap * (lap - 32)`.
- **Behind the safety car**, laps 40 to 43: the gap is `0.55 * index`, in the order they are in. In the four laps after it, go back to the normal gap in equal steps.
- **Spa:** the clock runs too. Minutes left is the time to 10:30, rounded up. The gaps change by `gapChangePerLap * (lap - 32) * 75 / 138`, because a lap there takes 138 seconds. WRT passes AF Corse on the way, which is what our update already says.

Put these in the tests:

| Austria lap | Sample time | 2nd | 3rd | Spa left | Spa 2nd |
|---|---|---|---|---|---|
| 32 | 9:41:00 | Antonelli +2.1 | Hamilton +5.8 | 49 min | AF Corse +11.6 |
| 40 | 9:51:00 | Antonelli +0.6 | Hamilton +1.1 | 39 min | AF Corse +13.3 |
| 47 | 9:59:45 | Antonelli +2.7 | Hamilton +5.1 | 31 min | Team WRT +12.5 |
| 71 | 10:29:45 | Antonelli +3.7 | Hamilton +3.9 | 1 min | Team WRT +8.5 |

## In the app

- `LiveStore` no longer counts. It asks `SampleLoop` for the lap, and wakes up at the next lap instead of every 12 seconds from whenever it started. Coming back to the app shows the right lap at once.
- The app's `now` follows the loop, through a new `DateProviding` in `AppDependencies.live`. So the countdown to The Glen goes from "2 h 29 min" to "1 h 41 min", and the "Now" line on Today moves. Views have to refresh when it changes. Do not reschedule reminders on every lap.
- Tests and previews keep `FixedDateProvider`.

## App Group

`group.Staccata.StaccataMotorsport`, for the app and the extension. Move `AppSettings`, `ResultsPrivacy`, `Reminders` and `RecentSearches` to its `UserDefaults`, and copy the saved values over once so I keep my helmet and my series. A widget can change what is hidden, so read that again when the app becomes active.

**Done when**

- Today, the live page and the live bar show the same lap and the same gaps, and still do after five minutes in the background.
- The loop goes around twice without a jump, a wrong order, or a gap below zero.
- My helmet, series and other settings are still there after the update.
- All tests pass.
