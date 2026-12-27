# Step 3: race pages

Pictures: `Screens/3 Race pages`. Measurements: `3-…`. Both pages are a `PanelPage` with the track in the scene.

## Live (`LiveRaceView`), half open at 520

**Header:** "Austria" and "Lap 32", under them "Austrian Grand Prix" and "of 71". Timed races: "49 min" and "to go". **Buttons:** alerts and share.

In this order:

1. **Segments:** Leaderboard, Updates. The strategy panel goes away. Its tire is in the rows now.
2. **Leaderboard.** `ListRow` with a second line. Three rows, then "All 10 cars" with a chevron, which opens the rest in place.
   - Second line: the team, then the tire letter in a small white square. Leave the tire out when there is none.
   - Right: "Leader" or the gap. Under it what is happening, in plain words:

| Words | When |
|---|---|
| In control | First, and the car behind is not getting closer |
| Under pressure | The car behind is within 1.5 seconds and getting closer |
| Has not stopped yet | No stop yet, while half of the field has |
| Closing in | The gap to the car ahead gets smaller by more than 0.05 a lap |
| Falling back | It gets bigger by more than 0.05 a lap |
| Steady | Everything else |

   Take the first one that fits, from top to bottom. `gap` and `gapChangePerLap` are measured to the leader, so subtract the ones of the car ahead first. Write a test for this.
   - Tapping a row still opens its lap times, as now.
3. **Updates** is a plain list: title in `.headline`, the lap at the right in `.subheadline`, the detail under it.
4. **Watch on Apple TV**, the main button.
5. The card with what matters now, the same as on Today, on `PanelCard`.
6. **Right now:** small cards in a grid of two. A label with a symbol, the value in `.title.bold()`, one line of explanation. The leader's tires ("11 laps old"), the leader's last lap, rain. Only show what is in the data. "Track surface" in the picture is not, so leave it out.

**Free plan:** the same page. The rows are replaced by what `FreePlanCard` shows now, and the "Right now" part is left out.

**Hidden results:** names and gaps blurred, no words about who is closing in, no "what matters now", and one button "Show the order".

## Before the start (`RaceView`), half open at 496

**Header:** "The Glen" and "12:10 PM", under them the full name and "in 2 h 29 min". Further away: "10 AM" and "in 7 days".

1. A card with the weather in words, from `headline` and `summary`. In a week with a sprint and no forecast: "It is a sprint weekend", "There is a short race on Saturday too, and it also gives points." Otherwise nothing.
2. **Remind Me**, the main button. When it is on it turns gray with a checkmark, as now. Add to Calendar goes in the menu of the bell button.
3. **Weather:** 78° in 64 bold with "Sunny at the start" next to it, then one column per hour with the hour, a symbol and the degrees. No curves and no bars. Then small cards for rain and wind.
4. **This weekend:** one row per session, "Done" when it is over. The race last.
5. **The circuit:** small cards from `facts`.
6. **Who to watch**, as rows with a second line, when there is data.
7. **Watch on Peacock** at the end, as a gray button, because "Remind Me" is the main one.

**Done when**

- The cars drive on the same track as on Today, in the right order, light and dark.
- Opening from Today, Schedule, the live bar and Search always closes back to that place.
- The words next to the gaps are right for all cars, and the test passes.
