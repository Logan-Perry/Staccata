# Staccata: the new News tab

Rebuild `NewsView` and `ArticleView` to match the pictures in `Screens/`. Nothing else in the app changes.

Where this file and a picture disagree, this file wins. All sizes are points on a 402 x 874 screen. The pictures use the font Inter. The app keeps using the system font.

## What is in this folder

| Folder | What it is | What to do with it |
|---|---|---|
| `Screens/` | The finished design. Names ending in `-dark` are dark mode | Compare your build against these |
| `Assets/` | 5 small helmets, one per series | Drag them into `StaccataDesign.xcassets/Images` |
| `Data/news.json` | The same news with a few more facts per story, and two new headlines | Replace `Staccata/Data/news.json` |
| `Swift/ShelfDock.swift` | The scroll math for the helmets, ready to use | Add to `Staccata/Design` |

`ShelfDock.swift` has not been compiled yet. Build it first and fix anything Xcode flags, without changing the numbers.

## Rules for these screens

1. No cards. Space and hairlines keep things apart.
2. No pulsing, blinking or glowing dots.
3. Red text only means "you can tap this": "All Series" and "Show". Headlines and sources are never red.
4. Only Apple text styles, so everything follows Dynamic Type. No fixed font sizes.
5. Everything you can tap is at least 44 high.
6. Liquid Glass only on the buttons at the top, the small bars and the tab bar. Never behind content.

## 1. Data

**`filters`** no longer has "All". It now has all five series, in the order and with the names for the row of helmets.

**`Headline`** changes:

```swift
let series: Series
let title: String
let source: String
let date: String            // "2026-06-27", replaces `when`
let circuitImage: String?   // replaces `image`
let givesAway: String?      // the ID of the result that this headline gives away
let url: URL
```

- `spokenWhen` is used on Today as well. Work it out from `date` and `app.now`, so Today still reads the same: "today", "yesterday", the weekday up to six days back, and "June 21" before that.
- `AppModel.headlines` leaves out a headline when `givesAway` is a result that `privacy.hides`. This replaces the search for the winner's name in the title.
- Add `hiddenHeadlines`, with the followed ones that were left out.

**`Article`** loses `image` and gets:

```swift
let circuitImage: String    // "circuit-austria"
let marks: [CornerMark]     // number, x, y
let barTitle: String        // "Austria's brakes"
let barDetail: String       // "3 min read"
```

`x` and `y` are fractions of the track picture's width and height, from its top left.

Add tests: the file loads, every `circuitImage` exists in the asset catalog, every `givesAway` is a real result, and headlines are sorted newest first.

## 2. News

The order, top to bottom. Text starts 20 from the left and ends 20 from the right.

1. "News" and the profile button
2. The row of helmets
3. The top story with its big track
4. The headlines, by day

### Title

"News" and the profile button rest exactly where they do on the Results tab, and the profile button moves up with the first bit of scrolling in the same way. There is no small centered title here, because the helmets go to that place. Keep `.navigationTitle("News")` so back buttons still have a name.

### The row of helmets

One button per **followed** series, in the order of `filters`. Hide the whole row when only one series is followed.

- The row is 92 high. Its top rests 12 below the title's row: at the safe area + 64.
- Each button has the picture `helmet-small-…` at 63 wide, and the name under it in `.footnote`, 6 from the bottom.
- Names are `InkSecondary` and regular. The chosen one is `Ink` and semibold, with a rounded `SurfaceFill` behind the whole button. All five helmets always stay in full color. Never dim the others.
- Tapping a helmet chooses that series. Tapping the chosen one again, or "All Series", shows everything.
- `.sensoryFeedback(.selection, trigger: series)`.

### The top story

**Nothing chosen:** the heading is "Staccata guide" and the story is `news.lead`. It opens the story page.

**A series chosen:** the heading is the series name, with "All Series" at the right (`SectionHeading`, regular weight). The story is the newest headline of that series. It opens the publisher's site.

- Heading: `.title2.bold()`, 22 below the row of helmets.
- The track picture, 402 x 300, as wide as the screen and centered. It starts 26 above the bottom of the heading, because the picture has empty space at its edges. Do not clip its shadow. It has no `trackKey`.
- On the guide, a white ball sits on the track for each mark, 26 wide, with the corner's number. Use `PositionBall`. The balls belong to the picture, so they scale with it.
- The headline in `.title.bold()`, 14 up into the picture's empty space. Two lines, balanced if you can.
- Under it the source line. The guide has "Staccata, 3 min read" without a helmet or an arrow.

