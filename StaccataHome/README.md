# Staccata: the new home screen

Rebuild the Today tab to match the pictures in `Screens/`. This replaces the hero, the "Your Sunday" card, the poster row and the story card in `TodayView`. Nothing else in the app changes, apart from step 8.

Where this file and a picture disagree, this file wins. All sizes are points on a 402 x 874 screen. The pictures use the font Inter. The app keeps using the system font.

## What is in this folder

| Folder | What it is | What to do with it |
|---|---|---|
| `Screens/` | The finished design at each scroll position. Names ending in `-dark` are dark mode | Compare your build against these |
| `Assets/` | 37 upright tracks named `hero-…` and 5 bars named `timeline-bar-…` | Drag all of them into `StaccataDesign.xcassets/Images` |
| `Data/hero-paths.json` | The center line of every upright track, same format as `circuit-paths.json` | Add to `Staccata/Data` |
| `Swift/HeroDock.swift` | The scroll math, ready to use | Add to `Staccata/Design` |

`HeroDock.swift` has not been compiled yet. Build it first and fix anything Xcode flags, without changing the numbers.

## Rules for this screen

1. No pulsing, blinking or glowing dots. There is no live dot on this screen at all. The word "Live" says it.
2. Red text only means "you can tap this". Gaps and times are `InkSecondary`.
3. Only Apple text styles, so everything follows Dynamic Type. No fixed font sizes, except the numbers drawn on the cars.
4. Everything you can tap is at least 44 high.
5. Liquid Glass only on the profile button, the small top bar and the tab bar. Never behind content.
6. There is no "Today" title on the screen. Keep `.navigationTitle("Today")` so back buttons still have a name.

## 1. Data

- Load `hero-paths.json` next to `circuit-paths.json` and add `heroPath(forImage:)` to `RaceLibrary`. The keys are the same as in `circuit-paths.json`: `circuit-spa` uses the picture `hero-spa` and the path `spa`.
- The upright pictures are 1206 x 1260 pixels, so 402 x 420 points. `TrackPicture` and `CircuitWithCars` assume 4:3 today. Give both an `aspect` value that defaults to `4 / 3`, and pass `402.0 / 420.0` for the upright ones.
- The **drawn track** is smaller than its picture. Its box is the smallest and largest x and y in the path, times the picture size, plus 12 on every side. All placing below uses that box, never the picture's edges.
- `selectedID` is new state in `TodayView`. It starts as the first race in `todaysRaces`. If that race leaves the list, go back to the first one.

## 2. The order of the page

1. Race name and status
2. Three big rows
3. The big track
4. "Your Sunday" timeline
5. "Coming up"
6. "Worth reading"

## 3. Race name, status and rows

Everything here starts 20 from the left and ends 20 from the right.

| Part | Rest position | Style |
|---|---|---|
| Race name | top at safe area + 4 | `.title2.bold()`, `Ink`. Keep 64 free on the right for the profile button |
| Status | directly under it | `.subheadline`, first part semibold `Ink`, second part regular `InkSecondary` |
| Progress bars | 8 below the status, 13 high | `ProgressTicks`, bars 2 wide and 7 high, the current one 13 high |
| Rows | 7 below the bars, 34 each | see below |

The status is one line:

- Lap race: **"Live, lap 32 of 71"** then ", 39 to go"
- Timed race: **"Live, 49 min left"** then ", ends 10:30"
- Later today: **"Starts 12:10 PM"** then ", ends 6:10 PM"
- Another day: **"Sunday, July 5"** then ", 10:00 AM"

`ProgressTicks` needs a color. Use this per series, for the bars only:

| Series | Light | Dark |
|---|---|---|
| F1 | `BrandAccent` | `BrandAccent` |
| WEC | #1F62CC | #6FA4FF |
| IMSA | #087360 | #2FC2A4 |
| IndyCar | #6D43CF | #AE90FF |
| GT World Challenge | #946000 | #F0A81C |

A race that has not started shows a hairline in place of the bars, in the same 13 of space.

**Rows while a race is live:** a white ball with the position, 10 of space, the name, and the gap at the right.

- Ball: 25 x 25, white in light and dark, number in `.footnote.bold()` and #14110E. In light mode add a soft shadow (black 20%, radius 3, y 2). It has to look like the numbered cars on the track, because that is how you find each driver.
- Name: `.title.bold()`, `Ink`
- Gap: `.title3.weight(.semibold)`, `InkSecondary`, `.monospacedDigit()`. First place says "Leader". Others use `GapText.gap`.
- With `privacy.hidesLive` on, blur names by 9 as the app does now, and hide the gaps the same way.

**Rows before a race:** same style without the ball, label at the left and value at the right.

1. "Starts in" and `RaceTime.countdown`, inside a `TimelineView(.everyMinute)`
2. "At the start" and the first temperature, like "78°, dry". Say "dry" when the first `rainPercent` is under 20, "rain" from 20 up.
3. "Rain likely" and "After 4 PM", using the first hour with a `rainPercent` of 35 or more. The hours in the data are one hour apart and begin at the hour the race starts, so work out AM or PM from the race start. If no hour reaches 35, show "Rain" and "Unlikely".

