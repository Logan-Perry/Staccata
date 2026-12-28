//
//  ShowOrderIntent.swift
//  Staccata
//

import AppIntents

/// "Show" in the Live Activity. It runs in the app, without opening it.
struct ShowOrderIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Show the Order"
    static let isDiscoverable = false

    @Parameter(title: "Race") var weekendID: String

    init() {}

    init(weekendID: String) { self.weekendID = weekendID }

    func perform() async throws -> some IntentResult {
        // The button is drawn by the extension, but only the app does the work.
        #if !WIDGETS
        await AppModel.shared.showLiveOrder(of: weekendID)
        #endif
        return .result()
    }
}
