# Staccata: the new Results tab

Rebuild `ResultsView` and `ResultView` to match the pictures in `Screens/`. Nothing else in the app changes.

Where this file and a picture disagree, this file wins. All sizes are points on a 402 x 874 screen. The pictures use the font Inter. The app keeps using the system font.

**The most important rule: every race gets a full page.** Monaco is the main example, but it is not special. All seven races in `Data/results.json` have a winner story, a leaderboard, four facts and a race story. If one race looks emptier than Monaco, it is not finished. The six `other-…` pictures show what the rest must look like.

## What is in this folder

| Folder | What it is | What to do with it |
|---|---|---|
| `Screens/` | The finished design. Names ending in `-dark` are dark mode | Compare your build against these |
| `Assets/` | 8 helmet pictures | Drag them into `StaccataDesign.xcassets/Images` |
| `Data/results.json` | All seven results, with real information | Replace `Staccata/Data/results.json` |
| `Swift/WinnerHelmet.swift` | Picks the helmet and knows where it sits in its picture | Add to `Staccata/Design` |

`WinnerHelmet.swift` has not been compiled yet. Build it first and fix anything Xcode flags, without changing the numbers.

## Rules for these screens

1. No cards. Space and hairlines keep things apart.
2. No pulsing, blinking or glowing dots.
3. Red text only means "you can tap this". Gaps, times and points are never red.
4. Only Apple text styles, so everything follows Dynamic Type. No fixed font sizes.
5. Everything you can tap is at least 44 high.
6. Liquid Glass only on the buttons at the top, the small bar and the tab bar. Never behind content.
7. Never invent a fact. `null` or an empty list means it is not known: leave that line or section out and close the space. No dashes and no "N/A".

## 1. Data

The new `results.json` keeps the same seven IDs in the same order. Three old keys are gone: `listTitle`, `didNotFinish`, and the short version of `finishers`. These are new in `RaceResult`:

```swift
let circuitImage: String?        // nil for Detroit
let winnerName: String           // "Kimi Antonelli"
let winLine: String              // "Won the Monaco Grand Prix"
let winDetail: String            // "Mercedes, June 7"
let barTitle: String             // "Antonelli"
let barDetail: String            // "Won Monaco by 6.3s"
let driversInCar: Int            // 1, 2 or 3
let reasons: [Reason]            // title, detail
let facts: [ResultFact]          // label, value, detail
let story: [StoryMoment]         // when, title, detail
let finishers: [Finisher]
let retired: [Retirement]        // name, team, reason, laps: Int?
let showAllLabel: String         // "Show All 22 Drivers"
let pointsTitle: String?         // "Points after Monaco"
let pointsAfter: [PointsRow]     // name, points
let sources: [URL]
```

`Finisher` gets three more, all optional: `gapText: String?` ("+1 lap"), `points: Int?` and `qualified: Int?`.

`sources` says where the facts came from. Do not show it in the app.

Make all of these `Decodable, Hashable, Sendable` like the types around them. Remove `knownGaps`, which nothing needs any more.

**Write a test that keeps every race full.** It loads the bundled file and checks each result:

- exactly 4 reasons and 4 facts, and at least 7 story moments
- finishers are numbered 1, 2, 3 … with no gaps
- finishers plus retired equals the number in `showAllLabel`
- `circuitImage` exists in the asset catalog, or `numberImage` does when it is nil
- the helmet picture for its series and `driversInCar` exists

This test must also pass for every race that is added later.

## 2. The race page

The order, top to bottom. Text starts 20 from the left and ends 20 from the right.

1. Winner's name, what he won, team and date
2. The helmet
3. How he won
4. Leaderboard
5. At a glance
6. How it happened
7. Points after the race

Section titles are `.title2.bold()`, `Ink`, with 34 of space above and 4 below (12 below for "At a glance").

### Top

| Part | Style |
|---|---|
| `winnerName` | `.largeTitle.bold()`, `Ink`. Starts 54 below the safe area, right under the bar |
| `winLine` | 2 below, `.headline`, `Ink` |
| `winDetail` | directly under it, `.subheadline`, `InkSecondary` |

