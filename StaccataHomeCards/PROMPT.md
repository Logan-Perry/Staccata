Paste everything below the line into your Xcode agent.

---

Rebuild the Today tab with cards to match the new design. Everything you need is in the `StaccataHomeCards` folder next to the project.

1. My earlier work is not committed yet. Commit everything that is in the project now, before you change anything, so we can always go back.
2. Read `StaccataHomeCards/README.md` completely. Look at every picture in `StaccataHomeCards/Screens`.
3. Read the files in `Features/Today`, and `HeroDock`, `DockBar`, `PositionBall`, `SharedRows`, `TimelineBar` and `Theme`. Reuse those parts. Do not write a second version of something we already have.
4. Tell me your plan in a few lines, then build it in this order: the shared row, the race cards, the timeline card, coming up, worth reading, and last the small bar and cleaning up. Build and run after each step.

This replaces the old home screen from `StaccataHome`. Where the two disagree, the new README wins.

What matters most to me:

- Hierarchy the way Apple does it. The leaderboard is a normal iOS list: every row the same height, the same number size and the same text weight, everything lined up, and the lines start at the names. Do not make the leader bigger.
- Use one row view for the leaderboard, the countdown and weather, coming up, and what you missed.
- Swiping between races has to feel smooth and always stop at a card. Tapping a race on the timeline slides to its card.
- Only Apple text styles. Red text only for things you can tap.
- No pulsing dots, no live dots, and nothing faded because it has not started yet.
- People who hide results must never see who is leading, not in the cards, the small bar, the news or VoiceOver.
- Do not change the data files or any words that are not in the README.
- Results, News, stories, Schedule, Search, Settings and the live race page must look and move exactly as they do now, even though they share code with this screen.

When you are done, go through the "Done when" list at the end of the README one line at a time. Tell me which lines pass and which do not, and send me screenshots, no videos: the top, all three race cards, and the page scrolled to the middle and the end, in light and dark mode. Also one of a day without races, one with results hidden and one with the largest text.
