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

@MainActor
struct FirstOpeningTests {
    private let middle = CGPoint(x: 201, y: 437)
    private var target: MorphTarget {
        MorphTarget(
            panel: CGRect(x: 0, y: 590, width: 402, height: 284), radius: 38, title: CGRect(x: 20, y: 616, width: 319, height: 41),
            line: CGRect(x: 20, y: 663, width: 335, height: 22), button: CGRect(x: 16, y: 736, width: 370, height: 56)
        )
    }

    private func frame(_ time: Double, ready: Double = 2.1) -> OpeningFrame {
        FirstOpening.frame(at: time, ready: ready, middle: middle, target: target)
    }

    @Test func beginsLikeTheLaunchScreen() {
        #expect(frame(0).opacity == 0 && frame(0).background == 1 && frame(0).nameEdge == nil)
    }

    /// The pad at the right of the whole name, at the size of the everyday one.
    @Test func standsAsTheLogo() {
        let logo = frame(1.8), name = FirstOpening.name.offsetBy(dx: middle.x, dy: middle.y)
        #expect(abs(logo.pad.midX - 303.5) < 0.01 && abs(logo.pad.width - 47.9) < 0.1 && abs(logo.degrees - Pad.lean) < 1e-9)
        #expect(logo.nameShift == 0 && (logo.nameEdge ?? 0) > name.maxX)
        #expect(logo.fade == 0 && logo.background == 1)
        // As long as the data takes.
        let waiting = frame(30, ready: .infinity)
        #expect(waiting.pad == logo.pad && waiting.background == 1 && !waiting.isOver)
    }

    @Test func endsOnThePanel() {
        let last = frame(2.1 + FirstOpening.morph)
        #expect(last.pad == target.pad && last.radius == 38 && last.degrees == 0 && last.fade == 1 && last.background == 0)
        #expect(last.bars[0].wipe == 1 && last.bars[1].wipe == 1)
        // The button stays, exactly where the real one is.
        #expect(last.bars[2].rect == target.bars[2] && last.bars[2].wipe == 0)
        #expect(last.nameEdge == nil && !last.isOver && frame(3.73).isOver)
        #expect(FirstOpening.buttonText(at: 3.72, ready: 2.1) == 1 && FirstOpening.note(at: 3.72, ready: 2.1) == 1)
    }

    @Test func realPanelComesWhenThePadIsThere() {
        #expect(!FirstOpening.showsPanel(at: 3.1, ready: 2.1))
        let frame = frame(2.1 + 1.04)
        #expect(FirstOpening.showsPanel(at: 3.15, ready: 2.1))
        #expect(abs(frame.pad.minY - 590) < 0.5 && abs(frame.pad.width - 402) < 0.5)
    }

    /// The pad is always one shape with its slots inside.
    @Test func slotsNeverLeaveThePad() {
        for step in 0...372 {
            let frame = frame(Double(step) / 100), bars = frame.bars.map(\.rect).filter { $0.width > 0 }
            #expect(bars.allSatisfy { frame.pad.insetBy(dx: -0.5, dy: -0.5).contains($0) })
            #expect(zip(bars, bars.dropFirst()).allSatisfy { $0.maxY < $1.minY })
        }
    }

    @Test func fadesInstead() {
        let still = FirstOpening.fadeFrame(at: 1, ready: 1.3, middle: middle)
        #expect(still.pad == frame(1.8).pad && still.opacity == 1 && still.nameEdge != nil)
        #expect(FirstOpening.fadeFrame(at: 1.61, ready: 1.3, middle: middle).isOver)
    }
}
