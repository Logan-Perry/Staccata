# Staccata: the home screen with cards

Rebuild the Today tab to match the pictures in `Screens/`. Nothing else in the app changes.

Where this file and a picture disagree, this file wins. All sizes are points on a 402 x 874 screen with a top safe area of 62, measured from the top of the screen at rest. The pictures use the font Inter. The app keeps using the system font, so text can be a point or two wider or narrower.

## What is in this folder

| Folder | What it is | What to do with it |
|---|---|---|
| `Screens/` | The finished design. Names ending in `-dark` are dark mode | Compare your build against these |
| `Assets/` | 3 large helmets: `helmet-one-wec`, `helmet-one-imsa`, `helmet-one-gtwc` | Copy the folders into `StaccataDesign.xcassets/Images` |

Everything else is already in the app: `hero-…`, `circuit-…`, `timeline-bar-…`, `helmet-small-…`, `helmet-f1`, `helmet-indycar`.

## Rules

1. One row style for every list on the page. See "The row". Do not make the leader bigger or bolder than second and third.
2. Text styles only, no fixed font sizes. Everything follows Dynamic Type.
3. Red text only means "you can tap this": "See Schedule" and "All News".
4. No pulsing or blinking dots, and no live dot at all on this page. The word "Live" is enough.
5. Everything you can tap is at least 44 high.
6. Liquid Glass only on the small bar, the profile button and the tab bar. Cards are solid: use the existing `cardBackground(radius:)`.
7. A race that has not started looks just as strong as a live one. Never lower its opacity.

## Text sizes

| What | Style | Color |
|---|---|---|
| Page title | `.largeTitle.bold()` | `Ink` |
| Section titles, race name on a race card | `.title.bold()` | `Ink` |
| Titles inside the other cards | `.title2.bold()` | `Ink` |
| Name in a row, name on the timeline | `.headline` | `Ink` |
| Value in a row, times on the timeline, card dates | `.body` | `InkSecondary` |
| Hours under the timeline, news source | `.subheadline` | `InkSecondary` |
| "Now" | `.subheadline.weight(.semibold)` | `Ink` |
| Links next to section titles | `.subheadline` | `BrandAccent` |

## The page, from top to bottom

| Part | Top | Height | Left | Width |
|---|---|---|---|---|
| "Your Sunday" | 62 | 41 | 20 | |
| Race cards | 118 | 474 | 16 | 342 |
| Timeline card | 604 | 198 | 16 | 370 |
| "Coming up" | 848 | 34 | 20 | |
| Coming up cards | 894 | 274 | 16 | 342 |
| "Worth reading" | 1214 | 34 | 20 | |
| News cards | 1260 | 318 | 16 | 342 |

- All cards have a corner radius of 34.
- "Your Sunday" is on the same line as the profile button, with their middles level. It uses today's weekday. It scrolls away with the page and fades out over the first 40 points.
- 46 of space above a section title, 12 below it. `SectionHeading` is used on other screens too, so give it an option for the bigger title. Do not change how it looks elsewhere.
- Heights are for the default text size. Do not hard-code them where text can grow. See "Large text".

## The row

Used for the leaderboard, the countdown and weather, the coming up races, and "What you missed". Make one view for it.

- At least 44 high, no padding of its own at the sides.
- First a column 40 wide with something 28 in size at its left edge: a number, an SF Symbol or a small helmet.
- Then the name in `.headline`, `Ink`. At the right edge the value in `.body`, `InkSecondary`, with `.monospacedDigit()`.
- A `Hairline` between rows, never above the first or below the last one. It starts at the name, not at the number, and runs to the right edge of the row.
- Every row is identical: same height, same number size, same weight.

`PositionBall` is 25 with `.footnote` now, and Results uses it too. Give it a size option for 28 with `.subheadline.weight(.semibold)`, and leave Results as it is.

## Race cards

One card per race today, in the order of `todaysRaces`. Swipe sideways to see the next one.

