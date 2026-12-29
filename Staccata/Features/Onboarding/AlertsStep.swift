//
//  AlertsStep.swift
//  Staccata
//

import SwiftUI
import UIKit

/// The times of the start, from the first red light to the notification.
nonisolated enum RaceStart {
    static let reds = [0.8, 1.3, 1.8, 2.3, 2.75]
    static let go = 3.65
    static let banner = 4.15
}

extension Onboarding {
    /// Only ever called by a tap on Turn On Alerts, because iOS asks once and never again.
    func turnOnAlerts(in app: AppModel) async {
        guard !isAsking else { return }
        isAsking = true
        defer { isAsking = false }
        #if DEBUG
        if await PretendAlerts.isOn() {
            asksPretend = true
            return
        }
        #endif
        switch await app.reminders.permission() {
        case .notDetermined: answerAlerts(await app.reminders.requestPermission(), in: app)
        case .denied:
            // iOS does not ask again, but its settings can still turn them on.
            waitsForSettings = true
            if let url = URL(string: UIApplication.openNotificationSettingsURLString) { await UIApplication.shared.open(url) }
        default: answerAlerts(true, in: app)
        }
    }

    /// Back from the iOS settings.
    func checkSettings(in app: AppModel) async {
        guard waitsForSettings else { return }
        waitsForSettings = false
        if await app.reminders.permission() == .authorized { answerAlerts(true, in: app) }
    }

    /// Also for Not Now, which must not ask iOS, so Profile can still do that later.
    func answerAlerts(_ isOn: Bool, in app: AppModel) {
        guard step == .alerts else { return }
        app.settings.raceStartAlerts = isOn
        app.nextStep(of: self)
    }
}

/// Five start lights, and the notification that comes with the start.
struct AlertsScene: View {
    let flow: Onboarding
    @Environment(AppModel.self) private var app
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The next real race of a series they follow.
    private var race: RaceWeekend? { app.weekends.first { $0.raceStart > app.now } }

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { context in
            let time = reduceMotion ? 100 : flow.time(at: context.date)
            ZStack(alignment: .topLeading) {
                Button { if !reduceMotion { flow.replay() } } label: {
                    lights(time < RaceStart.go ? RaceStart.reds.count { time >= $0 } : 0, at: time)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Start lights")
                .accessibilityHint("Plays the start again")
                .offset(x: 41, y: 204)
                if let race, time >= RaceStart.banner {
                    let come = Self.drop((time - RaceStart.banner) / 0.55)
                    banner(race)
                        .opacity(Curve.clamp((time - RaceStart.banner) / 0.15))
                        .offset(x: 16, y: 116 - 90 * (1 - come))
                }
            }
        }
    }

    /// Down from the top, a little too far, and back.
    private static func drop(_ x: Double) -> Double {
        let x = Curve.clamp(x) - 1
        return 1 + 2.3 * x * x * x + 1.3 * x * x
    }

    private func lights(_ count: Int, at time: Double) -> some View {
        HStack(spacing: 17.2) {
            ForEach(0..<5, id: \.self) { index in
                let isRed = index < count
                Circle()
                    .fill(RadialGradient(
                        colors: isRed
                            ? [Color(red: 1, green: 0.42, blue: 0.3), Color(red: 1, green: 0.16, blue: 0.08), Color(red: 0.86, green: 0.07, blue: 0.02)]
                            : [Color(white: 0.22), Color(white: 0.15), Color(white: 0.12)],
                        center: UnitPoint(x: 0.4, y: 0.32), startRadius: 1, endRadius: 30
                    ))
                    .frame(width: 44, height: 44)
                    .shadow(color: Color(red: 1, green: 0.2, blue: 0.1).opacity(isRed ? 0.75 : 0), radius: 9)
            }
        }
        .frame(width: 318, height: 71)
        .background {
            RoundedRectangle.card(24)
                .fill(Color(red: 20 / 255, green: 20 / 255, blue: 22 / 255))
                .stroke(.white.opacity(0.08), lineWidth: 1)
                .shadow(color: .black.opacity(0.28), radius: 16, y: 12)
        }
        .contentShape(RoundedRectangle.card(24))
    }

    private func banner(_ race: RaceWeekend) -> some View {
        HStack(spacing: 14) {
            Image("icon-brake-pad")
                .resizable()
                .frame(width: 42, height: 42)
                .clipShape(RoundedRectangle.card(10))
            VStack(alignment: .leading, spacing: 1) {
                HStack(alignment: .firstTextBaseline) {
                    Text(race.spokenName).font(.subheadline.weight(.semibold)).foregroundStyle(Color(.ink))
                    Spacer(minLength: 8)
                    Text("now").font(.footnote).foregroundStyle(Color(.inkSecondary))
                }
                Text("Starts in 15 minutes").font(.subheadline).foregroundStyle(Color(.ink))
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .padding(.horizontal, 15)
        .frame(width: 370, height: 74)
        .background(.regularMaterial, in: RoundedRectangle.card(26))
        .overlay { RoundedRectangle.card(26).strokeBorder(.white.opacity(0.25), lineWidth: 1) }
        .shadow(color: .black.opacity(0.14), radius: 16, y: 8)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("An alert looks like this: \(race.spokenName), starts in 15 minutes")
    }
}
