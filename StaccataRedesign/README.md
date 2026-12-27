# Staccata: the redesign

This folder replaces `StaccataHomeCards`, which was never built, and the look of `StaccataHome`, `StaccataNews` and `StaccataResults`. Where an older folder disagrees with this one, this one wins. The data files stay as they are.

| Folder | What it is |
|---|---|
| `Steps/` | What to build, in order. One file per step |
| `Screens/` | The finished design, light and dark. The number in front is the step |
| `Measurements/` | Every text, card and button of a screen in points, on a 402 x 874 screen, measured at rest from the top left of the screen. Below 874 means further down the page |
| `Assets/` | New pictures. Copy the folders into `Staccata/StaccataDesign.xcassets/Images` |

Where the text and a picture disagree, the text wins. The pictures use the font Inter. The app keeps using the system font, so text can be a point or two wider or narrower.

## The idea

- **Tabs you browse are solid cards** on a plain background.
- **Anything you open is a scene with a panel:** little gray mountains with the track or a helmet in front, and a panel you can pull up over it.
- **Everything is neutral.** Color only comes from tracks, helmets, the LIVE chip and switches. Red text only means "you can tap this".

## Colors

Change these in place in `Colors/`, so every screen follows. Keep the high contrast versions, but make them neutral too.

| Name | Light | Dark |
|---|---|---|
| `AppBackground` | #F3F3F4 | #0B0B0C |
| `Card` | #FFFFFF | #1C1C1E |
| `Ink` | #0D0D0F | #FFFFFF |
| `InkSecondary` | #65656C | #A1A1A8 |
| `InkTertiary` | #A0A0A7 | #6C6C73 |
| `Hairline` | #14141E, 13% | white, 12% |
| `SurfaceFill`, `SegmentTrack` | #6E6E7D, 14% | white, 13% |
| `SegmentSelected` | #FFFFFF | white, 22% |
| `SheetBackground`, `SheetGroup` | same as `AppBackground`, `Card` | same |
| `Panel` (new) | #FFFFFF | #121213 |
| `PanelCard` (new), cards on a panel | #F3F3F4 | #212124 |
| `SceneFloor` (new), under the mountains | #E8E8E9 | #24262C |
| `MainButton` (new) | #0D0D0F | #FFFFFF |
| `OnMainButton` (new) | #FFFFFF | #0D0D0F |

`BrandAccent`, `BrandRed` and the series colors stay as they are.

**Dark cards are one flat color.** No gradient, no lighter top edge, no border, no glow behind the track. Remove the white stroke that `CardBackground` draws in dark mode. In light mode the shadow is #14141E at 5%, radius 9, y 6, and nothing else.

## Text

Only Apple text styles. The names are what they mean on this design, so never pick by eye.

| Use | Style |
|---|---|
| Page title of a tab | `.largeTitle.bold()` |
| Section title: "June", "Coming up", "Weather" | `.title2.bold()` |
| Card title: "Road America", "Next Sunday", a headline | `.title3.weight(.semibold)` |
| Name in a row, buttons | `.headline` |
| Value in a row, running text, the line under a panel title | `.body`, `InkSecondary` for values |
| Details, small second lines, segments (semibold) | `.subheadline`, `InkSecondary` |
| Chips and small print | `.footnote`, bold in a chip |
| Title on a race card | 40 bold, scales with `.largeTitle` |
| Title on a panel | 44 bold, scales with `.largeTitle` |
| Number at the right of those titles, and in small cards | `.title2.bold()` on a race card, `.title.bold()` on a panel and in small cards |

One title per level. Never put two bold titles right under each other.

## Shapes and space

- Cards: corner radius 34, continuous. 16 from the screen edge, 10 between cards, 20 of padding at the sides and 18 at the top.
- Small cards in a grid of two: radius 26, height 140, 10 between them.
- Text without a card starts 20 from the edge.
- Panel: radius 38 at the top corners.
- Heights are for the default text size. Do not hard-code them where text can grow.

## Shared parts

Build each of these once, in step 1.

**`ListRow`.** At least 44 high. A column 40 wide with something 28 in size at its left (a number, an SF Symbol or a small helmet), then the name in `.headline`, and the value at the right in `.body`, `InkSecondary`, `.monospacedDigit()`. The hairline between rows starts at the name, never at the number, and there is none above the first or below the last row. Every row is identical. The first place is not bigger. With a second line it is 62 high, the column is 42 wide, the value becomes `.headline`, and both second lines are `.subheadline`, `InkSecondary`.

**`PositionBall`** gets a size of 28 with `.subheadline.weight(.semibold)`. White with a dark number in light and dark.

**Segments.** Keep `SegmentBar`. It is 40 high now, in the new colors. Selected and not selected are both semibold.

**Main button.** 54 high, a capsule in `MainButton` with `OnMainButton` text, `.headline`, no light edge and no red. At most one filled button on screen at a time. `MainButtonLabel` changes, so every screen follows.

