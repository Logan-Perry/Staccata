//
//  ContentView.swift
//  Staccata
//
//  Created by Logan Perry on 5/10/26.
//

import SwiftUI

struct ContentView: View {
    @State private var app: AppModel
    @Environment(\.scenePhase) private var scenePhase

    init(app: AppModel = AppModel()) {
        _app = State(initialValue: app)
    }

    var body: some View {
        @Bindable var shell = app.shell

        TabView(selection: Binding(get: { shell.tab }, set: { shell.select($0) })) {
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
            Tab(value: AppTab.search, role: .search) {
                TabStack(tab: .search) { SearchView() }
            }
        }
        .tint(Color(.ink))
        // The tab bar only shrinks to make room for the live bar beside it.
        .tabBarMinimizeBehavior(app.showsLiveBar ? .onScrollDown : .never)
        .tabViewBottomAccessory(isEnabled: app.showsLiveBar) { LiveBar() }
        .tabViewSearchActivation(.searchTabSelection)
        .sheet(isPresented: $shell.showsSettings) { SettingsView() }
        .fullScreenCover(isPresented: $shell.showsPro) { ProView() }
        .environment(app)
        .task {
            if app.library.phase != .loaded { await app.load() }
        }
        .task(id: scenePhase) {
            if scenePhase == .active { await app.live.run() }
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
                    destination(route)
                }
        }
        .tint(Color(.brandAccent))
    }

    @ViewBuilder
    private func destination(_ route: Route) -> some View {
        switch route {
        case .liveRace(let id):
            if let weekend = app.library.weekend(id) { LiveRaceView(weekend: weekend) } else { MissingPage() }
        case .race(let id):
            if let weekend = app.library.weekend(id) { RaceView(weekend: weekend) } else { MissingPage() }
        case .result(let id):
            if let result = app.library.result(id) { ResultView(result: result) } else { MissingPage() }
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
