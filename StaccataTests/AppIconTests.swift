//
//  AppIconTests.swift
//  StaccataTests
//

import Foundation
import Testing
@testable import Staccata

/// Counts the messages iOS would show.
private final class TestChanger: IconChanger {
    let isSupported = true
    var name: String?
    var changes: [String?] = []
    var fails = false

    func change(to name: String?) async throws {
        try await Task.sleep(for: .milliseconds(5))
        if fails { throw CancellationError() }
        self.name = name
        changes.append(name)
    }
}

@MainActor
struct AppIconTests {
    private let changer = TestChanger()
    private let icon: AppIcon

    init() { icon = AppIcon(changer: changer) }

    @Test func startsFromTheRealIcon() {
        icon.refresh()
        #expect(icon.choice == .brakePad)
        changer.name = "helmet-blue-white"
        icon.refresh()
        #expect(icon.choice == .helmet)
    }

    @Test func choosingChangesAtOnce() async {
        icon.choose(.helmet, helmet: HelmetPaint(body: .blue, stripe: .white))
        #expect(icon.choice == .helmet)
        await icon.settle()
        #expect(changer.name == "helmet-blue-white")
        icon.choose(.brakePad, helmet: HelmetPaint())
        await icon.settle()
        #expect(changer.name == nil)
        #expect(changer.changes.count == 2)
    }

    @Test func paintingChangesItOnce() async {
        icon.choose(.helmet, helmet: HelmetPaint())
        await icon.settle()
        // Nothing asks for a change while the person paints. Leaving does, once.
        let painted = HelmetPaint(body: .gold, stripe: .purple)
        icon.finishPainting(painted)
        await icon.settle()
        icon.finishPainting(painted)
        await icon.settle()
        #expect(changer.changes == ["helmet-black-red", "helmet-gold-purple"])
    }

    @Test func brakePadStaysWhilePainting() async {
        icon.refresh()
        icon.finishPainting(HelmetPaint(body: .green, stripe: .green))
        await icon.settle()
        #expect(changer.changes.isEmpty)
    }

    @Test func quickTapsEndAtTheLastOne() async {
        for _ in 0..<5 {
            icon.choose(.helmet, helmet: HelmetPaint())
            icon.choose(.brakePad, helmet: HelmetPaint())
        }
        icon.choose(.helmet, helmet: HelmetPaint(body: .red, stripe: .white))
        await icon.settle()
        #expect(changer.name == "helmet-red-white")
        #expect(icon.choice == .helmet)
        #expect(changer.changes.count <= 2)
    }

    @Test func failingPutsTheChoiceBack() async {
        changer.fails = true
        icon.choose(.helmet, helmet: HelmetPaint())
        await icon.settle()
        #expect(icon.hasFailed)
        #expect(icon.choice == .brakePad)
    }

    /// Every helmet that can be painted has an icon in the app.
    @Test func everyHelmetHasAnIcon() throws {
        let icons = try #require(Bundle.main.object(forInfoDictionaryKey: "CFBundleIcons") as? [String: Any])
        let names = try #require(icons["CFBundleAlternateIcons"] as? [String: Any]).keys
        for body in HelmetColor.allCases {
            for stripe in HelmetColor.allCases { #expect(names.contains(HelmetPaint(body: body, stripe: stripe).iconName)) }
        }
        #expect(names.count == 49)
    }
}