If the name does not fit on one line, use `.title.bold()` over two lines and leave `winDetail` out. Only Le Mans needs this today. Never cut a name off and never shrink it below `.title`. Keep "de Vries" on one line with non-breaking spaces.

### Helmet

- `WinnerHelmet(series:drivers:)` gives the picture and the box of the drawn helmets. The picture is 322 x 241.5.
- Center the **drawn box** across the page, not the picture. Its middle rests 106 below the text at the top, so all three kinds sit at the same height. The space from the text to the next heading is 243.
- Keep the shadow. It is part of the picture, so never clip it.
- It stands for the driver, so it is decoration: `.accessibilityHidden(true)`.

### How he won

Title: "How he won", or "How they won" when `driversInCar` is more than 1. One row per reason: title in `.title3.weight(.semibold)`, `Ink`, then detail in `.subheadline`, `InkSecondary`. 11 above, 12 below, a hairline between rows. Text wraps, it is never cut off.

### Leaderboard

Closed, it shows the first three finishers and a button. Open, it shows everyone.

Each row is at least 60 high, with a hairline between rows:

- The white ball from Today (`PositionBall`), 25 x 25. Move it out of `TodayHeader.swift` so both pages use the same one.
- 10 of space, then the name in `.title3.weight(.semibold)`.
- Under the name in `.subheadline`, `InkSecondary`: the team. When **every** finisher in that race has `qualified`, add ", qualified 3rd". When some are missing, show only the team for all of them, so the list never looks patchy.
- At the right in `.headline`, `.monospacedDigit()`: first place shows `winningTime`, rounded to one decimal, or the laps as they are. The others show `GapText.gap(gapSeconds)`, or else `gapText`, or else nothing.
- Under that in `.subheadline`, `InkSecondary`: "25 points", "1 point" or "No points". Leave it out when `points` is null for the whole race.

The button sits under the rows, full width and 50 high, with a hairline above it: `showAllLabel` in `.body`, `BrandAccent`, and a `chevron.down` 8 to the right.

**Opening**

- The other finishers slide out between third place and the button. Use one `withAnimation(.smooth(duration: 0.45))`. The chevron turns 180 degrees and the text becomes "Show Less".
- The page does not jump. The top three stay exactly where they are.
- After the last finisher comes a small title "Did not finish" in `.headline`, 22 above and 4 below. Leave it out when `retired` is empty.
- Retired rows have the same height and no ball, with the name in line with the names above. At the right the reason, and under it "43 laps". Leave the laps out when they are null, or when the reason is "Did not start".
- "Show Less" closes it and scrolls back so the "Leaderboard" title sits just under the small bar. Do not scroll when that title is still on the screen.
- `.sensoryFeedback(.selection, trigger: isOpen)`. With Reduce Motion the rows only fade, 0.2 seconds.
- It starts closed every time the page opens.

### At a glance

The four `facts` in two columns with 16 between them and 18 between rows. Label in `.subheadline`, `InkSecondary`. Value in `.title3.weight(.semibold)`, `Ink`. Detail in `.subheadline`, `InkSecondary`.

### How it happened

One row per `story` moment. `when` is in a column 68 wide, `.subheadline.weight(.semibold)`, `InkSecondary`. It must grow with the text size. Next to it the title in `.headline` and the detail in `.subheadline`, `InkSecondary`. 12 above, 13 below, a hairline between rows. No line, dots or icons at the side.

### Points after the race

Title is `pointsTitle`, with "Standings" at the right in `BrandAccent`, regular weight (`SectionHeading`). It opens the Standings tab on this race's series. One row per driver, 70 high: name and points in `.title3.weight(.semibold)`, and under them `Image("timeline-bar-…")` from Today, resized with the same cap insets. The first bar is as wide as the text, the others in proportion to their points, never under 36.

Leave the whole section out when `pointsAfter` is empty.

