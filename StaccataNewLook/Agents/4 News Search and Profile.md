# Agent 4: News, article, Search, Profile, Edit Home and Pro

Start after agent 1 is merged. Pictures: `Screens/4 News Search and Profile`. Your files: `Staccata/Features/News`, `Staccata/Features/Search`, `Staccata/Features/Settings`.

1. **News:** series chips, one big story card with the brake disc, then a card for each group of stories.
2. **An article:** the picture on top, then the text directly on the page. An article never has cards around its text.
3. **Search:** recent searches and the series in cards. "Nothing found" is directly on the page.
4. **Profile:** your helmet, then your name, then "Following 6 series", centered. Below it one card with the sliding Helmet and Stripe control and the seven colors. You can tap a side or drag it. Then the other cards. The Pro card has the mountains.
5. **Edit Home:** sections and series in two cards, with thin lines between the rows because you drag them.
6. **Staccata Pro:** the track, three things Pro adds in a card, and the two prices. Keep Restore Purchases, Terms and Privacy.
7. The testing section stays at the bottom of Profile, in `#if DEBUG`.

## Done when

- [ ] My own simulator pictures, light and dark, match `Screens/4 News Search and Profile` side by side.
- [ ] Painting works by tap and by drag, and Start Over still works in a Debug build.
- [ ] It works on the smallest iPhone the app supports, and with the largest text nothing is cut off or overlaps.
- [ ] VoiceOver reads each card in a sensible order, and Reduce Motion replaces movement with a fade.
- [ ] The app builds without new warnings, and all tests pass.
