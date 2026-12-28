//
//  AppIcon.swift
//  Staccata
//

import Observation
import UIKit

/// The icon on the Home Screen, as iOS knows it.
protocol IconChanger {
    var isSupported: Bool { get }
    /// `nil` for the icon the app comes with.
    var name: String? { get }
    func change(to name: String?) async throws
}

struct SystemIconChanger: IconChanger {
    var isSupported: Bool { UIApplication.shared.supportsAlternateIcons }
    var name: String? { UIApplication.shared.alternateIconName }
    func change(to name: String?) async throws { try await UIApplication.shared.setAlternateIconName(name) }
}

/// For previews, which must not touch the real icon.
struct QuietIconChanger: IconChanger {
    let isSupported = true
    let name: String? = nil
    func change(to name: String?) async throws {}
}

/// The brake pad, or the helmet the person painted.
///
/// iOS shows a message every time the icon changes. So painting only counts once the person leaves their profile.
@Observable
final class AppIcon {
    enum Choice: CaseIterable { case brakePad, helmet }

    private(set) var choice = Choice.brakePad
    /// Set when iOS did not change the icon.
    var hasFailed = false
    private let changer: any IconChanger
    /// What the icon has to become. Different from what it is only while it changes.
    @ObservationIgnored private var target: String?
    @ObservationIgnored private var changing: Task<Void, Never>?

    init(changer: any IconChanger) { self.changer = changer }

    var isSupported: Bool { changer.isSupported }

    /// Starts from the icon there really is, and not from something saved.
    func refresh() {
        guard changing == nil else { return }
        choice = changer.name == nil ? .brakePad : .helmet
    }

    func choose(_ choice: Choice, helmet: HelmetPaint) {
        self.choice = choice
        change(to: choice == .helmet ? helmet.iconName : nil)
    }

    /// When the person leaves their profile. Does nothing for the brake pad, or when the helmet is still the same.
    func finishPainting(_ helmet: HelmetPaint) {
        if choice == .helmet { change(to: helmet.iconName) }
    }

    /// Waits until the icon has changed.
    func settle() async { await changing?.value }

    /// One change at a time. After many quick taps only the last one is left to do.
    private func change(to name: String?) {
        target = name
        guard changing == nil, changer.name != name else { return }
        changing = Task {
            while changer.name != target {
                let next = target
                do {
                    try await changer.change(to: next)
                    // Without an error, but also without a change, it would try forever.
                    if changer.name != next { throw CancellationError() }
                } catch {
                    hasFailed = true
                    break
                }
            }
            changing = nil
            refresh()
        }
    }
}

extension HelmetPaint {
    /// "helmet-black-red", the name of its icon.
    var iconName: String { "helmet-\(body.rawValue)-\(stripe.rawValue)" }
}
