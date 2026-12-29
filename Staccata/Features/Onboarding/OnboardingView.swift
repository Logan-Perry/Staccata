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
    /// The colors of the page before the lights went out. The scene keeps them in the dark.
    @State private var sceneColors: ColorScheme?
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isDark: Bool { flow.step == .reveal }

    static let shape = UnevenRoundedRectangle(topLeadingRadius: 38, topTrailingRadius: 38, style: .continuous)

    private var layout: OnboardingLayout {
        OnboardingLayout(size: size, safeTop: safeTop, planned: flow.step.panel, content: heights[flow.step] ?? 0)
    }

    var body: some View {
        let layout = layout
        ZStack(alignment: .top) {
            ZStack(alignment: .top) {
                Group {
                    OnboardingBackdrop(width: size.width)
                    scene(layout)
                }
                .environment(\.colorScheme, sceneColors ?? colorScheme)
                RevealDark(center: UnitPoint(x: 0.5, y: layout.point(201, 345).y / size.height))
                    .opacity(isDark ? 1 : 0)
                    .animation(.easeInOut(duration: Reveal.dark), value: isDark)
                Group {
                    panel(layout)
                    buttons
                }
                // In the first opening the pad becomes the panel.
                .openingReveal(.card)
            }
            // As one picture, so nothing shines through while it fades to the app.
            .compositingGroup()
            .opacity(flow.isLanding ? 0 : 1)
            .animation(.easeInOut(duration: Landing.fade), value: flow.isLanding)
            TurningHelmet(stage: stage(layout))
            front(layout)
            if flow.step == .helmet || flow.step == .stripe {
                HelmetHandle(motion: flow.helmet)
                    .frame(width: 300 * layout.scale, height: 290 * layout.scale)
                    .position(layout.point(201, 345))
            }
            if flow.step.bars != nil { topBar.transition(.opacity) }
        }
        .environment(\.colorScheme, isDark ? .dark : sceneColors ?? colorScheme)
        .allowsHitTesting(!flow.isLanding)
        // For the clock and the battery at the top.
        .preferredColorScheme(isDark ? .dark : nil)
        .onChange(of: isDark) {
            if isDark { sceneColors = colorScheme }
        }
        .task(id: isDark) {
            // Until the system has its own colors back.
            guard !isDark, sceneColors != nil else { return }
            try? await Task.sleep(for: .seconds(0.8))
            if !Task.isCancelled { sceneColors = nil }
        }
        .task(id: flow.stepStart) { await playTaps() }
        .onChange(of: scenePhase) {
            if scenePhase == .active { Task { await flow.checkSettings(in: app) } }
        }
        #if DEBUG
        .alert(
            "Test: \u{201C}Staccata\u{201D} Would Like to Send You Notifications",
            isPresented: Binding(get: { flow.asksPretend }, set: { flow.asksPretend = $0 })
        ) {
            Button("Don't Allow") { flow.answerAlerts(false, in: app) }
            Button("Allow") { flow.answerAlerts(true, in: app) }
        } message: {
            Text("Notifications may include alerts, sounds, and icon badges.")
        }
        #endif
        .frame(width: size.width, height: size.height)
        .animation(reduceMotion ? .easeInOut(duration: 0.3) : .spring(response: 0.6, dampingFraction: 0.86), value: flow.step)
        .animation(reduceMotion ? nil : .spring(response: 0.6, dampingFraction: 0.86), value: layout.panel)
    }

    private func stage(_ layout: OnboardingLayout) -> HelmetStage {
        let draft = app.settings.draft
        return HelmetStage(
            step: flow.step, layout: layout,
            // Who skipped the painting has our own colors from then on.
            paint: flow.step < .alerts ? draft.tones : draft.helmet.tones,
            proTrack: app.proRace.map { StageTrack(flat: app.library.path(forImage: $0.circuitImage)) },
            readyTrack: app.firstRace.flatMap { DrawnTrack.stage($0, library: app.library) },
            button: flow.isLanding ? app.shell.profileButton : nil,
            reduceMotion: reduceMotion, motion: flow.helmet, time: flow.time
        )
    }

    /// The taps that go with what happens in the scene.
    private func playTaps() async {
        guard !reduceMotion else { return }
        func tap(_ style: UIImpactFeedbackGenerator.FeedbackStyle, at time: Double) async {
            try? await Task.sleep(for: .seconds(time - flow.time(at: .now)))
            if !Task.isCancelled { UIImpactFeedbackGenerator(style: style).impactOccurred() }
        }
        switch flow.step {
        case .reveal: await tap(.medium, at: Reveal.lights.lowerBound)
        case .alerts:
            for time in RaceStart.reds { await tap(.light, at: time) }
            await tap(.medium, at: RaceStart.go)
        default: break
        }
    }

    // MARK: The scene

    /// Everything on the mountains, on the design's screen.
    private func scene(_ layout: OnboardingLayout) -> some View {
        onDesign(layout) {
            switch flow.step {
            case .welcome: WelcomeScene(flow: flow).transition(.opacity)
            case .series: StartingGrid(picked: app.settings.draft.picked).transition(.opacity)
            case .pro: ProScene(flow: flow).transition(.opacity)
            case .ready: ReadyScene(flow: flow).transition(.opacity)
            default: EmptyView()
            }
        }
    }

    /// What is in front of the helmet.
    private func front(_ layout: OnboardingLayout) -> some View {
        onDesign(layout) {
            switch flow.step {
            case .alerts: AlertsScene(flow: flow).transition(.opacity)
            case .pro: ProLabel(flow: flow).transition(.opacity)
            default: EmptyView()
            }
        }
    }

    private func onDesign(_ layout: OnboardingLayout, @ViewBuilder content: () -> some View) -> some View {
        ZStack(alignment: .topLeading) { content() }
        .frame(width: OnboardingLayout.design.width, height: OnboardingLayout.design.height, alignment: .topLeading)
        .scaleEffect(layout.scale, anchor: .topLeading)
        .offset(x: layout.origin.x, y: layout.origin.y)
        .frame(width: size.width, height: size.height, alignment: .topLeading)
    }

    // MARK: The panel

    private func panel(_ layout: OnboardingLayout) -> some View {
        ZStack(alignment: .top) {
            // In the dark there is only the button.
            OnboardingPanelSurface()
                .offset(y: isDark ? layout.panel + 80 : 0)
                .environment(\.colorScheme, sceneColors ?? colorScheme)
            content
                .id(flow.step)
                // The old words are gone before the panel is far away from them.
                .transition(.asymmetric(
                    insertion: .opacity.animation(.easeOut(duration: 0.3).delay(0.15)), removal: .opacity.animation(.easeOut(duration: 0.18))
                ))
                .frame(maxWidth: 500)
                .frame(height: layout.contentRoom)
        }
        .frame(width: size.width, height: layout.panel, alignment: .top)
        .openingPart(.panel)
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
            if flow.step == .pro, !typeSize.isAccessibilitySize {
                OnboardingLegalLinks().padding(.top, -4).transition(.opacity)
            }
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
        // Also after going back from the trial.
        if flow.step == .pro { plan.isPro = false }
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
    var spacing: CGFloat = 6
    var alignment = HorizontalAlignment.leading
    /// How much of the title and of the line is there. They come up a little.
    var shown = [1.0, 1.0]
    @AccessibilityFocusState private var isFocused: Bool
    @Environment(Opening.self) private var opening: Opening?

    var body: some View {
        VStack(alignment: alignment, spacing: spacing) {
            Text(title)
                .openingPart(.heading)
                .font(.largeTitle.bold())
                .foregroundStyle(Color(.ink))
                .opacity(shown[0])
                .offset(y: 12 * (1 - shown[0]))
                .accessibilityAddTraits(.isHeader)
                .accessibilityValue(step.bars.map { "Step \($0) of 4" } ?? "")
                .accessibilityFocused($isFocused)
            if !detail.isEmpty {
                Text(detail)
                    .openingPart(.line)
                    .font(.body)
                    .foregroundStyle(Color(.inkSecondary))
                    .opacity(shown[1])
                    .offset(y: 12 * (1 - shown[1]))
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .multilineTextAlignment(alignment == .center ? .center : .leading)
        .frame(maxWidth: .infinity, alignment: alignment == .center ? .center : .leading)
        .padding(.horizontal, Theme.textMargin)
        .padding(.top, top)
        .task(id: opening?.isPlaying) {
            // The opening says our name first.
            guard opening?.isPlaying != true else { return }
            // VoiceOver only takes it once the old step is gone.
            try? await Task.sleep(for: .seconds(0.7))
            isFocused = true
        }
    }
}

/// What is on the panel in each step.
private struct OnboardingContent: View {
    let flow: Onboarding
    @Environment(AppModel.self) private var app
    /// Stays, also while it fades out and the flow is already further.
    @State private var step: Onboarding.Step?

    var body: some View {
        Group {
            switch step ?? flow.step {
            case .welcome:
                OnboardingTitle(step: .welcome, title: "Every race. One app.", detail: "Schedules, results and news from \(Self.seriesCount) series.")
            case .series: SeriesChoice()
            case .helmet: 
                VStack(spacing: 24) {
                    OnboardingTitle(step: .helmet, title: "Paint your helmet", detail: "It's your picture all over the app.")
                    ColorChoice(part: .body, motion: flow.helmet)
                }
            case .stripe: 
                VStack(spacing: 24) {
                    OnboardingTitle(step: .stripe, title: "Now the stripe", detail: "Turn it with your finger to see every side.")
                    ColorChoice(part: .stripe, motion: flow.helmet)
                }
            case .reveal: RevealWords(flow: flow)
            case .alerts: 
                OnboardingTitle(
                    step: .alerts, title: "Never miss a start", detail: "A heads-up 15 minutes before every race in the series you follow."
                )
            case .pro: ProOffer()
            case .ready:
                OnboardingTitle(
                    step: .ready, title: "You're on the grid",
                    detail: [app.firstRaceSentence, app.trialSentence].compactMap(\.self).joined(separator: " ")
                )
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
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let isOff = isOff
        Button(action: act) {
            MainButtonLabel(title: title, isOff: isOff, height: OnboardingLayout.buttonHeight).openingPart(.button)
        }
        .buttonStyle(.pressable)
        .disabled(isOff)
        .animation(.easeOut(duration: 0.2), value: isOff)
        .accessibilityShowsLargeContentViewer()
    }

    private var isOff: Bool {
        switch flow.step {
        case .series: app.settings.draft.picked.isEmpty
        case .helmet: app.settings.draft.body == nil
        default: false
        }
    }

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
        case .helmet: return app.settings.draft.body == nil ? "Pick a Color" : "Next"
        case .stripe: return app.settings.draft.stripe == nil ? "Keep It Plain" : "That's Mine"
        case .reveal: return "Continue"
        case .alerts: return "Turn On Alerts"
        case .pro: return "Start 7-Day Free Trial"
        case .ready: return "See Today's Races"
        }
    }

    private func act() {
        switch flow.step {
        case .alerts: Task { await flow.turnOnAlerts(in: app) }
        case .pro:
            // A stand-in until StoreKit is connected.
            app.plan.isPro = true
            app.nextStep(of: flow)
        case .ready:
            app.start(from: flow, reduceMotion: reduceMotion)
        default: app.nextStep(of: flow)
        }
    }
}

/// One quiet button, or one line of text.
private struct OnboardingQuietLine: View {
    let flow: Onboarding
    @Environment(AppModel.self) private var app
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        switch flow.step {
        case .helmet, .stripe:
            button("Surprise Me") { app.surprise(flow.step == .helmet ? .body : .stripe, motion: flow.helmet, isStill: reduceMotion) }
        case .welcome: note("Free to use, no account needed")
        case .series:
            let isAll = app.settings.draft.picked.count == Series.allCases.count
            button(isAll ? "Clear All" : "Follow All") {
                withAnimation(Theme.spring) { app.settings.draft.picked = isAll ? [] : Series.allCases }
            }
        case .alerts: button("Not Now") { flow.answerAlerts(false, in: app) }
        case .pro: button("Continue Free", height: 40) { app.skipStep(of: flow) }
        case .reveal: Color.clear.frame(height: 44)
        case .ready: note("You can change all of this in your profile")
        }
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(.subheadline)
            .foregroundStyle(Color(.inkSecondary))
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .openingPart(.note)
            .padding(.horizontal, Theme.textMargin)
            .frame(height: 44)
    }

    private func button(_ title: String, height: CGFloat = 44, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.headline.weight(.medium))
                .foregroundStyle(Color(.ink))
                .lineLimit(1)
                .padding(.horizontal, 24)
                .frame(height: height)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityShowsLargeContentViewer()
    }
}
