//
//  UpcomingRace.swift
//  Staccata
//
//  Created by Logan Perry on 10/19/26.
//

import Foundation

/// Placeholder model used until real race data is wired up.
struct UpcomingRace: Identifiable, Hashable {
    struct Session: Identifiable {
        let name: String
        let date: Date
        var isMainEvent = false
        var id: String { name }
    }

    /// Extra info shown on the race's detail screen. Only some sample races have it.
    struct Detail {
        let seriesName: String
        let eventName: String
        let circuit: LiveRace.Circuit
        let trackImageName: String
        /// The time zone at the circuit, used when showing the schedule in track time.
        let trackTimeZone: TimeZone
        let schedule: [Session]
    }

    /// Stand-in for the user's time zone until real location data is wired up.
    static let localTimeZone = TimeZone(identifier: "America/New_York") ?? .current

    let id = UUID()
    let name: String
    let series: String
    let date: Date
    var detail: Detail?

    static func == (lhs: UpcomingRace, rhs: UpcomingRace) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }

    static let spa = UpcomingRace(
        name: "24 Hours of Spa",
        series: "GTWC",
        date: makeDate(month: 6, day: 27, hour: 10, minute: 30),
        detail: Detail(
            seriesName: "GT World Challenge",
            eventName: "CrowdStrike 24 Hours of Spa",
            circuit: LiveRace.Circuit(name: "Spa-Francorchamps", length: "7.004km", turns: 19, country: "Belgium"),
            trackImageName: "Spa",
            trackTimeZone: TimeZone(identifier: "Europe/Brussels") ?? .current,
            schedule: [
                Session(name: "Qualifying", date: easternDate(month: 6, day: 25, hour: 19, minute: 30)),
                Session(name: "Superpole", date: easternDate(month: 6, day: 26, hour: 20, minute: 0)),
                Session(name: "Race start", date: easternDate(month: 6, day: 27, hour: 16, minute: 30), isMainEvent: true)
            ]
        )
    )

    static let imola = UpcomingRace(
        name: "6 Hours of Imola",
        series: "WEC",
        date: makeDate(month: 6, day: 22, hour: 11, minute: 0),
        detail: Detail(
            seriesName: "FIA World Endurance Championship",
            eventName: "6 Hours of Imola",
            circuit: LiveRace.Circuit(name: "Autodromo Internazionale Enzo e Dino Ferrari", length: "4.909km", turns: 19, country: "Italy"),
            trackImageName: "Imola",
            trackTimeZone: TimeZone(identifier: "Europe/Rome") ?? .current,
            schedule: [
                Session(name: "LMGT3 Qualifying", date: easternDate(month: 6, day: 20, hour: 8, minute: 30)),
                Session(name: "LMGT3 Hyperpole", date: easternDate(month: 6, day: 20, hour: 8, minute: 50)),
                Session(name: "Hypercar Qualifying", date: easternDate(month: 6, day: 20, hour: 9, minute: 10)),
                Session(name: "Hypercar Hyperpole", date: easternDate(month: 6, day: 20, hour: 9, minute: 30)),
                Session(name: "Race start", date: easternDate(month: 6, day: 21, hour: 7, minute: 0), isMainEvent: true)
            ]
        )
    )

    static let austria = UpcomingRace(
        name: "Austrian Grand Prix",
        series: "F1",
        date: makeDate(month: 6, day: 28, hour: 9, minute: 0),
        detail: Detail(
            seriesName: "Formula 1",
            eventName: "Lenovo Austrian Grand Prix",
            circuit: LiveRace.Circuit(name: "Red Bull Ring", length: "4.326km", turns: 10, country: "Austria"),
            trackImageName: "RedBullRing",
            trackTimeZone: TimeZone(identifier: "Europe/Vienna") ?? .current,
            schedule: [
                Session(name: "Practice 1", date: easternDate(month: 6, day: 26, hour: 7, minute: 30)),
                Session(name: "Practice 2", date: easternDate(month: 6, day: 26, hour: 11, minute: 0)),
                Session(name: "Practice 3", date: easternDate(month: 6, day: 27, hour: 6, minute: 30)),
                Session(name: "Qualifying", date: easternDate(month: 6, day: 27, hour: 10, minute: 0)),
                Session(name: "Race start", date: easternDate(month: 6, day: 28, hour: 9, minute: 0), isMainEvent: true)
            ]
        )
    )

    static let samples: [UpcomingRace] = [
        imola,
        spa,
        austria
    ]

    private static func makeDate(month: Int, day: Int, hour: Int, minute: Int) -> Date {
        let components = DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute)
        return Calendar.current.date(from: components) ?? .now
    }

    /// Builds a 2026 date from a wall-clock time in US Eastern time, which is how the sample schedules are written.
    private static func easternDate(month: Int, day: Int, hour: Int, minute: Int) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = localTimeZone
        let components = DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute)
        return calendar.date(from: components) ?? .now
    }
}
