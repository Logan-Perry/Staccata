# Agent 2: the race pages

Start after agent 1 is merged. Pictures: `Screens/2 Race pages`. Your files: `Staccata/Features/Race` and `Staccata/Features/Live`, except `LiveBar.swift` and the Live Activity files.

1. The page is one scroll. The panel you pull up over the track is gone from these pages. Do not delete `PanelPage.swift`, other pages may still use it.
2. The track stands on the mountains with the cars on it, then the race name in 17, then the big lap or time, then the bar of how far the race is.
3. Live race: the word tabs Order, Updates and Right now, and one card for each part below them.
4. Later today and next week: one main button, Remind Me, then cards for the story, the weather, the track and the sessions.
5. The watch button stays at the bottom of the screen on every race page.
6. On the free plan, what is locked today stays locked. Keep the same words.

Keep: the driver detail you get from a tap on a row, the calendar editor, the haptics on the track, sharing and reminders.

## Done when

- [ ] My own simulator pictures, light and dark, match `Screens/2 Race pages` side by side.
- [ ] A lap race, a timed race, later today, NASCAR and next week all work, and a live race still updates.
- [ ] It works on the smallest iPhone the app supports, and with the largest text nothing is cut off or overlaps.
- [ ] VoiceOver reads each card in a sensible order, and Reduce Motion replaces movement with a fade.
- [ ] The app builds without new warnings, and all tests pass.
