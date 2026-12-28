# Step 3: widgets

Pictures: `Screens/3 Widgets`. They work whether the Live Activities switch is on or off, and never show the lap, because iOS updates widgets too slowly for that.

| Widget | Sizes | What it shows | Tap opens |
|---|---|---|---|
| **Races today** | Small, medium, large | Small: the race that is on, "LIVE", "Ends around 10:30", its track. If nothing is on, the next one. Medium: every race today by the hour, with the bars and the "Now" line. Large: the race that is on with a big track, then a row for each race today | The race. Medium and large: the weekend |
| **Next race** | Small, medium | Small: "The Glen", "in 2 h 29 min", the track. Medium: also the start time and the rain, only when rain is likely | The race |
| **Coming up** | Medium | The next day with races, up to two tracks with name and time | The weekend |
| **Last result** | Small | The first three. Hidden: "Result hidden", the track, and a "Show" button that works in the widget | The result |
| **Standings** | Small | The first three with points. Hold the widget to pick a series, only the ones we have standings for | The standings |
| **Your helmet** | Small | My own helmet, with the days until the next race of the series I follow, not counting today. "7 days", "until Britain" | Profile |
| **Lock Screen** | Inline, rectangular, circular | Inline: "The Glen at 12:10 PM". Rectangular: the next race, or the ones on now. Circular: the outline of the track with the time it ends, or a ring with the time to the start | The race |

## Sizes

- The system sets the size, 158 x 158, 338 x 158 and 338 x 354 on this screen. Margins 16. Nothing smaller than 11.
- Small: title 20 semibold, line under it 15. Track 150 wide, reaching the lower edge with room around it. Titles above a list are 17 semibold.
- Rows of three: ball 22, name 15 semibold, 32 high. Balls are always white with dark numbers.
- Medium, by the hour: this is `DayTimeline` in small. Reuse its math. Bars from `small-timeline-bar-…`.
- Large: rows are 42 high, with `mini-helmet-small-…` 28 wide, text 17. The track is 300 wide.
- `mini` is for up to 44 points, `small` for up to 140, `big` for more.
- Background `Card`, with `containerBackground`.

## The timeline

Everything comes from `SampleLoop`. One entry at 0, 2, 4, 6 and 8.5 minutes into each loop, for the next hour, then `.atEnd`. That is 30 entries, and about 24 reloads a day, which is inside what iOS allows. At 8.5 minutes the races are over: show the next race, and "Finished" by the hour. Never the winner.

Reload all of them when I change my helmet, My series, hidden results, the series colors, or the Live Activities switch.

## Clear and tinted

Check `widgetRenderingMode`. In `.accented` and `.vibrant`: tracks and helmets as `.widgetAccentedRenderingMode(.desaturated)`, "LIVE" as a plain label, text in one color. The Lock Screen uses drawn outlines from our circuit paths, not pictures.

**Done when**

- Every widget and size looks like the pictures in light, dark, clear and tinted, and in StandBy.
- The time to the start and the "Now" line move every two minutes, and match the app.
- "Show" reveals the result without opening the app, and the app knows it afterwards.
- A tap opens the right page from a cold start too, and Back goes to the right tab.
- Long names such as "GT World Challenge" and larger text do not get cut off in the middle.
- VoiceOver reads each widget as one sentence.