When a race has no weather, rows 2 and 3 are the first two of its `facts`, like "Lap length" and "5.891 km", then "Corners" and "18".

The whole block opens the race with `app.open(weekend)`.

## 4. The big track

- `CircuitWithCars` with the upright picture and path, `big: 24`, `small: 10`. Before a race there are no cars, only the picture.
- Center the drawn track across the page. Its top rests 1 above the bottom of the last row (243 on this screen size).
- **Size:** make everything down to "6 PM" fit above the tab bar. The height of the drawn track is what is left between the rows and the timeline, with 11 of space above the "Your Sunday" heading. Never lower than 240 or higher than 340, and never wider than the page minus 46. On this screen it comes out at 327.
- Keep the shadow. It is part of the picture, so never clip it.
- Tapping it opens the race. Do not give it a `trackKey`: the race page shows the track turned a different way, so growing one into the other would jump.

## 5. "Your Sunday"

Heading: `.title2.bold()`, "Your " plus the weekday. It has no card behind it.

**Rows.** One per race today, in the order of `todaysRaces`. Tapping a row selects that race. It does not open it.

- Bar: `Image("timeline-bar-f1").resizable(capInsets: EdgeInsets(top: 0, leading: 40, bottom: 0, trailing: 40))`, one picture per series. The picture is 76 high and has 22 of empty space at each side for the shadow. So for a bar from `start` to `end`, make it `end - start + 44` wide and begin at `start - 22`. Its middle sits 22 below the top of the row. Never draw a bar shorter than 36.
- A race that began before the axis starts runs off the left edge of the screen.
- Label: the short name in `.headline`, 8 of space, then "Ends around 10:30", "Ends 10:30" or "12:10 PM" in `.subheadline`, `InkSecondary`. Say "around" for lap races only.
- The label goes 12 to the right of the bar when it fits before the right margin. Row height 44.
- When it does not fit, the label goes above the bar, starting 3 in from the bar's left end. Row height 56, with the bar's middle at 45.
- **Selected row:** name semibold in `Ink`. **Other rows:** name regular in `InkSecondary`. The weight has to change too, not only the color.

**Axis.** The axis begins 8 from the left edge of the screen and ends 8 from the right edge. It covers 8:00 AM to 6:30 PM as now. Start earlier or end later when a race today needs it. Labels in `.footnote`, `InkSecondary`: Noon, 2, 4, 6 PM. Hide a label that is within 32 of "Now".

**Now.** One line, 2 wide, `Ink`, from the top of the first row to the bottom of the last, with "Now" in semibold `Ink` on the axis. It sits in front of the bars.

**Switching races:** the rows, the track, the status and the small bar all change together. Old content fades out while new content fades in and slides 12 from the right, 0.28 seconds, `.easeOut`. A new tap takes over at once. With Reduce Motion it only fades, 0.2 seconds. Add `.sensoryFeedback(.selection, trigger: selectedID)`.

**On a quiet day** the hero shows the next race, and "What you missed" stays in this place exactly as it is in the app now.

## 6. Scrolling

This is the part to get exactly right. `HeroDock` gives every position, so do not add springs or timers.

1. The names slide up and fade out just before they reach the top.
2. A small glass bar fades in at the top left.
3. The timeline pushes the track up. The track shrinks to fit in the space that is left, with the cars still driving.
4. The bar's text moves right, and the track parks in the bar next to it.
5. Scrolling back up plays all of it in reverse.

**How to build it**

- The track must not live inside the scroll view. Put it in an `.overlay` on top of it, with `.allowsHitTesting(false)`, so a finger on the track still scrolls the page. In the scroll content, leave an empty tappable space of the same size at the track's rest position. That is the button that opens the race.
- Read the scroll position with `onScrollGeometryChange`, as `contentOffset.y + contentInsets.top`.
- Keep that number in a small `@Observable` object that only the track, the small bar and the rows read. If it is plain `@State` in `TodayView`, the whole page is rebuilt on every frame and scrolling will stutter.
- Place the track with `.scaleEffect(scale)` and `.position(…)`. Scale around the middle of the drawn track, not the middle of the picture.
- Do not wrap any of this in `withAnimation`.

**The small bar**

- 16 from the left, its top at the safe area, 44 high, `.glassEffect(.regular.interactive(), in: .capsule)`. It is as wide as its content, never full width.
- Line 1: the short name in `.subheadline.weight(.semibold)`, `Ink`. Line 2 in `.footnote`, `InkSecondary`:
  - Live: "Russell leads by 2.1s", using second place's gap
  - Before the race: "Starts in 2 h 29 min"
  - With `hidesLive` on: "Lap 32 of 71" or "49 min left"
- Padding: 18 on the right. On the left `17 + 45 * room`, where `room` comes from `HeroDock.bar(at:)`.
- Tapping it opens the race. Hide it from touch and VoiceOver while its opacity is under 0.5.
- Bar text stops growing at `.xxLarge`, like the profile button.

