Paste everything below the line into your Xcode agent.

---

Rebuild the News tab and the story page to match the new design. Everything you need is in the `StaccataNews` folder next to the project.

1. Read `StaccataNews/README.md` completely before you change anything. Look at every picture in `StaccataNews/Screens`.
2. Look at how the race result page is built (`ResultView`, `DockBar`, `HeroDock`, `HeroPlacement`, `PositionBall`). The story page uses the same scroll effect with a track. Reuse those parts, do not write a second version.
3. Tell me your plan in a few lines, then build it in the order of the README: data, News, story page. Build and run after each step.

What matters most to me:

- The row of helmets is the star of this screen. It has to feel smooth. The helmets shrink into the glass bar as I scroll, with no jumps, and they work as buttons the whole way.
- Tapping a helmet shows that series and its own big track. Tapping it again shows everything.
- No cards, no pulsing dots, and no picture of the glowing brake on these screens.
- Red text only for things you can tap inside the app.
- People who hide results must never see a winner here, not in a headline, a picture or VoiceOver. Tell them how many stories are hidden instead of hiding them silently.
- Do not write or change any news. Use the headlines and links in `news.json` as they are.
- Do not change the Today, Schedule, Results, Search, Settings or live race screens.

When you are done, go through the "Done when" list at the end of the README one line at a time. Tell me which lines pass and which do not, and send screenshots of News at the top, scrolled, and with each of the five series chosen, plus the story page, in light and dark mode.
