//
//  SettingsView.swift
//  Staccata
//

import SwiftUI

/// Your profile: the helmet you painted, what you follow, and the settings.
struct SettingsView: View {
    @State private var showsPurchaseNote = false
    @State private var isRefused = false
    @State private var isReordering = false
    @Environment(AppModel.self) private var app
    @Environment(\.openURL) private var openURL
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var remindedRaces: [RaceWeekend] {
        app.library.weekends.filter { app.reminders.weekends.contains($0.id) && $0.raceEnd > app.now }
    }

    private var savedStory: Article? {
        app.library.news.map(\.lead).flatMap { app.reminders.savedStories.contains($0.id) ? $0 : nil }
    }

    var body: some View {
        let count = app.settings.followed.count
        @Bindable var activities = app.activities
        PanelPage(
            title: PanelTitle(title: app.settings.name, subtitle: count == 1 ? "Following 1 series" : "Following \(count) series"),
            half: 500
        ) {
            YourHelmet()
        } buttons: {
            EmptyView()
        } content: {
            VStack(alignment: .leading, spacing: 0) {
                HelmetPicker().padding(.top, 16)
                if app.icon.isSupported {
                    section("App icon") { AppIconPicker() }
                }
                SectionHeading(title: "My series", actionTitle: isReordering ? "Done" : "Reorder", actionWeight: .regular, bottom: 4) {
                    withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : Theme.spring) { isReordering.toggle() }
                }
                SeriesList(isReordering: isReordering).padding(.horizontal, Theme.textMargin)
                section("Race day") { raceDay }
                if !remindedRaces.isEmpty {
                    section("Reminders") {
                        ForEach(remindedRaces) { weekend in
                            if weekend != remindedRaces.first { Hairline().padding(.leading, 80) }
                            reminder(weekend)
                        }
                    }
                }
                if let savedStory {
                    section("Saved stories") {
                        Button { app.shell.push(.article(id: savedStory.id)) } label: {
                            ListRow(name: savedStory.title, detail: savedStory.byline, showsLine: false).contentShape(Rectangle())
                        }
                        .buttonStyle(.pressable)
                    }
                }
                Button { app.shell.push(.pro) } label: { ProCard(isPro: app.plan.isPro) }
                    .buttonStyle(.pressable)
                    .padding(.horizontal, Theme.margin)
                    .padding(.top, 34)
                section("About") { about }
                version
                #if DEBUG
                TestingSection()
                #endif
            }
            .foregroundStyle(Color(.ink))
        }
        .onAppear { app.icon.refresh() }
        .onDisappear { app.icon.finishPainting(app.settings.helmet) }
        .purchaseNote(isPresented: $showsPurchaseNote)
        .alert("Notifications Are Off", isPresented: $isRefused) {
            Button("Settings") {
                if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Turn them on in Settings to hear about race starts.")
        }
        .alert("Live Activities Are Off", isPresented: $activities.isRefused) {
            Button("Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Turn them on in Settings to follow a race on your Lock Screen.")
        }
    }

