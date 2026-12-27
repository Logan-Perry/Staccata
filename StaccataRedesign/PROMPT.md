Paste everything below the line into your Xcode agent.

---

Rebuild the look of the whole app to match the new design. Everything you need is in the `StaccataRedesign` folder next to the project. It replaces `StaccataHomeCards`, which we never built, so ignore that one.

Before you change anything:

1. My earlier work is not committed yet. Commit everything that is in the project now, so we can always go back.
2. Read `StaccataRedesign/README.md` completely.
3. Read the code in `App`, `Design`, and the feature you are about to change. Reuse what is there. Do not write a second version of something we already have.

Then work through `StaccataRedesign/Steps` in order, 1 to 7, one step at a time. For each step:

- Read its file, look at every picture for that step in `Screens`, light and dark, and use `Measurements` for exact places and sizes.
- Tell me your plan in a few lines.
- Build it, run it, and compare your own screenshots with the pictures. Fix what is different before you show me.
- Go through "Done when" one line at a time and tell me what passes and what does not.
- Commit, send me screenshots in light and dark, and wait for my OK before the next step.

What matters most to me:

- Hierarchy the way Apple does it. One title per level, only Apple text styles, and never two bold titles right under each other.
- Leaderboards are normal iOS lists. Every row is identical, and the first place is not bigger.
- Dark cards are one flat color. No gradients, no glow, no lighter edges.
- Every live race can be seen and opened from every tab. The tab bar only gets small when the live bar is there to fill the middle.
- When you swipe to the last card in a row, it lines up with the right edge of the cards under it.
- The panel has to feel like a normal iOS scroll: it follows the finger, stops cleanly, and the swipe from the left edge still goes back.
- Red text only for things you can tap. No pulsing dots, and nothing faded because it has not started yet.
- People who hide results must never see who is leading or who won, also not in VoiceOver.
- Do not change the data files, and do not make up data. If something in a picture is not in our data, leave it out and tell me.
- Support the largest text, VoiceOver, Reduce Motion and Increase Contrast in every step, not at the end.
- Screenshots only, no videos.

Start with step 1.
