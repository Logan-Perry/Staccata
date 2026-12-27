//
//  ResultView.swift
//  Staccata
//

import SwiftUI

/// One finished race: the helmet of the winner's series, and how the race was won.
///
/// Until the person asks for it, the helmet is covered and nothing on the page says who won.
struct ResultView: View {
    enum Panel: String, CaseIterable {
        case leaderboard = "Leaderboard"
        case story = "Story"
    }

    let result: RaceResult
    @State private var panel = Panel.leaderboard
    @Environment(AppModel.self) private var app

    private var isHidden: Bool { app.privacy.hides(result.id) }

    private var title: PanelTitle {
        guard !isHidden else {
            return PanelTitle(title: result.tileTitle, subtitle: "\(result.seriesLabel), \(result.date)")
        }
        let lead = result.finishers.first { $0.position == 2 }?.gapSeconds
        return PanelTitle(
            title: result.barTitle, subtitle: result.winLine,
            value: lead.map(GapText.length), valueDetail: lead == nil ? nil : "ahead",
            spokenValue: lead.map { "\(GapText.spoken($0)) ahead" }
        )
    }

    var body: some View {
        PanelPage(title: title, half: 500) {
            ZStack {
                PaintedHelmet(paint: result.series.helmet).opacity(isHidden ? 0 : 1)
                CoveredHelmet().opacity(isHidden ? 1 : 0)
            }
            .frame(width: 358)
        } buttons: {
            RaceShareLink(title: result.title, url: nil, label: "Share this result")
        } content: {
            if isHidden {
                Button(action: reveal) {
                    MainButtonLabel(title: "Show the Result", systemImage: "eye")
                }
                .buttonStyle(.pressable)
                .padding(.horizontal, Theme.margin)
                .padding(.top, 20)
                .accessibilityHint("Shows who won \(result.title)")
            } else {
                sections.transition(.opacity)
            }
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: isHidden) { _, isHidden in !isHidden }
    }

    private var sections: some View {
        VStack(alignment: .leading, spacing: 0) {
            SegmentBar(segments: Panel.allCases.map { ($0, $0.rawValue) }, selection: $panel)
                .padding(.horizontal, Theme.margin)
                .padding(.top, 16)
                .padding(.bottom, 8)
            switch panel {
            case .leaderboard: Leaderboard(result: result)
            case .story: MomentList(moments: result.story.map { Moment(when: $0.when, title: $0.title, detail: $0.detail) })
            }
            if !result.reasons.isEmpty {
                ResultReasons(title: result.driversInCar > 1 ? "How they won" : "How he won", reasons: result.reasons)
                    .padding(.top, 14)
            }
            if !result.facts.isEmpty {
                SectionHeading(title: "At a glance")
                FactGrid(
                    facts: result.facts.map { SmallFact(symbol: $0.symbol, label: $0.label, value: $0.value, detail: $0.detail) },
                    valueFont: .title2.bold()
                )
            }
            if let title = result.pointsTitle, !result.pointsAfter.isEmpty {
                SectionHeading(title: title, bottom: 4)
                ResultPoints(rows: result.pointsAfter)
            }
        }
    }

    private func reveal() {
        withAnimation(.easeInOut(duration: 0.45)) { app.privacy.reveal(result.id) }
        AccessibilityNotification.Announcement("\(result.winnerName), \(result.winLine)").post()
    }
}

/// The shape of a helmet in one gray, so nothing shows before the result does.
private struct CoveredHelmet: View {
    var body: some View {
        Image("helmet-body-black")
            .resizable()
            .renderingMode(.template)
            .scaledToFit()
            .foregroundStyle(Color(.inkTertiary))
            .accessibilityHidden(true)
    }
}

#if DEBUG
#Preview("Monaco, light") { PreviewApp(tab: .results, route: .result(id: "monaco")) }
#Preview("Monaco, dark") { PreviewApp(tab: .results, route: .result(id: "monaco")).preferredColorScheme(.dark) }
#Preview("Three drivers") { PreviewApp(tab: .results, route: .result(id: "lemans")) }
#Preview("No track, no points") { PreviewApp(tab: .results, route: .result(id: "detroit")) }
#Preview("Hidden") { PreviewApp(tab: .results, route: .result(id: "monaco")) { $0.privacy.isHiding = true } }
#Preview("Largest text") { PreviewApp(tab: .results, route: .result(id: "monaco")).dynamicTypeSize(.accessibility5) }
#endif
