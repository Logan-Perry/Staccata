//
//  OpeningTests.swift
//  StaccataTests
//

import CoreGraphics
import Foundation
import Testing
@testable import Staccata

@MainActor
struct OpeningTests {
    private let middle = CGPoint(x: 201, y: 437)
    private let card = CGRect(x: 16, y: 118, width: 342, height: 588)
    private var rows: [CGRect] { [553, 597, 641].map { CGRect(x: 36, y: $0, width: 302, height: 44) } }
    private var target: MorphTarget { MorphTarget(card: card, radius: 34, rows: rows) }

    private func frame(_ time: Double, ready: Double = 0.85, target: MorphTarget? = nil) -> OpeningFrame {
        EverydayOpening.frame(at: time, ready: ready, middle: middle, target: target ?? self.target)
    }

    @Test func beginsLikeTheLaunchScreen() {
        let first = frame(0)
        #expect(first.opacity == 0)
        #expect(first.background == 1)
    }

    @Test func endsOnTheCard() {
        let last = frame(0.85 + 1.36)
        #expect(last.pad == card)
        #expect(last.radius == 34)
        #expect(last.degrees == 0)
        #expect(last.fade == 1)
        #expect(last.background == 0)
        #expect(last.bars.allSatisfy { $0.wipe == 1 && $0.rect.width == 0 })
        #expect(!last.isOver)
        #expect(frame(2.22).isOver)
    }

    @Test func waitsForTheData() {
        let waiting = frame(10, ready: .infinity)
        #expect(abs(waiting.pad.width - 47.9) < 0.1)
        #expect(waiting.fade == 0)
        #expect(waiting.background == 1)
        #expect(!waiting.isOver)
        // It does not matter how long it took.
        #expect(abs(frame(6.4, ready: 6).pad.width - frame(1.25).pad.width) < 0.001)
    }

    /// The lowest goes first, so they never cross, and none leaves the pad.
    @Test func barsStayApartAndInside() {
        for step in 0...136 {
            let frame = frame(0.85 + Double(step) / 100), bars = frame.bars.map(\.rect)
            #expect(bars[0].maxY < bars[1].minY && bars[1].maxY < bars[2].minY)
            #expect(bars.allSatisfy { frame.pad.insetBy(dx: -0.5, dy: -0.5).contains($0) })
        }
    }

    @Test func leftoverSlotsShrinkAway() {
        let bars = frame(1.6, target: MorphTarget(card: card, radius: 34, rows: [rows[0]])).bars
        #expect(bars[0].rect.width > 0)
        #expect(bars[1].rect.width == 0 && bars[2].rect.width == 0)
    }

    @Test func fadesInstead() {
        func frame(_ time: Double) -> OpeningFrame { EverydayOpening.fadeFrame(at: time, ready: 0.85, middle: middle, isStill: true) }
        #expect(frame(0.3).pad == frame(1).pad)
        #expect(frame(0.5).opacity == 1)
        #expect(abs(frame(1).background - 0.5) < 0.01)
        #expect(frame(1.16).isOver)
    }
}
