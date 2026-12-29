//
//  OnboardingView.swift
//  Staccata
//

import SwiftUI

/// What everyone sees before the app opens for the first time: one scene that never moves, one panel that changes
/// its height, and one main button that is always at the same place.
struct OnboardingView: View {
    let flow: Onboarding

    var body: some View {
        GeometryReader { proxy in
            OnboardingBody(
                flow: flow,
                size: CGSize(
                    width: proxy.size.width,
                    height: proxy.size.height + proxy.safeAreaInsets.top + proxy.safeAreaInsets.bottom
                ),
                safeTop: proxy.safeAreaInsets.top
            )
            .ignoresSafeArea()
        }
    }
}

private struct OnboardingBody: View {
    let flow: Onboarding
    let size: CGSize
    let safeTop: CGFloat
    /// How high the content of every step really is.
    @State private var heights: [Onboarding.Step: CGFloat] = [:]
    @Environment(AppModel.self) private var app
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    static let shape = UnevenRoundedRectangle(topLeadingRadius: 38, topTrailingRadius: 38, style: .continuous)

    private var layout: OnboardingLayout {
        OnboardingLayout(size: size, safeTop: safeTop, planned: flow.step.panel, content: heights[flow.step] ?? 0)
    }

    var body: some View {
        let layout = layout
        ZStack(alignment: .top) {
            OnboardingBackdrop(width: size.width)
            scene(layout)
            panel(layout)
            buttons
            if flow.step.bars != nil { topBar.transition(.opacity) }
        }
        .frame(width: size.width, height: size.height)
        .animation(reduceMotion ? .easeInOut(duration: 0.3) : .spring(response: 0.6, dampingFraction: 0.86), value: flow.step)
        .animation(reduceMotion ? nil : .spring(response: 0.6, dampingFraction: 0.86), value: layout.panel)
    }

    // MARK: The scene

    /// Everything on the mountains, on the design's screen.
    private func scene(_ layout: OnboardingLayout) -> some View {
        ZStack(alignment: .topLeading) {
            switch flow.step {
            case .welcome: WelcomeScene(flow: flow).transition(.opacity)
            case .series: StartingGrid(picked: app.settings.draft.picked).transition(.opacity)
            default: EmptyView()
            }
        }
        .frame(width: OnboardingLayout.design.width, height: OnboardingLayout.design.height, alignment: .topLeading)
        .scaleEffect(layout.scale, anchor: .topLeading)
        .offset(x: layout.origin.x, y: layout.origin.y)
        .frame(width: size.width, height: size.height, alignment: .topLeading)
    }

    // MARK: The panel

    private func panel(_ layout: OnboardingLayout) -> some View {
        ZStack(alignment: .top) {
            OnboardingPanelSurface()
            content
                .id(flow.step)
                .transition(.opacity)
                .frame(maxWidth: 500)
                .frame(height: layout.contentRoom)
        }
        .frame(width: size.width, height: layout.panel, alignment: .top)
        .frame(height: size.height, alignment: .bottom)
    }

    private var content: some View {
        let step = flow.step
        return ScrollView {
            OnboardingContent(flow: flow)
                .fixedSize(horizontal: false, vertical: true)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { heights[step] = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollIndicators(.hidden)
        .scrollEdgeEffectHidden(true, for: .all)
        .clipShape(Self.shape)
    }

    // MARK: The buttons

    private var buttons: some View {
        VStack(spacing: 3) {
            OnboardingMainButton(flow: flow)
                .padding(.horizontal, Theme.margin)
            OnboardingQuietLine(flow: flow)
                .frame(minHeight: 44)
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .frame(maxWidth: 500)
        .frame(height: OnboardingLayout.buttonBottom + OnboardingLayout.buttonHeight, alignment: .top)
        .frame(height: size.height, alignment: .bottom)
    }

    // MARK: The top

    private var topBar: some View {
        HStack {
            Button { flow.back() } label: {
                Image(systemName: "chevron.left")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Color(.ink))
                    .frame(width: 44, height: 44)
                    .contentShape(Circle())
            }
            .headerGlass()
            .accessibilityLabel("Back")
            Spacer()
            if flow.step.hasSkip {
                Button { app.skipStep(of: flow) } label: {
                    Text("Skip")
                        .font(.headline.weight(.medium))
                        .foregroundStyle(Color(.ink))
                        .padding(.horizontal, 17)
                        .frame(height: 44)
                        .contentShape(Capsule())
                }
                .headerGlass(in: Capsule())
                .transition(.opacity)
            }
        }
        .overlay { ProgressBars(filled: flow.step.bars ?? 0) }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .padding(.horizontal, Theme.margin)
        .frame(height: 44)
        .padding(.top, safeTop - 2)
    }
}

extension AppModel {
    func skipStep(of flow: Onboarding) {
        applyDraft()
        flow.skip()
    }

    func nextStep(of flow: Onboarding) {
        applyDraft()
        flow.next()
    }
}

/// Four bars that fill up. VoiceOver gets the same from the title.
private struct ProgressBars: View {
    let filled: Int

    var body: some View {
        HStack(spacing: 6) {
            ForEach(1...4, id: \.self) { index in
                Capsule()
                    .fill(Color(.surfaceFill))
                    .overlay { Capsule().fill(Color(.ink)).opacity(index <= filled ? 1 : 0) }
                    .frame(width: 35, height: 5)
            }
        }
        .accessibilityHidden(true)
    }
}

/// The mountains, the same as behind every panel.
struct OnboardingBackdrop: View {
    let width: CGFloat

    var body: some View {
        ZStack(alignment: .top) {
            Color(.sceneFloor)
            Color(.appBackground).frame(height: 190)
            Image("scene-mountains")
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: width)
        }
        .accessibilityHidden(true)
    }
}

struct OnboardingPanelSurface: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        OnboardingBody.shape
            .fill(Color(.panel))
            .shadow(color: .black.opacity(colorScheme == .dark ? 0.4 : 0.18), radius: 28, y: -2)
            // Not under a panel that grows a little past its height.
            .padding(.bottom, -60)
    }
}

