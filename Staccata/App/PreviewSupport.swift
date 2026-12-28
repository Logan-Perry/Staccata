//
//  PreviewSupport.swift
//  Staccata
//

import SwiftUI

extension AppModel {
    /// A model that never touches the saved settings.
    static func preview(
        now: Date = FixedDateProvider.defaultDate,
        _ change: (inout AppDependencies) -> Void = { _ in }
    ) -> AppModel {
        var dependencies = AppDependencies.live
        dependencies.dateProvider = FixedDateProvider(now: now)
        change(&dependencies)
        let suite = "preview"
        let defaults = UserDefaults(suiteName: suite) ?? .standard
        defaults.removePersistentDomain(forName: suite)
        let app = AppModel(dependencies: dependencies, defaults: defaults, activitySender: QuietActivitySender(), iconChanger: QuietIconChanger())
        app.privacy.isHiding = false
        app.settings.hasStarted = true
        app.plan.isPro = true
        return app
    }
}

#if DEBUG
/// Shows the whole app at one place, with the real tab bar and navigation.
struct PreviewApp: View {
    @State private var app: AppModel

    init(
        now: Date = FixedDateProvider.defaultDate,
        tab: AppTab = .today,
        route: Route? = nil,
        setUp: (AppModel) -> Void = { _ in }
    ) {
        let app = AppModel.preview(now: now)
        app.shell.select(tab)
        if let route { app.shell.paths[tab] = [route] }
        setUp(app)
        _app = State(initialValue: app)
    }

    var body: some View { ContentView(app: app) }
}
#endif

#if DEBUG
/// Loads the sample data for a single screen shown without the tab bar.
private struct LoadedPreview: ViewModifier {
    @State private var app: AppModel

    init(now: Date, setUp: (AppModel) -> Void) {
        let app = AppModel.preview(now: now)
        setUp(app)
        _app = State(initialValue: app)
    }

    func body(content: Content) -> some View {
        Group {
            if app.library.phase == .loaded { content } else { ProgressView() }
        }
        .environment(app)
        .environment(\.seriesPalette, app.settings.palette)
        .task { await app.load() }
    }
}

extension View {
    func loadedPreview(
        now: Date = FixedDateProvider.defaultDate,
        setUp: (AppModel) -> Void = { _ in }
    ) -> some View {
        modifier(LoadedPreview(now: now, setUp: setUp))
    }
}
#endif