**The source line** is the same everywhere: the small helmet at 22 wide, 5 of space, "RACER, yesterday" in `.subheadline`, `InkSecondary`, and a small `arrow.up.right` that says it opens outside the app.

### The headlines

- With nothing chosen, group them by day: "Today", "Yesterday", the weekday up to six days back, then "Earlier in June". Headings in `.title2.bold()`, 30 above.
- With a series chosen, one group called "More" with the rest of that series. Leave it out when there is nothing else.
- Each headline: title in `.title3.weight(.semibold)`, `Ink`, at most 330 wide, never cut off. The source line is 5 below it. 14 above, 15 below, a hairline between them. No pictures.
- Leave the day out of the source line when the heading above already says it. Keep it under "Earlier in June" and "More".
- They open with `openURL`, as they do now.

**Changing series:** the old stories fade out while the new ones fade in and slide 12 from the right, 0.28 seconds, `.easeOut`. That is `.transition(.raceSwitch)` from Today. A new tap takes over at once. If the page is scrolled further than 92, it goes back to 92, so the helmets stay in the bar and the new top story is in view.

### Hidden results

When `hiddenHeadlines` is not empty, a last row says "4 stories are hidden" in `.headline` and "They give away results you have not seen." in `.subheadline`, `InkSecondary`, with "Show" at the right in `BrandAccent`. For one story: "1 story is hidden" and "It gives away a result you have not seen."

- With a series chosen, count only that series.
- If the newest story of a series is hidden, use the next one that is not as the top story. If all of them are hidden, show only the series name and this row. See `news-4-hidden-wec`.
- "Show" shows the stories until the app is closed or results are hidden again. It does not reveal the result pages.

### No news

If a series has no stories at all, show `EmptyNote` with "No Formula 1 news right now."

## 3. Scrolling on News

The helmets shrink from the row into a small glass bar at the top left. `ShelfDock` gives every position, so do not add springs or timers.

- Make it the way Today does it: the helmets and the glass bar go in an overlay above the scroll view, and the scroll content has an empty space of the same height. Keep the scroll position in `TodayScroll`, so only the helmets are redrawn on every frame.
- The helmets stay buttons all the time. Lay each one out with `cell.frame` as its real size, not with `scaleEffect`, so the area you can tap is right at every moment. In the bar each one is 44 x 44.
- Order from back to front: page, soft edge, glass bar, helmets, profile button.
- The bar is `.glassEffect(.regular, in: .capsule)`. Use the system's soft scroll edge effect behind it, hidden until the page has scrolled 8.
- The chosen helmet keeps its fill in the bar.
- A drag that starts on a helmet must still scroll the page.

**Check your numbers.** With `safeTop: 62, width: 402, restTop: 126, count: 5` you should get:

| Scrolled | x of the first | x of the fifth | y | Button width | Helmet width | Bar opacity |
|---|---|---|---|---|---|---|
| 0 | 20 | 309.6 | 126 | 72.4 | 63 | 0 |
| 20 | 20.5 | 280.7 | 103.6 | 65 | 55.2 | 0 |
| 30 | 21 | 253.8 | 90.2 | 58.2 | 48 | 0 |
| 40 | 21.5 | 226.9 | 78.2 | 51.4 | 40.8 | 0 |
| 60 | 22 | 198 | 63.3 | 44 | 33 | 0.5 |
| 80 | 22 | 198 | 62 | 44 | 33 | 1 |
| 92 and more | 22 | 198 | 62 | 44 | 33 | 1 |

Write a unit test with this table. The pictures show everything 2 to 12 higher, because the design does not have your exact bar. Follow the table.

**With Reduce Motion on** there is no movement. The row scrolls away with the page and fades out between 20 and 50. Between 50 and 80 the bar fades in with the small helmets already in place.

## 4. The story page

See `story-1-top`, `story-2-scrolled` and `story-3-end`. It is the same idea as the race result page: title, one big object, then the text.

