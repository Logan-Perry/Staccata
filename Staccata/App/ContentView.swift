//
//  ContentView.swift
//  Staccata
//
//  Created by Logan Perry on 5/10/26.
//

import SwiftUI
import UIKit
import WidgetKit

struct ContentView: View {
    @State private var app: AppModel
    @State private var opening: Opening
    @State private var onboarding = Onboarding()
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// - Parameter opens: Whether the loading animation may play. It only does for a fresh start into Today, and
    ///   not when the app was already running without a screen.
    init(app: AppModel, opens: Bool = false) {
        _app = State(initialValue: app)
        let isFirst = !app.settings.hasStarted
        var plays = opens && (isFirst || app.library.phase != .loaded)
        #if DEBUG
        // To look at one step of the onboarding.
        if UserDefaults.standard.object(forKey: "onboardingStep") != nil { plays = false }
        #endif
        _opening = State(initialValue: Opening(plays: plays, isFirst: isFirst))
    }

    var body: some View {
        tabs
            .onOpenURL {
                opening.skip()
                app.open($0)
            }
            .onChange(of: [app.settings.followed.map(\.rawValue).sorted(), app.settings.seriesOrder.map(\.rawValue), app.settings.helmet.summary,
                           app.settings.palette.summary, app.privacy.summary]) {
                WidgetCenter.shared.reloadAllTimelines()
            }
            .onChange(of: scenePhase, initial: true) {
                app.isInBackground = scenePhase == .background
                guard scenePhase == .active else { return }
                // A widget can have changed it.
                app.privacy.reload()
                if app.library.phase == .loaded, !opening.isPlaying { app.activities.resume() }
            }
            #if DEBUG
            .task { await OnboardingTour.play(onboarding, in: app) }
            #endif
            .onChange(of: opening.welcomeStart) { opening.welcomeStart.map(onboarding.begin) }
            .onChange(of: app.shell.titleFocuses) {
                Task {
                    try? await Task.sleep(for: .seconds(0.5))
                    warmUpRacePage()
                }
            }
    }

    /// The tabs, with the onboarding and the opening on top of them.
    private var tabs: some View {
        let shell = app.shell

        return TabView(selection: Binding(get: { shell.tab }, set: { shell.select($0) })) {
            Tab("Today", systemImage: "stopwatch.fill", value: AppTab.today) {
                TabStack(tab: .today) { TodayView() }
            }
            Tab("Schedule", systemImage: "calendar", value: AppTab.schedule) {
                TabStack(tab: .schedule) { ScheduleView() }
            }
            Tab("Results", systemImage: "trophy.fill", value: AppTab.results) {
                TabStack(tab: .results) { ResultsView() }
            }
            Tab("News", systemImage: "newspaper.fill", value: AppTab.news) {
                TabStack(tab: .news) { NewsView() }
            }
            Tab("Search", systemImage: "magnifyingglass", value: AppTab.search, role: .search) {
                TabStack(tab: .search) { SearchView() }
            }
        }
        .tint(Color(.ink))
        // Choosing Search starts typing at once, and closing the field goes back to the tab before.
        .tabViewSearchActivation(.searchTabSelection)
        // The tab bar only shrinks to make room for the live bar beside it.
        .tabBarMinimizeBehavior(app.showsLiveBar ? .onScrollDown : .never)
        .tabViewBottomAccessory(isEnabled: app.isLiveBarVisible) { LiveBar() }
        // The app is under it all the time, so it can open into the real page.
        .background { TabsForVoiceOver(isHidden: !app.settings.hasStarted).accessibilityHidden(true) }
        .overlay {
            // The helmet still flies over the page after the start.
            if !app.settings.hasStarted || onboarding.isLanding {
                OnboardingView(flow: onboarding)
                    .environment(\.openingCard, opening.isFirst ? opening : nil)
                    .transition(.opacity)
            }
        }
        .overlay { if opening.isPlaying { OpeningView(opening: opening, progress: app.library.progress) } }
        // Here and not in the profile, which is closed by the time a painted helmet becomes the icon.
        .alert("The Icon Could Not Be Changed", isPresented: Binding(get: { app.icon.hasFailed }, set: { app.icon.hasFailed = $0 })) {
            Button("OK", role: .cancel) {}
        }
        .environment(app)
        .environment(opening)
        .environment(\.seriesPalette, app.settings.palette)
        .task {
            if opening.isFirst, opening.isPlaying { onboarding.begin(at: .distantFuture) }
            // Nothing heavy may run while the opening moves.
            async let opened: Void = opening.play(in: app.library, reduceMotion: reduceMotion)
            if app.library.phase != .loaded { await app.loadLibrary() }
            await opened
            await app.startWork()
            // The onboarding moves too, so it waits until that is over.
            if app.settings.hasStarted { warmUpRacePage() }
        }
    }
}

