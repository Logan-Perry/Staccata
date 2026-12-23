//
//  SettingsView.swift
//  Staccata
//

import SwiftUI

/// The sheet behind the round "L" button.
struct SettingsView: View {
    @State private var showsPro = false
    @State private var showsPurchaseNote = false
    @State private var isRefused = false
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ProfileCard()
                    Button { showsPro = true } label: { ProCard(isPro: app.plan.isPro) }
                        .buttonStyle(.pressable)
                        .padding(.top, 12)
                    seriesGroup
                    raceDayGroup
                    purchasesGroup
                    aboutGroup
                    version
                }
                .padding(.horizontal, Theme.margin)
                .padding(.top, 12)
                .padding(.bottom, 32)
                .frame(maxWidth: 500)
                .frame(maxWidth: .infinity)
            }
            .background(Color(.sheetBackground))
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .fontWeight(.semibold)
                            .foregroundStyle(Color(.ink))
                    }
                    .accessibilityLabel("Close")
                }
            }
            .navigationDestination(for: InfoPage.self) { InfoPageView(page: $0) }
        }
        .tint(Color(.brandAccent))
        .presentationDetents([.large])
        .presentationDragIndicator(.hidden)
        .fullScreenCover(isPresented: $showsPro) { ProView() }
        .purchaseNote(isPresented: $showsPurchaseNote)
        .alert("Notifications Are Off", isPresented: $isRefused) {
            Button("Settings") {
                if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Turn them on in Settings to hear about race starts.")
        }
    }

    // MARK: Groups

    private var seriesGroup: some View {
        SettingsGroup(title: "My series", footer: "Only these appear in Today, Schedule, Results and News.") {
            ForEach(Series.allCases) { series in
                if series != Series.allCases.first { Hairline().padding(.leading, 42) }
                Toggle(isOn: Binding(
                    get: { app.settings.follows(series) },
                    set: { isOn in
                        app.settings.setFollowing(series, isOn)
                        Task { await app.syncRaceStarts() }
                    }
                )) {
                    HStack(spacing: 13) {
                        SeriesMark(series: series, size: 14, color: series.onColor)
                            .frame(width: 30, height: 30)
                            .background(series.color, in: RoundedRectangle.card(9))
                        Text(series.label).font(.body.weight(.medium))
                    }
                }
                .frame(minHeight: 53.5)
                .disabled(app.settings.follows(series) && !app.settings.canTurnOff(series))
            }
        }
    }

    private var raceDayGroup: some View {
        @Bindable var settings = app.settings
        return SettingsGroup(title: "Race day") {
            Toggle(isOn: Binding(get: { settings.raceStartAlerts }, set: setRaceStarts)) {
                SettingLabel(symbol: "bell", title: "Race Starts", detail: "15 minutes before")
            }
            .frame(minHeight: 59.5)
            Hairline().padding(.leading, 42)
            Toggle(isOn: $settings.liveActivities) {
                SettingLabel(symbol: "stopwatch", title: "Live Activities", detail: "Lock Screen and Dynamic Island")
            }
            .frame(minHeight: 59.5)
            Hairline().padding(.leading, 42)
            Toggle(isOn: $settings.addToCalendar) {
                SettingLabel(symbol: "calendar", title: "Add Races to Calendar")
            }
            .frame(minHeight: 59.5)
        }
    }

    private var purchasesGroup: some View {
        SettingsGroup(title: "Purchases") {
            row("Manage Subscription") { showsPurchaseNote = true }
            Hairline()
            row("Restore Purchases") { showsPurchaseNote = true }
        }
    }

    private var aboutGroup: some View {
        SettingsGroup(title: "About") {
            row("Send Feedback") {
                if let url = URL(string: "mailto:?subject=Staccata%20feedback") { openURL(url) }
            }
            ForEach(InfoPage.allCases) { page in
                Hairline()
                NavigationLink(value: page) { SettingRow(title: page.title) }
                    .buttonStyle(.pressable)
            }
        }
    }

    private func row(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { SettingRow(title: title) }
            .buttonStyle(.pressable)
    }

    private var version: some View {
        let number = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        return Text("Staccata \(number)")
            .font(.footnote)
            .foregroundStyle(Color(.inkSecondary))
            .padding(.leading, 4)
            .padding(.top, 9)
            #if DEBUG
            // Switches between Pro and the free plan while testing.
            .onLongPressGesture { app.plan.isPro.toggle() }
            #endif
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

private struct ProfileCard: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        let count = app.settings.followed.count
        HStack(spacing: 14) {
            Text(app.settings.initial)
                .font(.title2.weight(.semibold))
                .foregroundStyle(.white)
                .dynamicTypeSize(...DynamicTypeSize.large)
                .frame(width: 56, height: 56)
                .background(Color(.brandRed), in: .circle)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text(app.settings.name)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Color(.ink))
                Text(count == 1 ? "Following 1 series" : "Following \(count) series")
                    .font(.subheadline)
                    .foregroundStyle(Color(.inkSecondary))
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(Color(.sheetGroup), in: RoundedRectangle.card(28))
        .accessibilityElement(children: .combine)
    }
}

