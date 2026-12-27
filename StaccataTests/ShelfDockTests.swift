//
//  ShelfDockTests.swift
//  StaccataTests
//

import CoreGraphics
import Testing
@testable import Staccata

struct ShelfDockTests {
    private let dock = ShelfDock(safeTop: 62, width: 402, restTop: 126, count: 5)

    private struct Row {
        let y, first, fifth, top, width, helmet, bar: CGFloat
    }

    /// The table in the design.
    @Test func placement() {
        let rows = [
            Row(y: 0, first: 20, fifth: 309.6, top: 126, width: 72.4, helmet: 63, bar: 0),
            Row(y: 20, first: 20.5, fifth: 280.7, top: 103.6, width: 65, helmet: 55.2, bar: 0),
            Row(y: 30, first: 21, fifth: 253.8, top: 90.2, width: 58.2, helmet: 48, bar: 0),
            Row(y: 40, first: 21.5, fifth: 226.9, top: 78.2, width: 51.4, helmet: 40.8, bar: 0),
            Row(y: 60, first: 22, fifth: 198, top: 63.3, width: 44, helmet: 33, bar: 0.5),
            Row(y: 80, first: 22, fifth: 198, top: 62, width: 44, helmet: 33, bar: 1),
            Row(y: 92, first: 22, fifth: 198, top: 62, width: 44, helmet: 33, bar: 1),
            Row(y: 900, first: 22, fifth: 198, top: 62, width: 44, helmet: 33, bar: 1),
        ]
        for row in rows {
            let first = dock.cell(0, at: row.y), fifth = dock.cell(4, at: row.y)
            #expect(abs(first.frame.minX - row.first) < 0.06, "\(row.y)")
            #expect(abs(fifth.frame.minX - row.fifth) < 0.06, "\(row.y)")
            #expect(abs(first.frame.minY - row.top) < 0.06, "\(row.y)")
            #expect(abs(first.frame.width - row.width) < 0.06, "\(row.y)")
            #expect(abs(first.picture.width - row.helmet) < 0.06, "\(row.y)")
            #expect(abs(dock.barOpacity(at: row.y) - row.bar) < 0.006, "\(row.y)")
        }
    }

    /// Half a point of scrolling never moves a helmet by more than a point or two, and it can always be tapped.
    @Test func helmetsNeverJump() {
        for index in 0..<5 {
            var last = dock.cell(index, at: -100)
            for y in stride(from: -100, through: 200, by: 0.5) {
                let cell = dock.cell(index, at: y)
                #expect(abs(cell.frame.minX - last.frame.minX) < 2)
                #expect(abs(cell.frame.minY - last.frame.minY) < 2)
                #expect(cell.frame.width >= 44 && cell.frame.height >= 44)
                last = cell
            }
        }
    }
}