**Swiping.** A horizontal `ScrollView` that always stops at a card. The space between cards is 10, so the next card shows at the right edge of the screen. The last card lines up with its left edge at 30 and the previous one just visible, as in `03-before-a-race`. Shadows must not be cut off. Something like this, not compiled:

```swift
ScrollView(.horizontal) {
    LazyHStack(spacing: 10) {
        ForEach(races) { race in
            RaceCard(weekend: race)
                .containerRelativeFrame(.horizontal) { width, _ in width - 60 }
        }
    }
    .scrollTargetLayout()
}
.contentMargins(.leading, 16, for: .scrollContent)
.contentMargins(.trailing, 30, for: .scrollContent)
.scrollTargetBehavior(.viewAligned)
.scrollPosition(id: $selectedID)
.scrollIndicators(.hidden)
.scrollClipDisabled()
```

Use plain `HStack` if `LazyHStack` makes the cards jump or gives them different heights. There are never many. With only one race the card is 370 wide and does not scroll.

**In the card**, measured from the top of the card. The padding is 20 at the sides.

| Part | Top | Notes |
|---|---|---|
| Race name | 18 | One line, may shrink to fit |
| Status | 52 | One line, `.body` |
| Progress bar | 84 | 6 high, a capsule. Live races only |
| Track | 108 | Drawn track fits in 212 high, centered |
| Rows | 334 | 3 rows of 44, 8 of space under them |

- **Status:** the first part is semibold in `Ink`, the rest is regular in `InkSecondary`. Live lap race: "**Live**, lap 32 of 71". Live timed race: "**Live**, 49 min left". Before the start: "**Starts 12:10 PM**, ends 6:10 PM". The other cases in `TodayRace.status` keep their words. "39 to go" is gone.
- **Progress bar:** `SurfaceFill` behind, the series color in front. Laps done out of all laps, or time done out of the full length in a timed race. Leave the space empty before the start, so the track is in the same place on every card. It replaces `ProgressTicks` here. Other screens keep their ticks.
- **Track:** the upright `hero-…` picture for every race, also The Glen, which is on its side today. `HeroPicture(track:height:maxWidth:)` with a height of 212 and a width of 302 fits this, once the sideways exception is gone. Live races keep the moving cars, with `big: 20` and `small: 9`.
- **Rows, live:** the number, the name, then "Leader" or the gap.
- **Rows, before the start:** the fact is the name and the explanation is the value. That is the other way around from now.

| Symbol | Name | Value |
|---|---|---|
| `stopwatch` | 2 h 29 min | Until the start |
| `sun.max.fill`, or `cloud.rain.fill` if it rains | 78°, dry | At the start |
| `cloud.rain.fill` | Rain likely | After 4 PM |
| `sun.max.fill`, when no rain is expected | Rain unlikely | During the race |

- Symbols are `Ink`, one color, about 26 high.
- Without a forecast, use `facts` from the race details the same way: "3.4 mi" is the name, "Lap length" is the value. Pick a fitting plain symbol.
- Fewer than three rows is fine. The rows then start at the same height and the space under them stays empty.
- The whole card is one button that opens the race, with `app.open(weekend)` as it is now.

## Timeline card

One card with every race today on one time axis. It has no title, because "Your Sunday" is right above it.

- Reuse `DayAxis` and `TimelineBar`. The width is now the width of the card, with 20 at each side.
- 10 of padding above the rows. A row is 44 high with the middle of its bar at 22.
- The name starts 14 after the end of the bar. The time is at the right edge, 20 from the card's edge, on the same baseline. Keep "Ends around 10:30", "Ends 10:30" and "12:10 PM".
- When they do not fit beside the bar, the row is 66 high: name and time on top, starting 2 after the start of the bar, and the middle of the bar at 47. The Glen does this.
- All names have the same size, weight and color, whichever race is selected.
- A race that started yesterday runs off the left edge of the card. Clip the bars to the card's shape.
- The "Now" line is 2 wide in `Ink`, on top of the bars. The hours are under the rows, 20 high, with 14 of space below.
- A tap on a race slides the race cards to that race and scrolls the page to the top. With Reduce Motion both happen without animation.

## Coming up