## 3. Scrolling

The helmet does exactly what the track does on Today: it moves up with the page, gets squeezed by "How he won", drifts left and parks in a small glass bar. Reuse `HeroDock`, `HeroPlacement` and `TodayScroll`. Do not write new math, springs or timers.

`HeroDock` needs two small additions. The defaults keep Today the way it is, and its tests must still pass.

```swift
/// The middle of the docked picture, from the left edge.
var dockX: CGFloat = 47
/// The scroll distance at which the bar starts to appear. `nil` works it out from the rows.
var barStart: CGFloat?

var dockCenter: CGPoint { CGPoint(x: dockX, y: safeTop + 22) }

// at the start of bar(at:)
let shown = if let barStart {
    Self.smooth((y - barStart) / 40)
} else {
    Self.smooth((y - (rowsTop + 2 * rowHeight - safeTop - 32)) / 34)
}
```

For the race page:

- `trackSize` is the size of the drawn helmet box, and `trackTop` is where it rests.
- `timelineTop` is the top of the "How he won" title plus 3.
- `dockX` is 99, because the back button is in front of it.
- `barStart` is `end - 93`.
- `rowsTop` is not used here. Pass 0.

**The small bar** starts 68 from the left, with its top at the safe area, 44 high, the same glass and text styles as `TodayBar`. Line 1 is `barTitle`, line 2 is `barDetail`. Padding 62 at the left and 18 at the right. It never reaches the share button: shrink its text to 0.7 first. Tapping it scrolls to the top.

- Keep the system's back button and share button, and the swipe to go back. The helmet and the bar go in an overlay above the scroll view. Remove `.scrolledTitle` from this page.
- If the system's bar covers the overlay or takes its taps, the bar may go in the toolbar next to the back button. The helmet still has to land in it.
- `HeroPlacement` has the Reduce Motion version already.

**Check your numbers.** With `safeTop: 62, centerX: 201, trackSize: 200.6 x 209.9, trackTop: 207.1, timelineTop: 447, rowsTop: 0, dockX: 99` you should get:

| Scrolled | Center x | Center y | Scale |
|---|---|---|---|
| 0 | 201 | 312.1 | 1 |
| 60 | 201 | 252.1 | 1 |
| 150 | 171.7 | 200 | 0.819 |
| 200 | 133.4 | 175 | 0.581 |
| 230 | 113.4 | 157.1 | 0.428 |
| 260 | 100.9 | 113.9 | 0.23 |
| 298 and more | 99 | 84 | 0.167 |

Add this table to `HeroDockTests`. Like on Today, the pictures show the bar 2 higher. Follow the table.

## 4. Before the reveal

Keep `ResultView`'s reveal the way it works now, with the helmet in place of the number. See `race-0-before-reveal`.

- While `privacy.hides(result.id)`: the large title is `result.title`, then `seriesLabel` in `.headline` and `date` in `.subheadline`. The glow in the series color is where the helmet will be, and the red "Reveal Result" button (`MainButtonLabel`) is where "How he won" will be. Nothing else is on the page.
- Tapping it: the helmet falls and lands with the haptic and the small squash the number has today. Then the title changes to the winner's name, and then the rest fades in.
- The small bar and the helmet's scroll effect only exist after the reveal.
- Before the reveal nothing may say who won: not the navigation title, the share text or VoiceOver. The helmet's color only shows the series, but for shared cars the number of helmets is fine too.

## 5. The overview

See `overview-1`, `overview-2-scrolled` and `overview-3-hidden`. Every race is the same size, newest first. No lead card and no tiles.

