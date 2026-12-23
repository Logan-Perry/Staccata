//
//  WeatherCard.swift
//  Staccata
//

import SwiftUI

/// Temperature and rain, hour by hour.
struct WeatherCard: View {
    let weather: RaceWeather

    private var hours: [Hour] {
        let count = min(weather.hours.count, weather.temperatureF.count, weather.rainPercent.count)
        return (0..<count).map {
            Hour(id: $0, label: weather.hours[$0], temperature: weather.temperatureF[$0], rain: weather.rainPercent[$0])
        }
    }

    private struct Hour: Identifiable {
        let id: Int
        let label: String
        let temperature: Double
        let rain: Double
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(weather.headline)
                .font(.headline)
                .foregroundStyle(Color(.ink))
            Text(weather.summary)
                .font(.subheadline)
                .foregroundStyle(Color(.inkSecondary))
                .padding(.top, 2)
            chart
                .padding(.horizontal, -4)
                .padding(.top, 15)
                .padding(.bottom, 14)
            Hairline()
            ViewThatFits(in: .horizontal) {
                HStack {
                    Text(weather.wind)
                    Spacer()
                    Text(weather.source)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(weather.wind)
                    Text(weather.source)
                }
            }
            .font(.footnote)
            .foregroundStyle(Color(.inkSecondary))
            .padding(.top, 13)
        }
        .padding(.horizontal, 20)
        .padding(.top, 18)
        .padding(.bottom, 15)
        .cardBackground(radius: 30)
        .padding(.horizontal, Theme.margin)
    }

    private var chart: some View {
        VStack(spacing: 0) {
            columns { hour in
                Text("\(Int(hour.temperature))°")
                    .font(.headline)
                    .foregroundStyle(Color(.ink))
                    // Center the digits, not the digits and the degree sign.
                    .padding(.leading, 6)
            }
            TemperatureLine(temperatures: hours.map(\.temperature), low: weather.scaleLow, high: weather.scaleHigh)
                .frame(height: 74)
            columns { hour in
                VStack(spacing: 2) {
                    Text(hour.rain >= 10 ? "\(Int(hour.rain))%" : " ")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Color(.rainText))
                    RoundedRectangle(cornerRadius: min(8, barHeight(hour) / 2), style: .continuous)
                        .fill(Color(.rainBar).opacity(hour.rain < 25 ? 0.45 : 1))
                        .frame(width: 26, height: barHeight(hour))
                }
                .frame(height: 62, alignment: .bottom)
            }
            columns { hour in
                Text(hour.label)
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(Color(.inkSecondary))
            }
            .padding(.top, 6)
        }
        .monospacedDigit()
        // Seven columns leave no room for larger numbers. VoiceOver reads the full forecast.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .accessibilityElement()
        .accessibilityLabel("Forecast by hour")
        .accessibilityValue(spokenForecast)
    }

    private func columns(@ViewBuilder _ content: @escaping (Hour) -> some View) -> some View {
        HStack(alignment: .bottom, spacing: 0) {
            ForEach(hours) { hour in
                content(hour).frame(maxWidth: .infinity)
            }
        }
    }

    private func barHeight(_ hour: Hour) -> CGFloat { max(4, hour.rain * 0.62) }

    private var spokenForecast: String {
        hours.map { "\($0.label), \(Int($0.temperature)) degrees, \(Int($0.rain)) percent rain" }.joined(separator: ". ")
    }
}

/// A smooth line through every hour's temperature.
private struct TemperatureLine: View {
    let temperatures: [Double]
    let low: Double
    let high: Double

    var body: some View {
        Canvas { context, size in
            guard temperatures.count > 1, high > low else { return }
            let column = size.width / CGFloat(temperatures.count)
            let points = temperatures.enumerated().map { index, temperature in
                CGPoint(x: (CGFloat(index) + 0.5) * column, y: 10 + (high - temperature) / (high - low) * 50)
            }
            context.stroke(
                Self.curve(through: points),
                with: .color(Color(.seriesGTWC)),
                style: StrokeStyle(lineWidth: 3.5, lineCap: .round, lineJoin: .round)
            )
            for point in points {
                let dot = Path(ellipseIn: CGRect(x: point.x - 4.5, y: point.y - 4.5, width: 9, height: 9))
                context.fill(dot, with: .color(Color(.card)))
                context.stroke(dot, with: .color(Color(.seriesGTWC)), lineWidth: 3)
            }
        }
    }

    /// A Catmull-Rom curve, which passes through every point.
    private static func curve(through points: [CGPoint]) -> Path {
        var path = Path()
        path.move(to: points[0])
        for index in 0..<(points.count - 1) {
            let before = points[max(index - 1, 0)]
            let from = points[index]
            let to = points[index + 1]
            let after = points[min(index + 2, points.count - 1)]
            path.addCurve(
                to: to,
                control1: CGPoint(x: from.x + (to.x - before.x) / 6, y: from.y + (to.y - before.y) / 6),
                control2: CGPoint(x: to.x - (after.x - from.x) / 6, y: to.y - (after.y - from.y) / 6)
            )
        }
        return path
    }
}
