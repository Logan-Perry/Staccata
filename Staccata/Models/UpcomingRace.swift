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
        let time: String
        var isMainEvent = false
        var id: String { name }
    }

    /// Extra info shown on the race's detail screen. Only some sample races have it.
    struct Detail {
        let seriesName: String
        let eventName: String
        let circuit: LiveRace.Circuit
        let trackImageName: String
        let schedule: [Session]
    }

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
            schedule: [
                Session(name: "Qualifying", time: "Thu • 7:30 PM"),
                Session(name: "Superpole", time: "Fri • 8:00 PM"),
                Session(name: "Race start", time: "Sat • 4:30 PM", isMainEvent: true)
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
            schedule: [
                Session(name: "LMGT3 Qualifying", time: "Sat • 8:30 AM"),
                Session(name: "LMGT3 Hyperpole", time: "Sat • 8:50 AM"),
                Session(name: "Hypercar Qualifying", time: "Sat • 9:10 AM"),
                Session(name: "Hypercar Hyperpole", time: "Sat • 9:30 AM"),
                Session(name: "Race start", time: "Sun • 7:00 AM", isMainEvent: true)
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
            schedule: [
                Session(name: "Practice 1", time: "Fri • 7:30 AM"),
                Session(name: "Practice 2", time: "Fri • 11:00 AM"),
                Session(name: "Practice 3", time: "Sat • 6:30 AM"),
                Session(name: "Qualifying", time: "Sat • 10:00 AM"),
                Session(name: "Race start", time: "Sun • 9:00 AM", isMainEvent: true)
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
}
