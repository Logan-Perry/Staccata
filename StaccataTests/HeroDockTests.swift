//
//  HeroDockTests.swift
//  StaccataTests
//

import CoreGraphics
import Testing
@testable import Staccata

struct HeroDockTests {
    private let dock = HeroDock(
        safeTop: 62, centerX: 201, trackSize: CGSize(width: 341.1, height: 326.6),
        trackTop: 243, timelineTop: 581, rowsTop: 142, staysOffEdge: true
    )

    /// The table in the design: how far the page has scrolled, and where the track is then.
    @Test(arguments: [
        (0, 201, 406.3, 1),
        (100, 201, 306.3, 1),
        (200, 201, 242, 0.784),
        (235, 196.5, 224.5, 0.677),
        (300, 138.7, 192, 0.478),
        (340, 92.3, 172, 0.355),
        (380, 56.8, 135.2, 0.202),
        (432, 47, 84, 0.107),
        (900, 47, 84, 0.107),
    ] as [(CGFloat, CGFloat, CGFloat, CGFloat)])
    func trackPlacement(scrolled: CGFloat, x: CGFloat, y: CGFloat, scale: CGFloat) {
        let track = dock.track(at: scrolled)
        #expect(abs(track.center.x - x) < 0.06)
        #expect(abs(track.center.y - y) < 0.06)
        #expect(abs(track.scale - scale) < 0.0006)
    }

    /// The same for the helmet on a race page, which parks to the right of the back button.
    @Test(arguments: [
        (0, 201, 312.1, 1),
        (60, 201, 252.1, 1),
        (150, 171.7, 200, 0.819),
        (200, 133.4, 175, 0.581),
        (230, 113.4, 157.1, 0.428),
        (260, 100.9, 113.9, 0.23),
        (298, 99, 84, 0.167),
        (900, 99, 84, 0.167),
    ] as [(CGFloat, CGFloat, CGFloat, CGFloat)])
    func helmetPlacement(scrolled: CGFloat, x: CGFloat, y: CGFloat, scale: CGFloat) {
        let helmet = HeroDock(
            safeTop: 62, centerX: 201, trackSize: CGSize(width: 200.6, height: 209.9),
            trackTop: 207.1, timelineTop: 447, rowsTop: 0, dockX: 99
        ).track(at: scrolled)
        #expect(abs(helmet.center.x - x) < 0.06)
        #expect(abs(helmet.center.y - y) < 0.06)
        #expect(abs(helmet.scale - scale) < 0.0006)
    }

    /// And for the track on the story page.
    @Test(arguments: [
        (0, 201, 355, 1),
        (140, 201, 215, 1),
        (200, 174.6, 202, 0.992),
        (250, 136.4, 177, 0.71),
        (300, 105.5, 135.2, 0.358),
        (352, 99, 84, 0.143),
        (900, 99, 84, 0.143),
    ] as [(CGFloat, CGFloat, CGFloat, CGFloat)])
    func storyPlacement(scrolled: CGFloat, x: CGFloat, y: CGFloat, scale: CGFloat) {
        let track = HeroDock(
            safeTop: 62, centerX: 201, trackSize: CGSize(width: 349.6, height: 177.4),
            trackTop: 266.3, timelineTop: 501, rowsTop: 0, dockX: 99
        ).track(at: scrolled)
        #expect(abs(track.center.x - x) < 0.06)
        #expect(abs(track.center.y - y) < 0.06)
        #expect(abs(track.scale - scale) < 0.0006)
    }

    /// Half a point of scrolling never moves the track by more than a few points.
    @Test func trackNeverJumps() {
        var last = dock.track(at: -100)
        for step in 1...1400 {
            let next = dock.track(at: -100 + CGFloat(step) / 2)
            #expect(abs(next.center.x - last.center.x) < 2)
            #expect(abs(next.center.y - last.center.y) < 2)
            #expect(abs(next.scale - last.scale) < 0.01)
            last = next
        }
    }

    /// The Glen lies on its side on Today, so it is wide and shrinks late.
    @Test func wideTrackStaysOnScreen() {
        let wide = HeroDock(
            safeTop: 62, centerX: 201, trackSize: CGSize(width: 356, height: 126),
            trackTop: 263, timelineTop: 420, rowsTop: 142, staysOffEdge: true
        )
        var last = wide.track(at: 0)
        for y in stride(from: 0, through: 600, by: 0.5) {
            let track = wide.track(at: y)
            #expect(track.center.x - wide.trackSize.width * track.scale / 2 >= 5)
            #expect(abs(track.center.x - last.center.x) < 2)
            #expect(abs(track.center.y - last.center.y) < 2)
            last = track
        }
        #expect(last.center == wide.dockCenter)
    }

    /// The last big row is gone from the bar's place before the bar can be seen there.
    @Test func rowsAndBarNeverOverlap() {
        for y in stride(from: 0, through: 500, by: 0.5) {
            for index in 0..<3 where dock.rowOpacity(index, at: y) > 0 && dock.bar(at: y).opacity > 0.02 {
                let rowTop = dock.rowsTop + CGFloat(index) * dock.rowHeight - y
                #expect(rowTop >= dock.safeTop + 22)
            }
        }
    }
}