// MARK: - The words

/// The title of a step and the line under it. VoiceOver starts here on every step.
struct OnboardingTitle: View {
    let step: Onboarding.Step
    let title: String
    var detail = ""
    var top: CGFloat = 26
    @AccessibilityFocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.largeTitle.bold())
                .foregroundStyle(Color(.ink))
                .accessibilityAddTraits(.isHeader)
                .accessibilityValue(step.bars.map { "Step \($0) of 4" } ?? "")
                .accessibilityFocused($isFocused)
            if !detail.isEmpty {
                Text(detail).font(.body).foregroundStyle(Color(.inkSecondary))
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Theme.textMargin)
        .padding(.top, top)
        .task {
            // VoiceOver only takes it once the old step is gone.
            try? await Task.sleep(for: .seconds(0.7))
            isFocused = true
        }
    }
}

/// What is on the panel in each step.
private struct OnboardingContent: View {
    let flow: Onboarding
    /// Stays, also while it fades out and the flow is already further.
    @State private var step: Onboarding.Step?

    var body: some View {
        Group {
            switch step ?? flow.step {
            case .welcome:
                OnboardingTitle(step: .welcome, title: "Every race. One app.", detail: "Schedules, results and news from \(Self.seriesCount) series.")
            case .series: SeriesChoice()
            case .helmet: OnboardingTitle(step: .helmet, title: "Paint your helmet")
            case .stripe: OnboardingTitle(step: .stripe, title: "Now the stripe")
            case .reveal: OnboardingTitle(step: .reveal, title: "Looks fast.")
            case .alerts: OnboardingTitle(step: .alerts, title: "Never miss a start")
            case .pro: OnboardingTitle(step: .pro, title: "Every lap, live")
            case .ready: OnboardingTitle(step: .ready, title: "You're on the grid")
            }
        }
        .onAppear { step = step ?? flow.step }
    }

    /// "six", counted.
    private static let seriesCount: String = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .spellOut
        formatter.locale = Locale(identifier: "en_US")
        return formatter.string(from: Series.allCases.count as NSNumber) ?? "\(Series.allCases.count)"
    }()
}

// MARK: - The two buttons

private struct OnboardingMainButton: View {
    let flow: Onboarding
    @Environment(AppModel.self) private var app

    var body: some View {
        let isOff = isOff
        Button(action: act) {
            MainButtonLabel(title: title, isOff: isOff, height: OnboardingLayout.buttonHeight)
        }
        .buttonStyle(.pressable)
        .disabled(isOff)
        .animation(.easeOut(duration: 0.2), value: isOff)
        .accessibilityShowsLargeContentViewer()
    }

    private var isOff: Bool { flow.step == .series && app.settings.draft.picked.isEmpty }

    private var title: String {
        switch flow.step {
        case .welcome: return "Get Started"
        case .series:
            let count = app.settings.draft.picked.count
            return switch count {
            case 0: "Pick at Least One"
            case 1: "Follow One Series"
            case Series.allCases.count: "Follow All \(count) Series"
            default: "Follow \(count) Series"
            }
        case .ready: return "See Today's Races"
        default: return "Next"
        }
    }

    private func act() {
        switch flow.step {
        case .ready:
            app.nextStep(of: flow)
            withAnimation(.easeInOut(duration: 0.45)) { app.settings.hasStarted = true }
            Task { await app.syncRaceStarts() }
        default: app.nextStep(of: flow)
        }
    }
}

/// One quiet button, or one line of text.
private struct OnboardingQuietLine: View {
    let flow: Onboarding
    @Environment(AppModel.self) private var app

    var body: some View {
        switch flow.step {
        case .welcome: note("Free to use, no account needed")
        case .series:
            let isAll = app.settings.draft.picked.count == Series.allCases.count
            button(isAll ? "Clear All" : "Follow All") {
                withAnimation(Theme.spring) { app.settings.draft.picked = isAll ? [] : Series.allCases }
            }
        case .ready: note("You can change all of this in your profile")
        default: Color.clear.frame(height: 44)
        }
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(.subheadline)
            .foregroundStyle(Color(.inkSecondary))
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .padding(.horizontal, Theme.textMargin)
            .frame(height: 44)
    }

    private func button(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.headline.weight(.medium))
                .foregroundStyle(Color(.ink))
                .lineLimit(1)
                .padding(.horizontal, 24)
                .frame(height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityShowsLargeContentViewer()
    }
}
