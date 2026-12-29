//
//  TestingSection.swift
//  Staccata
//

#if DEBUG
import SwiftUI
import UserNotifications
import WidgetKit

// Everything in this file is only for testing. None of it may be in a Release build.

// MARK: - Starting over

/// Puts the app back to how it is right after it was installed.
enum FactoryReset {
    /// Every key the app saves begins with one of these, so a setting that is added later is erased too.
    /// `appGroup.` is not here: without its key, old settings would be copied over again.
    static let prefixes = ["settings.", "results.", "reminders.", "search.", "sample.", "schedule."]

    /// Where the app saves. Settings from before the App Group are still in `standard`.
    static var places: [UserDefaults] { [AppGroup.defaults, .standard] }

    /// Leaves nothing behind that a new `AppModel` could read. The old one must not be used afterwards.
    static func erase(_ app: AppModel, in places: [UserDefaults] = Self.places) async {
        // These also live outside of the saved settings, and write to them, so they go first.
        app.activities.turnOff()
        await app.activities.show()
        app.icon.choose(.brakePad, helmet: HelmetPaint())
        await app.icon.settle()
        app.isInBackground = true

        for defaults in places {
            for key in defaults.dictionaryRepresentation().keys where prefixes.contains(where: key.hasPrefix) {
                defaults.removeObject(forKey: key)
            }
        }
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        center.removeAllDeliveredNotifications()
    }
}

extension EnvironmentValues {
    /// Erases everything and begins again. Does nothing in previews.
    @Entry var startOver: () async -> Void = {}
}

/// The whole app, which can be replaced by a new one without quitting.
struct RestartableApp: View {
    @State private var app = AppModel.shared

    var body: some View {
        ContentView(app: app, opens: !LaunchDelegate.opensPage)
            // A new app also gets new screens, so nothing stays typed, scrolled or selected.
            .id(ObjectIdentifier(app))
            .environment(\.startOver, startOver)
    }

    private func startOver() async {
        await FactoryReset.erase(app)
        let new = AppModel()
        AppModel.shared = new
        app = new
        WidgetCenter.shared.reloadAllTimelines()
    }
}

// MARK: - The pretend alerts popup

/// iOS shows its popup for notifications once for every install, so testing needs one of our own.
enum PretendAlerts {
    /// Not one of the keys that Start Over erases, because it is there to be used right after it.
    private static let key = "testing.pretendsAlerts"

    static func isOn() async -> Bool {
        if let choice = AppGroup.defaults.object(forKey: key) as? Bool { return choice }
        return await UNUserNotificationCenter.current().notificationSettings().authorizationStatus != .notDetermined
    }

    static func set(_ isOn: Bool) { AppGroup.defaults.set(isOn, forKey: key) }
}

// MARK: - The section

/// The very bottom of Profile.
struct TestingSection: View {
    @State private var asks = false
    @State private var isErasing = false
    @State private var pretends = false
    @Environment(AppModel.self) private var app
    @Environment(\.startOver) private var startOver

    private var warning: String {
        let text = "This erases everything you chose and begins the onboarding again."
        return app.reminders.calendar.isEmpty ? text : text + " Races you added to Calendar stay there."
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionHeading(title: "Testing", bottom: 4)
            VStack(alignment: .leading, spacing: 0) {
                Button { asks = true } label: {
                    Text("Start Over")
                        .font(.headline)
                        .foregroundStyle(Color(.brandAccent))
                        .frame(maxWidth: .infinity, minHeight: 49, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.pressable)
                .disabled(isErasing)
                Hairline()
                SwitchRow(
                    title: "Staccata Pro", detail: "Off shows the free version.",
                    isOn: Binding(get: { app.plan.isPro }, set: { app.plan.isPro = $0 })
                )
                Hairline()
                SwitchRow(
                    title: "Show a pretend alerts popup",
                    detail: "To see the real popup again, delete the app from the iPhone and run it from Xcode again.",
                    isOn: Binding(get: { pretends }, set: { pretends = $0; PretendAlerts.set($0) })
                )
                .padding(.vertical, 8)
                Text("Only in test builds. This is not in the final app.")
                    .font(.footnote)
                    .foregroundStyle(Color(.inkSecondary))
                    .padding(.top, 8)
            }
            .padding(.horizontal, Theme.textMargin)
        }
        .task { pretends = await PretendAlerts.isOn() }
        .alert("Start Over?", isPresented: $asks) {
            Button("Start Over", role: .destructive) {
                isErasing = true
                Task { await startOver() }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(warning)
        }
    }
}
#endif
