Paste everything below the line into your Xcode agent.

---

Rebuild the Results tab and the race result page to match the new design. Everything you need is in the `StaccataResults` folder next to the project.

1. Read `StaccataResults/README.md` completely before you change anything. Look at every picture in `StaccataResults/Screens`.
2. Look at how the Today tab does its scroll effect (`HeroDock`, `HeroPlacement`, `TodayBar`, `TodayScroll`). The race page uses the same effect with a helmet. Reuse that code, do not write a second version.
3. Tell me your plan in a few lines, then build it in the order of the README: data, race page, overview, standings. Build and run after each step.

What matters most to me:

- **All seven races have to look as good and be as full as Monaco.** The new `results.json` has real information for every one of them. Do not build Monaco first and leave the rest thin. Open all seven and compare each one with its picture.
- The page is about the person who won. No big car numbers and no "At the flag" chart anywhere.
- The leaderboard shows 1, 2 and 3 and opens to the whole grid.
- Never make up a result, name, time or point. Where the data says `null`, leave that line out and close the space.
- No pulsing, blinking or glowing dots. No cards on these pages. Red text only for things you can tap.
- Keep the reveal. People who hide results must never see a winner early, not in a title, a picture, VoiceOver or the share button.
- Do not change the Today, Schedule, News, Search or live race screens.

When you are done, go through the "Done when" list at the end of the README one line at a time. Tell me which lines pass and which do not, and send screenshots of all seven races in light mode, plus Monaco in dark mode and at the largest text size.