**Chip.** 26 high, radius 8, `.footnote.bold()`, 9 of padding. "LIVE" is white on #DD1F08. Every other chip is `Ink` on `SurfaceFill`. Remove `LiveDot` everywhere and use the LIVE chip instead. Nothing in the app pulses.

**Round glass buttons.** 44, `.glassEffect(.regular.interactive())`. Two next to each other share one capsule.

## The live bar

`LiveBar` shows **every** live race, not only the first one.

- One capsule in `tabViewBottomAccessory`: the LIVE chip (22 high), then one part per race with an equal width and a hairline between them. Each part has the small track, the name in `.subheadline.weight(.semibold)`, and "Lap 32" or "49 min" in `.footnote`.
- Each part is its own button and opens that race. VoiceOver: "Austria is live, lap 32 of 71".
- Next to a small tab bar (`placement == .inline`) the tracks are left out.
- With three or more live races, show the first two and make the last part "+1", which opens the weekend.
- It never says who is leading, so it is safe for people who hide results.

`showsLiveBar`:

| Where | Live bar |
|---|---|
| Schedule, Results, News | Yes, when a race is live |
| Today | Only once the race cards have scrolled away (more than 330 down). At the top it would repeat the card |
| Any page you opened, and Search | No |

## The tab bar

- It gets small **only** when the live bar is there to take the space in the middle. With nothing live it always stays full size. `ContentView` already does this through `showsLiveBar`, so Today now follows along by itself: at the top it stays full, and it may get small once the live bar is there.
- Scrolling back up makes it full size again. Read the comments in `TabBarScrolling` first: on Today the live bar now appears in the middle of a scroll, which is the case they warn about. The bar must never end up on top of a full tab bar, or leave an empty space in the middle of a small one.
- Pages you open have no tab bar.

## The scene and the panel

Used for races, results, weekends, stories, the profile and Pro. Build one `PanelPage` view that takes a scene, a header, buttons for the top right and the content.

**The scene**, from back to front:

1. `AppBackground`, with `scene-mountains` on top. The picture is as wide as the screen and starts at the very top, behind the status bar. Below the picture use `SceneFloor`. On screens wider than 402 let it grow with the width.
2. The track or the helmet.

**The track** is the upright `hero-…` picture the app already has for every circuit, with the same `CircuitWithCars` and hero path as Today. The drawn track fits in 330 x 270, centered in the space between y 190 and the panel. `big: 26`, `small: 10`. The pictures of Austria, Spa, The Glen and Silverstone in `Screens/` show the track from a slightly lower angle. Do not copy that. Use the pictures you have, so every circuit looks the same. A race without a track keeps `FallbackCircuit`.

**The panel** stops in three places. Its top is at:

| Place | Top |
|---|---|
| Up | 112 |
| Half open, where a page starts | 500 to 520, see each page |
| Down, only the header shows | 748 |

- Grabber: 36 x 5, 6 from the top.
- Header: the title (44 bold) at the left, a number (`.title.bold()`) at the right on the same baseline. Under each a line in `.body`, `InkSecondary`. The header stays in place while the content scrolls under it, with a soft edge.
- Content scrolls only when the panel is up. Pulling down at the top of the content lowers the panel.
- While the panel goes up, the scene moves up by 60 and grows to 1.07. While it goes down, it grows to 1.10. With Reduce Motion it does neither, and the panel moves without a spring.
- Tapping the grabber or the header switches between up and half open. VoiceOver gets it as an adjustable element called "Panel".
- Round buttons at y 60: close at the left, the others at the right. Close goes back to where the page was opened from. The swipe from the left edge must keep working.

The simplest way to get this feeling right is one normal vertical `ScrollView`, so the system does all of the physics. Not compiled:

```swift
ScrollView {
    LazyVStack(spacing: 0, pinnedViews: .sectionHeaders) {
        Color.clear.frame(height: 748)                 // the scene shows through here
        Section { content } header: { header }         // the panel
    }
}
.scrollPosition($position)                             // starts at 748 - half
.scrollTargetBehavior(PanelStops(stops: [0, 748 - half, 748 - 112]))  // free scrolling after the last stop
.background { scene }                                  // reads the offset for its move and its size
```

If that fights with the pinned header or the corners, tell me before you try something else. Do not use a system sheet for it: the page then no longer closes with a swipe from the left edge.

## Large text

- At accessibility sizes a row puts its value under its name, as `SplitRow` does now.
- The header puts its number under the title.
- The grid of small cards becomes one column.
- Nothing may be cut off. Titles of 40 and 44 may shrink to fit on one line.

## Hidden results

People who hide results must never see who is leading or who won: not in cards, rows, panels, titles, the live bar, news or VoiceOver. Use `privacy` the way the app does now. A hidden live leaderboard keeps its rows and blurs the names and gaps.