**The top edge**

- `ProfileButton` stays at the top right, centered 22 below the safe area. It does not move when the page scrolls, so do not use the 12 point drop from `PageHeader` here.
- Use the system's soft scroll edge effect behind the bar, not a solid color. With `.safeAreaBar(edge: .top)`, move the content up again by the height of the bar, and use `.scrollEdgeEffectHidden(true, for: .top)` until the page has scrolled 8, or the race name will look blurred at rest.

**Check your numbers.** With `safeTop: 62, centerX: 201, trackSize: 341.1 x 326.6, trackTop: 243, timelineTop: 581, rowsTop: 142` you should get:

| Scrolled | Center x | Center y | Scale |
|---|---|---|---|
| 0 | 201 | 406.3 | 1 |
| 100 | 201 | 306.3 | 1 |
| 200 | 201 | 242 | 0.784 |
| 235 | 196.5 | 224.5 | 0.677 |
| 300 | 138.7 | 192 | 0.478 |
| 340 | 92.3 | 172 | 0.355 |
| 380 | 56.8 | 135.2 | 0.202 |
| 432 and more | 47 | 84 | 0.107 |

Write a unit test with this table. The pictures show the bar 2 higher than this, because the design does not have your exact safe area. Follow the table.

**With Reduce Motion on** the track scrolls away with the page and fades out between 340 and 400. Between 400 and 440 it fades in, already parked in the bar. The cars stand still.

## 7. Below the timeline

There are no cards here. Space keeps the sections apart.

**Coming up**, with "See Schedule" at the right (`SectionHeading`, link in regular weight). Let its heading start 24 below the axis, so it shows a little behind the tab bar before anyone scrolls. That tells people there is more.

- Take the next two days that have races. For each day: the day name in `.headline` at the left and "July 5" in `.subheadline`, `InkSecondary` at the right.
- Seven days from now, the same weekday is "Next Sunday". Fourteen days from now it is "The Sunday after". Any other day is just its name.
- Under it, two columns with 6 between them. Each race is the normal sideways `circuit-…` picture at the column's full width, then its title in `.headline` and its time in `.subheadline`, `InkSecondary`. Titles may use two lines.
- These do keep the track zoom: `trackKey(in: "next")`.
- Use the turned Interlagos that is already in the app.

**Worth reading**, 36 below, with "All News" at the right.

- The lead story: `.title.bold()`, then its byline in `.subheadline`, `InkSecondary`. No picture.
- Two headlines from `app.headlines`: `.title3.weight(.semibold)`, then source and day. A hairline above each. They open the same way as in `NewsView`.

## 8. Remove the pulse everywhere

`PulsingDot` in `LiveComponents.swift` draws a ring that grows and fades. Remove the ring and keep a still circle, and rename it `LiveDot`. It is also used in `LiveBar` and `DayTimeline`. No dot in the app may pulse, blink or glow.

## 9. Larger text

When `dynamicTypeSize.isAccessibilitySize` is true, use one column and skip the scroll effect. See the two large text pictures.

- Race name and status wrap over as many lines as they need. The two parts of the status go on separate lines.
- Balls grow with the text (`@ScaledMetric`). When a name and its gap do not fit on one line, the gap goes under the name.
- The track is part of the page and scrolls away with it. There is no small bar.
- Each timeline row has its label above its bar, name and time on separate lines. Leave out the axis, and draw a short "now" mark on each bar.
- Coming up shows one race per row.
- Nothing is cut off with "…" at any size.

## 10. VoiceOver

- The race name is a header.
- Each row is one item: "Position 2, Antonelli, plus 2.1 seconds". The three rows, the track and the small bar each say what they open.
- Timeline rows are buttons: "Spa, ends 10:30", with the `.isSelected` trait on the selected one and the hint "Shows this race above".
- The cars, the axis and the now line are hidden from VoiceOver.

## Done when

- [ ] It matches `Screens/` in light and dark at every scroll position shown.
- [ ] `HeroDock` passes the table above.
- [ ] Dragging slowly up and down over the track scrolls smoothly, with no jumps, and the cars keep moving.
- [ ] Two texts never overlap at the top at any scroll position.
- [ ] Tapping Spa and The Glen changes the rows, the track and the small bar, both at the top and while docked.
- [ ] Every circuit has an upright track. Run through all races in `weekends.json` in a preview.
- [ ] Everything down to "6 PM" is above the tab bar on every iPhone where a 240 high track fits. On shorter ones the end of the timeline may sit behind the tab bar.
- [ ] The quiet day preview, results hidden, Reduce Motion, Increase Contrast and the largest text size all work.
- [ ] No dot pulses anywhere in the app.
- [ ] The existing previews in `TodayView` still build. Remove `PosterRow`, `StoryCard` and `TodayTimelineCard` only if nothing else uses them.

## Not decided yet

- The names, gaps, weather and progress are still the sample data in the app.
- There is no design for iPad or for the open iPhone Duo. Keep the 500 wide column there.
