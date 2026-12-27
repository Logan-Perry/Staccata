//
//  WeatherSection.swift
//  Staccata
//

import SwiftUI

/// The weather at the start, then hour by hour, and rain and wind as small cards.
struct WeatherSection: View {
    let weather: RaceWeather
    let raceStart: Date
    @ScaledMetric(relativeTo: .largeTitle) private var degreesSize = 64.0
    @Environment(\.dynamicTypeSize) private var typeSize

    private struct Hour: Identifiable {
        let id: Int
        let label: String
        let temperature: Int
        let rain: Double
    }

    private var hours: [Hour] {
        let count = min(weather.hours.count, weather.temperatureF.count, weather.rainPercent.count)
        return (0..<count).map { index in
            let hour = weather.hours[index].components(separatedBy: " ").first ?? weather.hours[index]
            return Hour(
                id: index, label: index == 0 && hour == "12" ? "Noon" : hour,
                temperature: Int(weather.temperatureF[index].rounded()), rain: weather.rainPercent[index]
            )
        }
    }

    private var facts: [SmallFact] {
        var facts: [SmallFact] = []
        if let most = weather.rainPercent.max() {
            let when = weather.firstWetHour(raceStart: raceStart).map { "Likely after \(RaceTime.shortTime($0))" }
            facts.append(SmallFact(symbol: "cloud.rain", label: "Rain", value: "\(Int(most))%", detail: when ?? "Unlikely"))
        }
        // "Wind 9 mph from the west"
        let words = weather.wind.components(separatedBy: " ")
        if words.count > 3, words[0] == "Wind", Int(words[1]) != nil {
            let from = words.dropFirst(3).joined(separator: " ")
            facts.append(SmallFact(
                symbol: "wind", label: "Wind", value: "\(words[1]) \(words[2])", detail: from.prefix(1).uppercased() + from.dropFirst()
            ))
        }
        return facts
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let first = hours.first {
                let layout = typeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0)) : AnyLayout(HStackLayout(spacing: 12))
                layout {
                    Text("\(first.temperature)°")
                        .font(.system(size: degreesSize, weight: .bold))
                        .foregroundStyle(Color(.ink))
                    Text("\(first.rain < RaceWeather.dry ? "Dry" : "Rain") at the start")
                        .font(.headline)
                        .foregroundStyle(Color(.ink))
                }
                .padding(.horizontal, Theme.textMargin)
                .accessibilityElement(children: .combine)
            }
            columns
                .padding(.horizontal, 12)
                .padding(.top, 6)
                .padding(.bottom, 18)
            FactGrid(facts: facts)
            Text("From \(weather.source)")
                .font(.footnote)
                .foregroundStyle(Color(.inkSecondary))
                .padding(.horizontal, Theme.textMargin)
                .padding(.top, 10)
        }
    }

    private var columns: some View {
        HStack(spacing: 0) {
            ForEach(hours) { hour in
                VStack(spacing: 9) {
                    Text(hour.label).font(.subheadline).foregroundStyle(Color(.inkSecondary))
                    Image(systemName: RaceWeather.symbol(rain: hour.rain))
                        .font(.title3)
                        .foregroundStyle(Color(.ink))
                        .frame(height: 26)
                    // Centers the digits, not the digits and the degree sign.
                    Text("\(hour.temperature)°").font(.headline).foregroundStyle(Color(.ink)).padding(.leading, 6)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .monospacedDigit()
        // Seven columns leave no room for larger numbers. VoiceOver reads the full forecast.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .accessibilityElement()
        .accessibilityLabel("Forecast by hour")
        .accessibilityValue(
            hours.map { "\($0.label), \($0.temperature) degrees, \(Int($0.rain)) percent rain" }.joined(separator: ". ")
        )
    }
}
