//
//  SampleLoopTests.swift
//  StaccataTests
//

import Foundation
import Testing
@testable import Staccata

@MainActor
struct SampleLoopTests {
    private let start = Date(timeIntervalSinceReferenceDate: 800_000_000.123)
    private let austria: LiveRace
    private let spa: LiveRace
    private let loop: SampleLoop

    init() throws {
        let file: LiveFile = try BundledJSON.load("live")
        austria = try #require(file.races.first { $0.mode == .laps })
        spa = try #require(file.races.first { $0.mode == .time })
        loop = SampleLoop(start: start, race: austria)
    }

    /// Halfway through a lap.
    private func moment(lap: Int, round: Int = 0) -> SampleLoop.Moment {
        loop.moment(at: start.addingTimeInterval(Double(round) * loop.length + 30 + Double(lap - 32) * 12 + 6))
    }

    private func gap(_ live: LiveSnapshot, _ index: Int) -> String {
        "\(live.cars[index].name) \(GapText.gap(live.cars[index].gap))"
    }

    @Test func readsTheLapsFromTheData() {
        #expect(loop.laps == 32...71)
        #expect(loop.safetyCar == 40...43)
        #expect(loop.length == 600)
    }

    @Test(arguments: [
        (32, "9:41:00", "Antonelli +2.1s", "Hamilton +5.8s", 49, "AF Corse +11.6s"),
        (40, "9:51:00", "Antonelli +0.6s", "Hamilton +1.1s", 39, "AF Corse +13.3s"),
        (47, "9:59:45", "Antonelli +2.7s", "Hamilton +5.1s", 31, "Team WRT +12.5s"),
        (71, "10:29:45", "Antonelli +3.7s", "Hamilton +3.9s", 1, "Team WRT +8.5s")
    ])
    func gapsAndTimes(lap: Int, time: String, second: String, third: String, left: Int, spaSecond: String) {
        let moment = moment(lap: lap)
        let parts = RaceTime.calendar.dateComponents([.hour, .minute, .second], from: moment.now)
        #expect(String(format: "%d:%02d:%02d", parts.hour ?? 0, parts.minute ?? 0, parts.second ?? 0) == time)
        let live = austria.snapshot(at: moment), timed = spa.snapshot(at: moment)
        #expect(live.lap == lap)
        #expect(gap(live, 1) == second)
        #expect(gap(live, 2) == third)
        #expect(timed.minutesLeft == left)
        #expect(gap(timed, 1) == spaSecond)
    }

    @Test func phases() {
        func phase(_ seconds: Double) -> SampleLoop.Moment { loop.moment(at: start.addingTimeInterval(seconds)) }
        #expect(phase(1).phase == .countdown(until: start.addingTimeInterval(30)))
        #expect(phase(1).lap == 32)
        #expect(phase(31).phase == .racing)
        #expect(!phase(125).isSafetyCar)
        #expect(phase(127).isSafetyCar)
        #expect(phase(173).isSafetyCar)
        #expect(!phase(175).isSafetyCar)
        #expect(phase(509).phase == .racing)
        #expect(phase(511).phase == .finished)
        #expect(phase(511).lap == 71)
        #expect(phase(599).phase == .finished)
        #expect(phase(601).phase == .countdown(until: start.addingTimeInterval(630)))
    }

    /// Follows the wake-up times for two whole loops, the way the app does.
    @Test func goesAroundTwice() {
        var date = start.addingTimeInterval(0.02)
        var laps: [Int] = []
        for _ in 0..<84 {
            let moment = loop.moment(at: date)
            if moment.phase == .racing { laps.append(moment.lap) }
            for race in [austria, spa] {
                let gaps = race.snapshot(at: moment).cars.map(\.gap)
                #expect(gaps.first == 0)
                #expect(gaps == gaps.sorted())
            }
            let next = loop.nextChange(after: date)
            #expect(next > date)
            date = next.addingTimeInterval(0.02)
        }
        #expect(laps == Array(32...71) + Array(32...71))
        #expect(abs(date.timeIntervalSince(start) - 1200) < 0.1)
    }

    /// Nobody passes behind the safety car, or while the cars spread out again.
    @Test func orderStaysBehindTheSafetyCar() {
        let before = austria.snapshot(at: moment(lap: 39)).cars.map(\.name)
        for lap in 40...47 {
            #expect(austria.snapshot(at: moment(lap: lap)).cars.map(\.name) == before)
        }
    }

    /// After a long pause the right lap is there at once.
    @Test func doesNotNeedToCount() {
        #expect(moment(lap: 57, round: 5000).lap == 57)
        #expect(loop.moment(at: start.addingTimeInterval(-100)).lap == 32)
    }

    @Test func previewsStandStill() async {
        let app = AppModel.preview()
        await app.load()
        await app.live.run()
        #expect(app.now == FixedDateProvider.defaultDate)
        #expect(app.live.snapshot(austria.weekendId)?.lap == 32)
        #expect(app.live.snapshot(spa.weekendId)?.minutesLeft == 49)
    }

    // MARK: App Group

    @Test func settingsMoveOnce() throws {
        let old = try #require(UserDefaults(suiteName: "test.old")), new = try #require(UserDefaults(suiteName: "test.new"))
        for (defaults, name) in [(old, "test.old"), (new, "test.new")] { defaults.removePersistentDomain(forName: name) }
        let settings = AppSettings(defaults: old)
        settings.helmet = HelmetPaint(body: .gold, stripe: .blue)
        settings.setFollowing(.wec, false)
        settings.hasStarted = true
        RecentSearches(defaults: old).add("Monza", sample: [])
        AppGroup.moveSettings(from: old, to: new)

        let moved = AppSettings(defaults: new)
        #expect(moved.helmet == HelmetPaint(body: .gold, stripe: .blue))
        #expect(!moved.follows(.wec))
        #expect(moved.hasStarted)
        #expect(RecentSearches(defaults: new).terms(sample: []) == ["Monza"])

        // A later change in the old place no longer counts.
        settings.helmet = HelmetPaint()
        AppGroup.moveSettings(from: old, to: new)
        #expect(AppSettings(defaults: new).helmet == HelmetPaint(body: .gold, stripe: .blue))
    }

    @Test func readsWhatAWidgetChanged() throws {
        let defaults = try #require(UserDefaults(suiteName: "test.privacy"))
        defaults.removePersistentDomain(forName: "test.privacy")
        let app = ResultsPrivacy(defaults: defaults)
        app.isHiding = true
        #expect(app.hidesLive("live-a"))
        ResultsPrivacy(defaults: defaults).reveal("live-a")
        app.reload()
        #expect(!app.hidesLive("live-a"))
        ResultsPrivacy(defaults: defaults).isHiding = false
        app.reload()
        #expect(!app.isHiding)
        #expect(!app.hides("other"))
    }
}
