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
    /// Turns the button gray, with a checkmark that draws itself in place of the picture.
    var isDone = false
    var height: CGFloat = 54
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 10) {
            if let systemImage {
                ZStack {
                    Image(systemName: systemImage)
                        .opacity(isDone ? 0 : 1)
                        .scaleEffect(isDone && !reduceMotion ? 0.6 : 1)
                    Image(systemName: "checkmark")
                        // Slow enough to still be drawing once the red has faded.
                        .symbolEffect(.drawOn, options: .speed(0.55), isActive: !isDone && !reduceMotion)
                        // There at once to be drawn, and gone quickly.
                        .animation(isDone && !reduceMotion ? nil : .easeOut(duration: 0.12)) { $0.opacity(isDone ? 1 : 0) }
                }
            }
            Text(title).contentTransition(.opacity)
        }
        .font(.headline)
        .foregroundStyle(isDone ? Color(.ink) : .white)
        .frame(maxWidth: .infinity, minHeight: height)
        .background(isDone ? Color(.surfaceFill) : Color(.brandRed), in: .capsule)
        .overlay { Color.clear.lightRim(in: Capsule()).opacity(isDone ? 0 : 1) }
        .animation(.easeOut(duration: 0.25), value: isDone)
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
            MainButtonLabel(title: "Reminder Set", systemImage: "bell", isDone: true).padding(.horizontal)
        }
        .frame(maxHeight: .infinity)
        .pageBackground()
    }
}
