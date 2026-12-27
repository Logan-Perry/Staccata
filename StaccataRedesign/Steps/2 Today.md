# Step 2: Today

Pictures: `Screens/2 Today`. Measurements: `2-…`.

`HeroDock`, `DockBar` and the track that parks in the small bar are not used on Today any more. Remove what nothing else uses.

**Top.** "Your Sunday" as the page title with `ProfileButton` at the right, through `pageHeader`. It uses today's weekday.

**Race cards.** One per race today, in the order of `todaysRaces`, 342 x 588, swiped sideways. Always stops at a card.

- **The last card ends 16 from the right edge**, exactly in line with the cards under it. The same for "Coming up" and "Worth reading". So the content margin is 16 on both sides. With one race the card is 370 wide.
- From the top: a chip (LIVE, or TODAY before the start) at 20. The short name at 51 in 40 bold, and at its right on the same baseline "Lap 32", "49 min" or "12:10 PM". Under them the full name and "of 71", "to go" or "in 2 h 29 min".
- The track is the `hero-…` picture, up to 302 x 260, centered between 120 and 440. Live races have the moving cars, `big: 22`, `small: 9`.
- Three `ListRow`s, the first at 448. Live: number, name, "Leader" or the gap. Before the start the fact is the name and the explanation is the value:

| Symbol | Name | Value |
|---|---|---|
| `stopwatch` | 2 h 29 min | Until the start |
| `sun.max.fill` or `cloud.rain.fill` | 78°, dry | At the start |
| `cloud.rain.fill` | Rain likely | After 4 PM |

Without a forecast use `facts`: "3.4 mi" is the name, "Lap length" the value.

- The whole card is one button that opens the race.

**What matters now.** One card that belongs to the race card you see, and fades over when you swipe. Live: the newest of `updates`, title and detail. Before the start: `headline` and `summary` of the weather. Leave the card out when there is nothing, and when results are hidden and the race is live.

**Today by the hour.** One card without a title. A row of 44 per race: the colored bar (`timeline-bar-…`), the name in `.headline` right of it, and "Ends 10:30" at the right edge of the card. When there is no room right of the bar, the name goes above it. A race that began earlier runs off the left edge of the card. One line in `Ink` for now, with "Now" under it, and hours in `.subheadline`. Tapping a row slides to that race card. Leave the card out with only one race today.

**Coming up.** Section title with "See Schedule". One card per day, the next two days with races: "Next Sunday" and "July 5", the tracks side by side, then one `ListRow` per race with a small helmet.

**Worth reading.** Section title with "All News". One card per story, 342 x 318: the headline (`.title3.weight(.semibold)`, at most 2 lines), "ESPN, yesterday", and the track. Four cards at most, the lead story first.

**Edit Home.** A gray capsule at the end. Opens a sheet with the five sections to drag and remove, and the series switches. Save the order. The race cards cannot be removed.

**Scrolling.** The title fades to a small one in the middle, as on the other tabs. The live bar comes in after 330.

**On a day without races** the first card is the next race, with its day in the chip ("SUNDAY"). "What you missed" comes under it, as one card with `ListRow`s that end in "See Result" in red.

**Done when**

- The last card of every row that swipes lines up with the cards under it.
- At the top there is no live bar and the tab bar stays full size. After the cards there is one, and tapping it opens the right race.
- Quiet day, one race, three races, hidden results and the largest text all look finished.
