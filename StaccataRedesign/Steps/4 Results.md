# Step 4: Results

Pictures: `Screens/4 Results`. Measurements: `4-…`.

## The tab

The levels, from top to bottom: **"Results"** as the page title, the segments **Races** and **Standings**, then **"June"** as a section title. Nothing else is bold up there.

**Races.** One card per race: name in `.title3.weight(.semibold)`, series and date under it in `.subheadline`, the track at the right (136 wide), and the first three as `ListRow`s with "Winner" or the gap. Month titles between them.

**Hidden results.** The eye button stays at the top right. A hidden card has no rows, only "Result hidden" and "Show" in `Ink`. The card reveals in place, with the rows sliding in as they do now.

**Standings.** The series is chosen with a menu button at the top right, next to the title: "Formula 1" with `chevron.up.chevron.down`, and a checkmark in the menu. No second row of buttons.

- A card with "Antonelli leads by 41", one line, and the helmet of the series. The line is "That is more than a win is worth." when the lead is more than the points for a win (25 in Formula 1, 50 in IndyCar), otherwise "One win could change that."
- One card with every driver, as `ListRow`s with a second line: points at the right, "41 behind" under it. The bars go away.

## A result (`ResultView`), half open at 500

A `PanelPage` with one helmet in the scene, 358 wide, its top at 208. It is `helmet-body-…` in the series color with `helmet-stripe-white` on top: Formula 1 red, WEC blue, IMSA green, IndyCar purple, GT World Challenge gold. One helmet, also for cars with more drivers. `WinnerHelmet` and its pictures with two or three helmets can go when nothing uses them.

**Header:** the winner's name and the gap to second ("6.3s", "ahead"), and `winLine`.

1. **Segments:** Leaderboard, Story.
2. **Leaderboard:** three rows with a second line: team and "started 1st", the winning time or gap, and the points. Then "All 22 drivers", which opens the rest and who did not finish.
3. **How he won:** one `PanelCard` with `reasons`. The title is "How they won" with more than one driver.
4. **At a glance:** `facts` as small cards, with the value in `.title2.bold()` because some are long.
5. **Points after Monaco:** three rows.
6. **Story** is a plain list of `story`: title, lap at the right, detail under it.

Every race has the same page with as much as Monaco has. Leave a part out only when its data is missing.

A hidden result opens with the helmet covered in gray and one button, "Show the Result".

**Done when**

- There are never two bold titles right under each other.
- All seven races look complete.
- The menu, the segments and the eye button keep their state when you leave the tab and come back.