extension ContentView {
    /// The first race page of a session takes much longer to build than the ones after it. Building one
    /// out of sight while the app starts means the first tapped card opens at once too.
    private func warmUpRacePage() {
        guard let weekend = app.weekends.first(where: { $0.raceStart > app.now && $0.circuitImage != nil }),
              let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first
        else { return }
        let page = UIHostingController(rootView: NavigationStack { RaceView(weekend: weekend) }
            .environment(app).environment(\.seriesPalette, app.settings.palette))
        // Never shown. A page is only built once it is in a window.
        let window = UIWindow(windowScene: scene)
        window.rootViewController = page
        page.view.frame = window.bounds
        page.view.setNeedsLayout()
        page.view.layoutIfNeeded()
        _ = page.sizeThatFits(in: window.bounds.size)
    }
}

/// Hides the tabs from VoiceOver while the onboarding is over them. `accessibilityHidden` does not reach into a tab view.
private struct TabsForVoiceOver: UIViewRepresentable {
    let isHidden: Bool

    func makeUIView(context: Context) -> Finder { Finder() }

    func updateUIView(_ view: Finder, context: Context) {
        view.isTabHidden = isHidden
        view.apply()
    }

    final class Finder: UIView {
        var isTabHidden = false

        override func didMoveToWindow() {
            super.didMoveToWindow()
            // The tabs come a moment later.
            Task { apply() }
        }

        func apply() {
            guard let root = window?.rootViewController else { return }
            var waiting = [root]
            while let controller = waiting.popLast() {
                if controller is UITabBarController {
                    controller.view.accessibilityElementsHidden = isTabHidden
                    return
                }
                waiting += controller.children
            }
        }
    }
}

/// One tab: its own navigation stack, with every pushed screen.
private struct TabStack<Root: View>: View {
    let tab: AppTab
    @ViewBuilder let root: Root
    @Environment(AppModel.self) private var app

    var body: some View {
        NavigationStack(path: Binding(
            get: { app.shell.paths[tab, default: []] },
            set: { app.shell.paths[tab] = $0 }
        )) {
            LoadingGate { root }
                .navigationDestination(for: Route.self) { route in
                    destination(route).toolbarVisibility(.hidden, for: .tabBar)
                }
        }
        .tint(Color(.brandAccent))
    }

    @ViewBuilder
    private func destination(_ route: Route) -> some View {
        switch route {
        case .liveRace(let id):
            if let weekend = app.library.weekend(id) {
                LiveRaceView(weekend: weekend)
                    .trackZoom(from: app.shell.trackSource(of: route, in: tab), page: "page-\(tab)-\(id)", isPanel: true)
            } else {
                MissingPage()
            }
        case .race(let id):
            if let weekend = app.library.weekend(id) {
                RaceView(weekend: weekend)
                    .trackZoom(from: app.shell.trackSource(of: route, in: tab), page: "page-\(tab)-\(id)", isPanel: true)
            } else {
                MissingPage()
            }
        case .result(let id):
            if let result = app.library.result(id) { ResultView(result: result) } else { MissingPage() }
        case .weekend(let id):
            WeekendView(week: id)
        case .profile:
            SettingsView()
        case .pro:
            ProView()
        case .info(let page):
            InfoPageView(page: page)
        case .article:
            if let article = app.library.news?.lead { ArticleView(article: article) } else { MissingPage() }
        }
    }
}

private struct MissingPage: View {
    var body: some View {
        ContentUnavailableView("This page is not available", systemImage: "questionmark.circle")
    }
}

/// Shows the content once the data is loaded, or a way to try again.
private struct LoadingGate<Content: View>: View {
    @ViewBuilder let content: Content
    @Environment(AppModel.self) private var app

    var body: some View {
        switch app.library.phase {
        case .loaded:
            content
        case .loading:
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(.appBackground))
        case .failed:
            ContentUnavailableView {
                Label("Could not load the races", systemImage: "exclamationmark.triangle")
            } actions: {
                Button("Try Again") { Task { await app.load() } }
            }
            .background(Color(.appBackground))
        }
    }
}

#Preview("Race day, light") { ContentView(app: .preview()) }
#Preview("Race day, dark") { ContentView(app: .preview()).preferredColorScheme(.dark) }
#Preview("Load failure") {
    ContentView(app: .preview { $0.newsRepository = FailingNewsRepository() })
}