    // MARK: Sections

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionHeading(title: title, bottom: 4)
            VStack(alignment: .leading, spacing: 0, content: content).padding(.horizontal, Theme.textMargin)
        }
    }

    @ViewBuilder
    private var raceDay: some View {
        @Bindable var settings = app.settings
        @Bindable var privacy = app.privacy
        SwitchRow(
            title: "Race starts", detail: "15 minutes before",
            isOn: Binding(get: { settings.raceStartAlerts }, set: setRaceStarts)
        )
        Hairline()
        SwitchRow(title: "Live Activities", detail: "Lock Screen and Dynamic Island", isOn: Binding(get: { app.activities.isOn }, set: setLiveActivities))
        Hairline()
        SwitchRow(title: "Add races to Calendar", isOn: $settings.addToCalendar)
        Hairline()
        SwitchRow(title: "Hide results", detail: "Until you choose to see them", isOn: $privacy.isHiding)
    }

    private func reminder(_ weekend: RaceWeekend) -> some View {
        Button { app.open(weekend) } label: {
            HStack(spacing: 8) {
                CircuitPicture(name: weekend.circuitImage, series: weekend.series, width: 72)
                ListRow(
                    name: weekend.title, detail: "\(RaceTime.fullDay(weekend.raceStart)), \(RaceTime.shortTime(weekend.raceStart))",
                    showsLine: false
                )
            }
            .padding(.vertical, 5)
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
        .accessibilityHint("Opens the race")
    }

    @ViewBuilder
    private var about: some View {
        aboutRow("Manage subscription") { showsPurchaseNote = true }
        Hairline()
        aboutRow("Restore purchases") { showsPurchaseNote = true }
        Hairline()
        aboutRow("Send feedback") {
            if let url = URL(string: "mailto:?subject=Staccata%20feedback") { openURL(url) }
        }
        ForEach(InfoPage.allCases) { page in
            Hairline()
            aboutRow(page.title) { app.shell.push(.info(page)) }
        }
    }

    private func aboutRow(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(title).font(.headline)
                Spacer(minLength: 8)
                Chevron()
            }
            .frame(minHeight: 49)
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
    }

    private var version: some View {
        let number = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        return Text("Staccata \(number)")
            .font(.footnote)
            .foregroundStyle(Color(.inkSecondary))
            .padding(.horizontal, Theme.textMargin)
            .padding(.top, 12)
            #if DEBUG
            // Switches between Pro and the free plan while testing.
            .onLongPressGesture { app.plan.isPro.toggle() }
            #endif
    }

    /// Live timing is part of Pro.
    private func setLiveActivities(_ isOn: Bool) {
        if !isOn {
            app.activities.turnOff()
        } else if app.plan.isPro {
            app.activities.turnOn()
        } else {
            app.shell.push(.pro)
        }
    }

    /// Turning alerts on needs permission. Without it the switch goes back off.
    private func setRaceStarts(_ isOn: Bool) {
        app.settings.raceStartAlerts = isOn
        Task {
            if isOn, await !app.reminders.requestPermission() {
                app.settings.raceStartAlerts = false
                isRefused = true
            }
            await app.syncRaceStarts()
        }
    }
}

// MARK: - Pieces

struct SwitchRow: View {
    let title: String
    var detail: String?
    @Binding var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn) {
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.headline)
                if let detail { Text(detail).font(.subheadline).foregroundStyle(Color(.inkSecondary)) }
            }
        }
        .tint(Color(.brandRed))
        .frame(minHeight: 60)
    }
}

private struct ProCard: View {
    let isPro: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("Staccata Pro").font(.title2.bold()).foregroundStyle(Color(.ink))
            Text("Live timing in every series. \(isPro ? "You have Pro." : "Try it free for 7 days.")")
                .font(.body)
                .foregroundStyle(Color(.inkSecondary))
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 20)
        .padding(.vertical, 18)
        .panelCard()
        .accessibilityElement(children: .combine)
    }
}

extension View {
    /// Purchases need StoreKit and products in App Store Connect. Until then this says so.
    func purchaseNote(isPresented: Binding<Bool>) -> some View {
        alert("Purchases Are Not Available Yet", isPresented: isPresented) {
            Button("OK", role: .cancel) {}
        }
    }
}

// MARK: - Info pages

nonisolated enum InfoPage: String, Sendable, CaseIterable, Identifiable, Hashable {
    case dataSources, terms, privacy

    var id: Self { self }

    var title: String {
        switch self {
        case .dataSources: "Data sources"
        case .terms: "Terms of use"
        case .privacy: "Privacy policy"
        }
    }
}

struct InfoPageView: View {
    let page: InfoPage
    @Environment(AppModel.self) private var app

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 16) {
                switch page {
                case .dataSources:
                    heading("About this app")
                    ForEach(app.library.credits.about, id: \.self) { Text($0).font(.body) }
                    heading("Circuit outlines").padding(.top, 8)
                    ForEach(Array(app.library.credits.sources.enumerated()), id: \.offset) { _, paragraph in
                        Text(paragraph)
                            .font(.footnote)
                            .foregroundStyle(Color(.inkSecondary))
                    }
                case .terms, .privacy:
                    // Stand-ins until the real pages exist.
                    Text("This page is not ready yet.")
                        .foregroundStyle(Color(.inkSecondary))
                }
            }
            .foregroundStyle(Color(.ink))
            .frame(maxWidth: 500, alignment: .leading)
            .frame(maxWidth: .infinity)
            .padding(Theme.textMargin)
        }
        .background(Color(.sheetBackground))
        .navigationTitle(page.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func heading(_ text: String) -> some View {
        Text(text)
            .font(.title3.bold())
            .accessibilityAddTraits(.isHeader)
    }
}

#if DEBUG
#Preview("Profile, light") { PreviewApp(route: .profile) }
#Preview("Profile, dark") { PreviewApp(route: .profile).preferredColorScheme(.dark) }
#Preview("Free plan") { PreviewApp(route: .profile) { $0.plan.isPro = false } }
#Preview("Largest text") { PreviewApp(route: .profile).dynamicTypeSize(.accessibility5) }
#endif