- Title: `.largeTitle.bold()`, `Ink`, right under the system's bar like the winner's name on a result. It wraps, it is never cut off. `byline` is 5 below in `.subheadline`, `InkSecondary`.
- The track: `circuitImage` at 402 x 300 with the white balls from `marks`. The middle of the drawn track is 134 below the byline, and the text starts 279 below the byline. The drawn track is the box around its path plus 12 on every side, the way `HeroPicture` works it out.
- `intro`: `.title3.weight(.semibold)`, `Ink`.
- Paragraphs: `.body` with the line spacing the page has now. Headings: `.title2.bold()`, 34 above.
- `card` keeps its name in the data but is not a card any more. Each point is a row: `PositionBall` with the corner's number, 12 of space, the title in `.title3.weight(.semibold)` and the detail in `.subheadline`, `InkSecondary`. 13 above, 14 below, a hairline between rows. These are the same balls as on the track, which is how you find each corner.
- `raceLink` is a row with a hairline above and below, at least 84 high: the track at 96 x 72, the race name in `.headline`, its status in `.subheadline`, `InkSecondary`, and a chevron. It keeps its `trackKey`.
- Save and Share stay in the system's bar, in `Ink`. Everything about the dark picture goes: the white symbols, the dark status bar and the gradients.

**Scrolling.** Exactly like `ResultView`: `HeroDock`, `HeroPlacement` and `DockBar` with `makesRoom: false`. The balls shrink with the track. Tapping the bar scrolls to the top.

- `trackSize` is the size of the drawn track, `trackTop` is where it rests, and `timelineTop` is the top of the intro text plus 1.
- `dockX` is 99, `barStart` is `end - 93`, `rowsTop` is 0.
- The bar starts 68 from the left and stops 8 before the Save button.

**Check your numbers.** With `safeTop: 62, centerX: 201, trackSize: 349.6 x 177.4, trackTop: 266.3, timelineTop: 501, rowsTop: 0, dockX: 99` you should get:

| Scrolled | Center x | Center y | Scale |
|---|---|---|---|
| 0 | 201 | 355 | 1 |
| 140 | 201 | 215 | 1 |
| 200 | 174.6 | 202 | 0.992 |
| 250 | 136.4 | 177 | 0.71 |
| 300 | 105.5 | 135.2 | 0.358 |
| 352 and more | 99 | 84 | 0.143 |

Add this table to `HeroDockTests`.

If `ResultView` and the story page end up with the same overlay code, move it into one shared view. The result page must look and work exactly as before.

## 5. Larger text

When `dynamicTypeSize.isAccessibilitySize` is true:

- The helmets are a normal row that you can swipe sideways, with the names at full size. They scroll away with the page and there is no small bar.
- The arrow stays next to the source. If the line is too long, it wraps.
- On the story page the track is part of the page and there is no small bar.
- Nothing is cut off with "…" at any size.

## 6. VoiceOver

- A helmet says "Formula 1 news", with `.isSelected` when it is chosen and the hint "Shows only this series". They stay in the same order in the row and in the bar.
- A headline says "Russell beats the clock for pole in Austria, Formula 1, opens ESPN" and is a link.
- The guide's track says "The track in Austria, with corners 1, 3 and 4 marked".
- A point says "Turn 1, Uphill and fast", then its detail.
- The small helmets in the source lines and the hairlines are hidden from VoiceOver.

## 7. What to delete

`LeadStory`, `HeadlineCard`, the filter buttons, `ArticleHero`, `PointsCard` and `RaceLinkCard`. Keep the `brake` picture and `CroppedPicture` only if something else still uses them: Settings and the Pro page still show the brake, and they are not part of this job.

## Done when

- [ ] It matches `Screens/` in light and dark.
- [ ] Both number tables pass as tests, and the tests that were there before still pass.
- [ ] Dragging slowly up and down, the helmets move smoothly with no jumps. A helmet can be tapped at the top, halfway and in the bar.
- [ ] Each of the five series shows its own track, and "All Series" and a second tap both go back.
- [ ] Turning a series off in Settings takes its helmet and its stories away. With one series left, the row is gone.
- [ ] With results hidden, no winner shows anywhere on News. The count is right for everything and for each series.
- [ ] Headlines open the right site. The guide opens inside the app.
- [ ] The numbers on the track in the story match the numbers in the text.
- [ ] "Worth reading" on Today still looks the same as before.
- [ ] Swiping back from the story works, and Save still works.
- [ ] Reduce Motion, Increase Contrast and the largest text size work.
- [ ] No dot pulses anywhere, and there are no new warnings.
