//
//  TrackHaptics.swift
//  Staccata
//

import UIKit

/// The taps that go with a track moving between its card and its page. Meant to be barely there.
enum TrackTap {
    case lift, settle, drop

    func play() {
        switch self {
        case .lift: UIImpactFeedbackGenerator(style: .light).impactOccurred(intensity: 0.35)
        case .settle: UIImpactFeedbackGenerator(style: .soft).impactOccurred(intensity: 0.35)
        case .drop: UIImpactFeedbackGenerator(style: .light).impactOccurred(intensity: 0.5)
        }
    }
}
