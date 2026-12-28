//
//  SampleLoop.swift
//  Staccata
//

import Foundation

/// Where the sample races are, worked out from the real time alone. The app, the widgets and the Live Activity
/// all ask this, so they always agree without talking to each other.
///
/// One loop is a countdown, every lap in Austria, and the finish. Then it begins again.
nonisolated struct SampleLoop: Sendable {
    enum Phase: Equatable, Sendable { case countdown(until: Date), racing, finished }

    struct Moment: Equatable, Sendable {
        let phase: Phase
        /// The lap in Austria.
        let lap: Int
        /// Laps in Austria since the sample begins.
        let lapsDone: Int
        /// The time in the sample.
        let now: Date
        let isSafetyCar: Bool
        /// How many loops were finished before this one.
        let loop: Int

        /// Seconds in the sample since it begins.
        var elapsed: Double { Double(lapsDone) * SampleLoop.sampleSecondsPerLap }

        /// The time for widgets, which also show the end. The app stays in the last seconds of the race.
        var widgetNow: Date { phase == .finished ? Date(timeIntervalSince1970: (now.timeIntervalSince1970 / 60).rounded(.up) * 60) : now }
    }

    static let countdown = 30.0, secondsPerLap = 12.0, finish = 90.0
    /// With 75 seconds per lap, Austria reaches the last lap in the last minute at Spa.
    static let sampleSecondsPerLap = 75.0

    let start: Date
    let laps: ClosedRange<Int>
    let safetyCar: ClosedRange<Int>?

    private var raceEnd: Double { Self.countdown + Double(laps.count) * Self.secondsPerLap }

    /// 600 seconds with the sample we have.
    var length: Double { raceEnd + Self.finish }

    func moment(at date: Date) -> Moment {
        let (loopStart, passed) = position(at: date)
        let phase: Phase = passed < Self.countdown
            ? .countdown(until: loopStart.addingTimeInterval(Self.countdown))
            : passed < raceEnd ? .racing : .finished
        let index = lapIndex(passed)
        return Moment(
            phase: phase, lap: laps.lowerBound + index, lapsDone: index,
            now: FixedDateProvider.defaultDate.addingTimeInterval(Double(index) * Self.sampleSecondsPerLap),
            isSafetyCar: phase == .racing && safetyCar?.contains(laps.lowerBound + index) == true,
            loop: Int((loopStart.timeIntervalSince(start) / length).rounded())
        )
    }

    /// When the next lap or phase begins.
    func nextChange(after date: Date) -> Date {
        let (loopStart, passed) = position(at: date)
        let next: Double = if passed < Self.countdown {
            Self.countdown
        } else if passed < raceEnd {
            Self.countdown + Double(lapIndex(passed) + 1) * Self.secondsPerLap
        } else {
            length
        }
        return loopStart.addingTimeInterval(next)
    }

    /// Seconds into a loop at which widgets change. iOS allows few updates, and the last one is the finish.
    private static let widgetSteps = [0.0, 120, 240, 360, 510]

    /// Now, and every change in the next hour.
    func widgetDates(from date: Date) -> [Date] {
        let first = position(at: date).loopStart
        let all = (0...6).flatMap { round in
            Self.widgetSteps.map { first.addingTimeInterval(Double(round) * length + $0) }
        }
        let current = all.last { $0 <= date } ?? date
        return Array(all.filter { $0 >= current }.prefix(Self.widgetSteps.count * 6))
    }

    /// When the loop that `date` is in began, and how many seconds of it have passed.
    private func position(at date: Date) -> (loopStart: Date, passed: Double) {
        let total = max(0, date.timeIntervalSince(start))
        let loopStart = start.addingTimeInterval((total / length).rounded(.down) * length)
        return (loopStart, max(0, date.timeIntervalSince(loopStart)))
    }

    private func lapIndex(_ passed: Double) -> Int {
        min(laps.count - 1, max(0, Int((passed - Self.countdown) / Self.secondsPerLap)))
    }
}

nonisolated extension SampleLoop {
    static let startKey = "sample.loopStart"
    /// Used until a start is saved. Any fixed date does, as long as everyone uses the same one.
    private static let fallbackStart = Date(timeIntervalSinceReferenceDate: 0)

    /// The race in `live.json` that is counted in laps sets the length of the loop.
    private static let race: LiveRace? = {
        let file: LiveFile? = try? BundledJSON.load("live")
        return file?.races.first { $0.mode == .laps }
    }()

    init(start: Date, race: LiveRace?) {
        let first = race?.lap ?? 1
        self.init(start: start, laps: first...max(first, race?.totalLaps ?? first), safetyCar: race?.safetyCar?.laps)
    }

    /// The loop everyone shares.
    static var shared: SampleLoop {
        SampleLoop(start: AppGroup.defaults.object(forKey: startKey) as? Date ?? fallbackStart, race: race)
    }
}

/// The time in the sample, which runs along with the loop.
nonisolated struct SampleDateProvider: DateProviding {
    var now: Date { moment(at: Date()).now }

    func moment(at date: Date) -> SampleLoop.Moment { SampleLoop.shared.moment(at: date) }

    func nextChange(after date: Date) -> Date? { SampleLoop.shared.nextChange(after: date) }
}
