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
    var actionWeight: Font.Weight = .medium
    var top: CGFloat = 30
    var bottom: CGFloat = 12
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
                        .font(.subheadline.weight(actionWeight))
                        .foregroundStyle(Color(.brandAccent))
                        .padding(.vertical, 13)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                // Keeps the 44 pt hit area without changing the heading's height.
                .padding(.vertical, -13)
            }
        }
        .padding(.horizontal, Theme.textMargin)
        .padding(.top, top)
        .padding(.bottom, bottom)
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

/// "Watch on Apple TV". Opens outside the app. Gray when another button on the page matters more.
struct WatchButton: View {
    let link: WatchLink
    let isMain: Bool
    @Environment(\.openURL) private var openURL

    var body: some View {
        Button { openURL(link.url) } label: {
            if isMain {
                MainButtonLabel(title: "Watch on \(link.name)", systemImage: "tv")
            } else {
                HStack(spacing: 10) {
                    Image(systemName: "tv").symbolRenderingMode(.monochrome)
                    Text("Watch on \(link.name)")
                }
                .font(.headline)
                .foregroundStyle(Color(.ink))
                .frame(maxWidth: .infinity, minHeight: 54)
                .background(Color(.surfaceFill), in: .capsule)
            }
        }
        .buttonStyle(.pressable)
        .accessibilityAddTraits(.isLink)
        .padding(.horizontal, Theme.margin)
    }
}

/// "All 10 cars" under a list, which opens the rest in place.
struct ShowAllButton: View {
    let title: String
    let isOpen: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Text(isOpen ? "Show Less" : title)
                Image(systemName: "chevron.right")
                    .font(.subheadline.weight(.semibold))
                    .rotationEffect(.degrees(isOpen ? -90 : 0))
            }
            .font(.headline)
            .foregroundStyle(Color(.ink))
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: isOpen)
        .accessibilityLabel(title)
        .accessibilityValue(isOpen ? "Open" : "Closed")
    }
}

/// Something that happened in a race.
struct Moment: Hashable {
    /// "Lap 43", "Start" or "4 AM".
    let when: String
    let title: String
    let detail: String
}

/// What happened, as a plain list: the title, the lap at the right, and the rest under it.
struct MomentList: View {
    let moments: [Moment]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(moments.enumerated()), id: \.offset) { index, moment in
                if index > 0 { Hairline() }
                VStack(alignment: .leading, spacing: 3) {
                    SplitRow(alignment: .firstTextBaseline) {
                        Text(moment.title).font(.headline).foregroundStyle(Color(.ink))
                    } trailing: {
                        Text(moment.when).font(.subheadline).foregroundStyle(Color(.inkSecondary)).layoutPriority(1)
                    }
                    Text(moment.detail).font(.subheadline).foregroundStyle(Color(.inkSecondary))
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(.vertical, 13)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(moment.when). \(moment.title). \(moment.detail)")
            }
        }
        .padding(.horizontal, Theme.textMargin)
    }
}

/// The filled button, black in light mode and white in dark mode. At most one on screen at a time.
struct MainButtonLabel: View {
    let title: String
    var systemImage: String?
    /// Turns the button gray, with a checkmark that draws itself in place of the picture.
    var isDone = false
    /// Gray, for a button that cannot be used yet.
    var isOff = false
    var height: CGFloat = 54
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 10) {
            if let systemImage {
                ZStack {
                    Image(systemName: systemImage)
                        .symbolRenderingMode(.monochrome)
                        .opacity(isDone ? 0 : 1)
                        .scaleEffect(isDone && !reduceMotion ? 0.6 : 1)
                    Image(systemName: "checkmark")
                        // Slow enough to still be drawing once the fill has faded.
                        .symbolEffect(.drawOn, options: .speed(0.55), isActive: !isDone && !reduceMotion)
                        // There at once to be drawn, and gone quickly.
                        .animation(isDone && !reduceMotion ? nil : .easeOut(duration: 0.12)) { $0.opacity(isDone ? 1 : 0) }
                }
            }
            Text(title).contentTransition(.opacity)
        }
        .font(.headline)
        .foregroundStyle(isOff ? Color(.inkSecondary) : isDone ? Color(.ink) : Color(.onMainButton))
        .frame(maxWidth: .infinity, minHeight: height)
        .background(isDone || isOff ? Color(.surfaceFill) : Color(.mainButton), in: .capsule)
        .animation(.easeOut(duration: 0.25), value: isDone)
    }
}

extension View {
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
                WatchButton(link: WatchLink(name: "Apple TV", url: url), isMain: false)
            }
            MainButtonLabel(title: "Remind Me", systemImage: "bell").padding(.horizontal)
            MainButtonLabel(title: "Reminder Set", systemImage: "bell", isDone: true).padding(.horizontal)
        }
        .frame(maxHeight: .infinity)
        .pageBackground()
    }
}
