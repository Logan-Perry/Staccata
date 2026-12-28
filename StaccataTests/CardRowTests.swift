//
//  CardRowTests.swift
//  StaccataTests
//

import CoreGraphics
import Testing
@testable import Staccata

@MainActor
struct CardRowTests {
    private let row = CardRowLayout(count: 3, width: 402)

    @Test func middleCardIsCentered() {
        let left = Theme.margin + row.cardWidth + CardRowLayout.spacing - row.offset(of: 1)
        #expect(left == (402 - row.cardWidth) / 2)
    }

    @Test func endsLineUpWithThePage() {
        #expect(row.offset(of: 0) == 0)
        let right = Theme.margin + 3 * row.cardWidth + 2 * CardRowLayout.spacing - row.offset(of: 2)
        #expect(right == 402 - Theme.margin)
    }

    @Test func oneCardDoesNotMove() {
        #expect(CardRowLayout(count: 1, width: 402).offset(of: 0) == 0)
    }

    @Test func swipesNeedAThirdOfTheWay() {
        #expect(row.step(distance: -100, speed: 0) == 0)
        #expect(row.step(distance: -130, speed: 0) == 1)
        #expect(row.step(distance: 130, speed: 0) == -1)
        // A short flick is enough, and turning back at the end is not a swipe.
        #expect(row.step(distance: -40, speed: -600) == 1)
        #expect(row.step(distance: -130, speed: 400) == 0)
    }

    @Test func neverPastTheNextCard() {
        #expect(row.drag(-900, at: 0) == -(row.cardWidth + CardRowLayout.spacing))
        #expect(row.drag(100, at: 0) == 30)
    }
}