private struct ProCard: View {
    let isPro: Bool
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Staccata Pro").font(.title3.bold())
            Text("Live timing in every series")
                .font(.subheadline)
                .opacity(0.85)
            Text(isPro ? "You have Pro" : "Try it free for 7 days")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color(red: 1, green: 138 / 255, blue: 92 / 255))
        }
        .multilineTextAlignment(.leading)
        .foregroundStyle(.white)
        .padding(.leading, 18)
        .padding(.trailing, typeSize.isAccessibilitySize ? 18 : 150)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, minHeight: 104, alignment: .leading)
        .background(alignment: .topTrailing) {
            if !typeSize.isAccessibilitySize {
                Image("brake")
                    .resizable()
                    .frame(width: 236, height: 236)
                    .offset(x: 44, y: -96)
                    .accessibilityHidden(true)
            }
        }
        .background(.black)
        .clipShape(RoundedRectangle.card(28))
        .lightRim(in: RoundedRectangle.card(28))
        .accessibilityElement(children: .combine)
    }
}

private struct SettingsGroup<Content: View>: View {
    let title: String
    var footer: String?
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .font(.headline)
                .foregroundStyle(Color(.ink))
                .accessibilityAddTraits(.isHeader)
                .padding(.leading, 4)
                .padding(.top, 26)
                .padding(.bottom, 9)
            VStack(spacing: 0) { content }
                .foregroundStyle(Color(.ink))
                .tint(Color(.brandRed))
                .padding(.horizontal, 16)
                .background(Color(.sheetGroup), in: RoundedRectangle.card(28))
            if let footer {
                Text(footer)
                    .font(.footnote)
                    .foregroundStyle(Color(.inkSecondary))
                    .padding(.horizontal, 4)
                    .padding(.top, 8)
            }
        }
    }
}

private struct SettingLabel: View {
    let symbol: String
    let title: String
    var detail: String?

    var body: some View {
        HStack(spacing: 13) {
            Image(systemName: symbol)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .dynamicTypeSize(...DynamicTypeSize.large)
                .frame(width: 30, height: 30)
                .background(Color(red: 74 / 255, green: 68 / 255, blue: 62 / 255), in: RoundedRectangle.card(9))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.body.weight(.medium))
                if let detail {
                    Text(detail)
                        .font(.footnote)
                        .foregroundStyle(Color(.inkSecondary))
                }
            }
        }
    }
}

private struct SettingRow: View {
    let title: String

    var body: some View {
        HStack {
            Text(title)
                .font(.body.weight(.medium))
                .foregroundStyle(Color(.ink))
            Spacer(minLength: 8)
            Chevron()
        }
        .frame(minHeight: 51.5)
        .contentShape(Rectangle())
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

enum InfoPage: String, CaseIterable, Identifiable, Hashable {
    case dataSources, terms, privacy

    var id: Self { self }

    var title: String {
        switch self {
        case .dataSources: "Data Sources"
        case .terms: "Terms of Use"
        case .privacy: "Privacy Policy"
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
#Preview("Settings, light") { SettingsView().loadedPreview() }
#Preview("Settings, dark") { SettingsView().loadedPreview().preferredColorScheme(.dark) }
#Preview("Free plan") { SettingsView().loadedPreview { $0.plan.isPro = false } }
#Preview("Largest text") { SettingsView().loadedPreview().dynamicTypeSize(.accessibility5) }
#endif
