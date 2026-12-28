//
//  SeriesList.swift
//  Staccata
//

import SwiftUI

/// Every series with its color and its switch. A tap on the color opens the colors to choose from under it.
struct SeriesList: View {
    @State private var open: Series?
    @Environment(AppModel.self) private var app
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Series.allCases) { series in
                if series != Series.allCases.first { Hairline().padding(.leading, 40) }
                row(series)
                if open == series {
                    SwatchRow(series: series).padding(.leading, 32).padding(.bottom, 10).transition(.opacity)
                }
            }
            if !app.settings.palette.changed.isEmpty {
                Button("Reset Series Colors") {
                    withAnimation(.easeInOut(duration: 0.25)) { app.settings.palette = SeriesPalette() }
                }
                .buttonStyle(.plain)
                .font(.body)
                .foregroundStyle(Color(.brandAccent))
                .frame(minHeight: 44)
                .padding(.top, 4)
            }
        }
        .sensoryFeedback(.selection, trigger: app.settings.palette)
    }

    private func row(_ series: Series) -> some View {
        HStack(spacing: 0) {
            SeriesName(series: series).font(.headline).accessibilityHidden(true)
            Spacer(minLength: 8)
            Button {
                withAnimation(reduceMotion ? nil : Theme.spring) { open = open == series ? nil : series }
            } label: {
                ColorDot(color: Color(app.settings.palette.color(of: series)), size: 26, isChosen: open == series)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(series.label) color, \(app.settings.palette.name(of: series))")
            .accessibilityHint(open == series ? "Closes the colors" : "Opens the colors")
            .padding(.trailing, 6)
            SeriesSwitch(series: series, isPlain: true)
        }
        .frame(minHeight: 55)
    }
}

/// The eight colors, and any other with the system's picker. Nine do not fit in one row, so there are two.
private struct SwatchRow: View {
    let series: Series
    /// What the picker is at while a finger still moves in it.
    @State private var picked: Color?
    @Environment(AppModel.self) private var app

    var body: some View {
        let chosen = app.settings.palette.color(of: series), swatch = SeriesSwatch(chosen)
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 5), spacing: 0) {
            ForEach(SeriesSwatch.allCases) { choice in
                Button {
                    picked = nil
                    app.settings.palette.set(choice.color, for: series)
                } label: {
                    ColorDot(color: Color(choice.color), size: 28, isChosen: choice == swatch)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(choice.rawValue.capitalized)
                .accessibilityAddTraits(choice == swatch ? .isSelected : [])
            }
            ColorPicker("Any color", selection: Binding(get: { picked ?? Color(chosen) }, set: { picked = $0 }), supportsOpacity: false)
                .labelsHidden()
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        // Every picture gets the new color, so this waits until the finger rests.
        .task(id: picked) {
            guard let picked else { return }
            try? await Task.sleep(for: .seconds(0.25))
            guard !Task.isCancelled else { return }
            app.settings.palette.set(SeriesColor(picked), for: series)
        }
    }
}

private extension SeriesColor {
    /// The nearest color in sRGB. The picker can also give wider ones.
    init(_ color: Color) {
        let space = CGColorSpace(name: CGColorSpace.sRGB)
        let parts = space.flatMap { UIColor(color).cgColor.converted(to: $0, intent: .defaultIntent, options: nil) }?.components ?? []
        self.init(red: parts.first ?? 0, green: parts.count > 2 ? parts[1] : parts.first ?? 0, blue: parts.count > 2 ? parts[2] : parts.first ?? 0)
    }
}