The same swiping as the race cards, with one card per day from `nextDays`.

| Part | Top in card | Notes |
|---|---|---|
| "Next Sunday" and "July 5" | 18 | On one baseline, the date at the right |
| Tracks | 56 | The normal `circuit-…` pictures side by side, 156 x 117 each, reaching 8 past the padding |
| Rows | 178 | One row per race: `helmet-small-…` at 32 wide, race name, start time. 8 of space under them |

- One race on a day: its track is centered, up to 220 wide. Three races: the tracks share the width. There is always a row for every race.
- All cards here are as high as the highest one.
- A tap on a track or a row opens that race. Keep the transition where the page grows out of the tapped track, also when the row is tapped.

## Worth reading

The same swiping, with one card per story.

- First `library.news.lead`, then up to three headlines from `app.headlines`: the first one for each series that races today, in the order of the race cards, then the newest of the rest. The pictures show them in a slightly different order. Follow this rule.
- `app.headlines` already leaves out stories that give away a hidden result. Keep it that way.
- Title at 18 from the top, up to three lines. Source 4 below it: "Staccata, 3 min read", "ESPN, yesterday".
- **Lead story:** a close-up of its track. Take the `hero-…` picture that belongs to `lead.circuitImage`, 560 wide, in the bottom 218 of the card, moved 28 to the left and 26 up. The card cuts it off. No cars on it.
- **Headlines:** the large helmet of the series, 268 x 200, centered horizontally, 4 above the bottom of the card. `helmet-f1`, `helmet-indycar`, and the three new `helmet-one-…` pictures.
- The lead opens the story in the app, the others open their link, as now.

## Scrolling

The big track no longer flies into the small bar. The race cards simply scroll away.

- The small glass bar fades in between 380 and 430 of scrolling and moves up 10 while it does. It works the same in both directions, driven only by the scroll position. With Reduce Motion it only fades.
- It shows a small picture of the track of the selected race, 38 x 40, then the name and the line below it, as now. 8 of padding at the left, 9 between, 18 at the right. Tapping it opens the race.
- `DockBar` can do this with a fixed `barStart` and `makesRoom: false`.
- Keep the system's soft edge at the top.
- `HeroDock`, `DockedHero`, `HeroPlacement` and `TodayScroll` are used by Results, races and stories. They must keep working exactly as they do now. Remove only code that nothing uses anymore.

## Other situations

- **No race today:** the title still says "Your Monday". One card with the next race, 370 wide, then "What you missed" with its races in the new row style, then the rest. No timeline card.
- **Results hidden:** the names and the gaps of a live race are blurred like now, and VoiceOver says "Position 1, hidden". The small bar does not name the leader.
- **Series not followed:** nothing changes, the lists already leave them out.
- **iPad:** the content stays at most 500 wide.

## Large text

- At accessibility sizes the value goes under the name in every row, like `SplitRow` does. The number or symbol stays at the first line.
- Cards grow with their text. Cards next to each other stay equally high.
- Nothing is cut off with "…", and race names may use more lines.
- The timeline uses its existing layout for large text, inside the card.

## VoiceOver

- Section titles and race names are headings.
- One item per line on a race card, like now: "Position 2, Antonelli, plus 2.1 seconds".
- The race cards can be changed without swiping sideways: the timeline does that, with the hint "Shows this race above".
- Pictures are hidden, except where a picture is the only way to open something.

## Done when

1. The app builds without new warnings and all tests pass.
2. The top matches `01-top` and `01-top-dark`, with the timeline card visible above the tab bar.
3. The three leaderboard rows have the same height, number size and text weight, and the lines start at the names.
4. Swiping goes to Spa (`02`) and The Glen (`03`), and always stops at a card.
5. Tapping The Glen on the timeline slides to its card, also when the page is scrolled down.
6. The page matches `04` to `09` while scrolling and swiping.
7. The small bar shows the race that is selected, and never overlaps the profile button.
8. A quiet day, hidden results and the largest text size all look right.
9. Results, a race page, a story, News and Schedule look and move exactly as before.
