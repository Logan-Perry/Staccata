//
//  SharedRows.swift
//  Staccata
//

import SwiftUI

/// Text at both ends of a line. At accessibility text sizes the second part moves under the first.
struct SplitRow<Leading: View, Trailing: View>: View {
    var alignment: VerticalAlignment = .center
    @ViewBuilder let leading: Leading
    @ViewBuilder let trailing: Trailing
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 4) {
                leading
                trailing
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            HStack(alignment: alignment, spacing: 0) {
                leading
                Spacer(minLength: 8)
                trailing
            }
        }
    }
}

/// A section title with an optional text button at the right.
struct SectionHeading: View {
    let title: String
    var actionTitle: String?
    var top: CGFloat = 30
    var action: () -> Void = {}

    var body: some View {
        SplitRow(alignment: .firstTextBaseline) {
            Text(title)
                .font(.title2.bold())
                .foregroundStyle(Color(.ink))
                .accessibilityAddTraits(.isHeader)
        } trailing: {
            if let actionTitle {
                Button(action: action) {
                    Text(actionTitle)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Color(.brandAccent))
                        .padding(.vertical, 12)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                // Keeps the 44 pt hit area without changing the heading's height.
                .padding(.vertical, -12)
            }
        }
        .padding(.horizontal, Theme.textMargin)
        .padding(.top, top)
        .padding(.bottom, 12)
    }
}

struct Chevron: View {
    var body: some View {
        Image(systemName: "chevron.right")
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Color(.inkTertiary))
            .accessibilityHidden(true)
    }
}

/// "Watch on Apple TV". Opens outside the app.
struct WatchRow: View {
    let link: WatchLink
    @Environment(\.openURL) private var openURL

    var body: some View {
        Button {
            openURL(link.url)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "tv")
                    .symbolRenderingMode(.monochrome)
                    .font(.body.weight(.semibold))
                    .frame(minWidth: 23)
                Text("Watch on \(link.name)")
                    .font(.headline)
                Spacer(minLength: 8)
                Chevron()
            }
            .foregroundStyle(Color(.ink))
            .padding(.horizontal, 18)
            .frame(maxWidth: .infinity, minHeight: 56)
            .cardBackground(radius: 28)
        }
        .buttonStyle(.pressable)
        .accessibilityAddTraits(.isLink)
        .padding(.horizontal, Theme.margin)
    }
}

/// The filled red button. At most one per screen.
struct MainButtonLabel: View {
    let title: String
    var systemImage: String?
    var isDone = false
    var height: CGFloat = 54

    var body: some View {
        HStack(spacing: 10) {
            if let systemImage {
                Image(systemName: systemImage)
                    .contentTransition(.symbolEffect(.replace))
            }
            Text(title)
        }
        .font(.headline)
        .foregroundStyle(isDone ? Color(.ink) : .white)
        .frame(maxWidth: .infinity, minHeight: height)
        .background(isDone ? Color(.surfaceFill) : Color(.brandRed), in: .capsule)
        .modifier(OptionalRim(isOn: !isDone))
    }

    private struct OptionalRim: ViewModifier {
        let isOn: Bool

        func body(content: Content) -> some View {
            if isOn { content.lightRim(in: Capsule()) } else { content }
        }
    }
}

/// A race card in the sideways "Coming up" row.
struct RacePoster: View {
    let weekend: RaceWeekend
    var trackKey: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            if let venue = weekend.venueShort {
                Text(venue)
                    .font(.subheadline.weight(.medium))
            }
            Text(weekend.title)
                .font(.title3.bold())
                .lineLimit(2)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 0)
            Text(RaceTime.shortDay(weekend.raceStart))
                .font(.subheadline.weight(.semibold))
        }
        .foregroundStyle(weekend.series.onColor)
        .padding(.horizontal, 18)
        .padding(.top, 15)
        .padding(.bottom, 15)
        .frame(width: 236, alignment: .leading)
        .frame(minHeight: 276)
        .background {
            Group {
                if let image = weekend.circuitImage {
                    CircuitPicture(name: image, series: weekend.series, width: 255, trackKey: trackKey)
                } else {
                    SeriesMark(series: weekend.series, size: 72, color: weekend.series.onColor)
                }
            }
            .offset(y: 16.5)
        }
        .seriesCard(weekend.series, radius: 30)
        .accessibilityElement(children: .combine)
    }
}

/// The brake picture cropped to a rounded tile.
struct CroppedPicture: View {
    let name: String
    let pictureSize: CGFloat
    let offset: CGSize

    var body: some View {
        Color.black
            .overlay(alignment: .topLeading) {
                Image(name)
                    .resizable()
                    .frame(width: pictureSize, height: pictureSize)
                    .offset(offset)
            }
            .clipped()
            .accessibilityHidden(true)
    }
}

// MARK: - Scrolled title

private struct ScrolledTitle: ViewModifier {
    let title: String
    let subtitle: String
    let threshold: CGFloat
    @State private var isShown = false

    func body(content: Content) -> some View {
        content
            .onScrollGeometryChange(for: Bool.self) { geometry in
                geometry.contentOffset.y + geometry.contentInsets.top > threshold
            } action: { _, isPast in
                withAnimation(.easeInOut(duration: 0.2)) { isShown = isPast }
            }
            .toolbar {
                ToolbarItem(placement: .principal) {
                    VStack(spacing: 0) {
                        Text(title)
                            .font(.headline)
                            .foregroundStyle(Color(.ink))
                        Text(subtitle)
                            .font(.footnote.weight(.medium))
                            .monospacedDigit()
                            .foregroundStyle(Color(.inkSecondary))
                    }
                    .lineLimit(1)
                    .opacity(isShown ? 1 : 0)
                    .accessibilityHidden(!isShown)
                    .accessibilityElement(children: .combine)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
    }
}

extension View {
    /// Fades in a small title with a second line once the page title has scrolled away.
    func scrolledTitle(_ title: String, subtitle: String, after threshold: CGFloat = 300) -> some View {
        modifier(ScrolledTitle(title: title, subtitle: subtitle, threshold: threshold))
    }

    /// The page background, with the content held to a readable width on iPad.
    func pageBackground() -> some View {
        frame(maxWidth: 500)
            .frame(maxWidth: .infinity)
            .background(Color(.appBackground).ignoresSafeArea())
    }
}

#Preview("Rows, light") { SharedRowSamples() }
#Preview("Rows, dark") { SharedRowSamples().preferredColorScheme(.dark) }

private struct SharedRowSamples: View {
    var body: some View {
        VStack(spacing: 16) {
            SectionHeading(title: "Coming up", actionTitle: "See Schedule")
            if let url = URL(string: "https://tv.apple.com") {
                WatchRow(link: WatchLink(name: "Apple TV", url: url))
            }
            MainButtonLabel(title: "Remind Me", systemImage: "bell").padding(.horizontal)
            MainButtonLabel(title: "Reminder Set", systemImage: "checkmark", isDone: true).padding(.horizontal)
        }
        .frame(maxHeight: .infinity)
        .pageBackground()
    }
}