- `PageHeader`, the Races and Standings switch, and the eye button stay as they are.
- Races are grouped by month. The month is a `.title2.bold()` heading, 22 above the first and 18 above the next. Take it from `date`, not from `group`.
- Each row is a button at least 112 high, with a hairline between rows, 20 from both edges.
- Left: the sideways `circuitImage`, 132 x 99, pulled 12 past the left margin. Detroit has no track picture yet, so it shows `numberImage`. This is the only place car numbers are left.
- 10 to the right, line 1: `tileTitle` in `.headline`, and at the right "Formula 1, Jun 7" in `.footnote`, `InkSecondary`.
- Then the first three finishers, each 21 high in `.subheadline`: position in `InkSecondary` in a column 18 wide, the name, and the gap at the right in `InkSecondary`. The winner's name is semibold and has no gap.
- Hidden: the three lines are replaced by "Result hidden" in `.subheadline`, `InkSecondary`, and a "Show" button in `BrandAccent`, 44 high. "Show" reveals the lines right there with a short fade. Tapping anywhere else opens the race page, where the reveal waits. The row keeps its height, so nothing moves.

## 6. Standings

See `standings`. The series menu stays.

- "Drivers' Championship" in `.title2.bold()`. Under it "Antonelli leads by 41" in `.subheadline.weight(.semibold)`, then ", after Barcelona" in `InkSecondary`.
- First three rows, 78 high: the white ball, the name in `.title.bold()`, the team next to it in `.subheadline`, `InkSecondary`, and the points at the right in `.title.bold()`. When name and team do not fit on one line, the team goes under the name.
- The rest, 66 high: the position in `.headline`, `InkSecondary`, the name and points in `.headline`, the team in `.subheadline`.
- Under every row a `timeline-bar-…` in proportion to the leader's points, never under 36.

## 7. Larger text

When `dynamicTypeSize.isAccessibilitySize` is true:

- One column everywhere. The helmet is part of the page and scrolls away, and there is no small bar.
- Leaderboard: the ball, then name, team, gap and points under each other.
- "How it happened": `when` goes above its title. "At a glance" is one column.
- Overview: the track picture goes above the text, and gaps go under the names.
- Nothing is cut off with "…" at any size.

## 8. VoiceOver

- The name is a header: "Kimi Antonelli, won the Monaco Grand Prix, Mercedes, June 7". Every section title is a header.
- A leaderboard row is one item: "Position 2, Hamilton, Ferrari, qualified 3rd, plus 6.3 seconds, 18 points".
- The button says "Show All 22 Drivers" and whether the list is open. When it opens, focus moves to fourth place.
- A story row is one item: "Lap 43. Norris is out. A battery problem ends his race."
- Bars and hairlines are hidden from VoiceOver.

## 9. What to delete

`LeadCard`, `ResultTile`, `ResultButton`, `NumberPicture`, `FlagCard`, `FinishersCard`, `LeaderCard`, and `GapSticks` if only its own preview is left. Keep the `number-…` pictures: Detroit uses one.

## Missing information

These could not be found, so the data says `null` or has an empty list. The page must look right without them. Do not fill them in yourself.

- Starting positions for Barcelona, Canada, Road America and Le Mans
- Championship points after Le Mans and Detroit
- Gaps from sixth place down at Le Mans and from third place down in Detroit, and the laps of the retired cars at Le Mans
- A track picture for downtown Detroit

When results come from a live service one day, a new race must pass the test in step 1 before its page is shown as finished. Until its story is ready, leave out "How it happened". Never write one from a guess.

## Done when

- [ ] The test in step 1 passes for all seven races.
- [ ] All seven race pages match their pictures. None looks emptier than Monaco.
- [ ] It matches `Screens/` in light and dark.
- [ ] `HeroDock` passes both tables, and Today has not changed.
- [ ] The leaderboard opens and closes without the page jumping, on Monaco (22), Gateway (25) and Detroit (11, nobody retired).
- [ ] The helmet parks in the bar for one, two and three helmets, and never overlaps the back button or the share button.
- [ ] Swiping back still works.
- [ ] With results hidden, no winner shows anywhere before the reveal. Try "Show" in the list and "Reveal Result" on the page.
- [ ] The words "At the flag" are gone from the app.
- [ ] Reduce Motion, Increase Contrast and the largest text size work.
- [ ] No dot pulses anywhere, and there are no new warnings.
