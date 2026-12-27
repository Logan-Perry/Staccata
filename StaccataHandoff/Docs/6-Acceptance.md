# 6. Acceptance

A screen is done when every line is true.

## Looks right

- [ ] On an iPhone 17 Pro simulator (402 x 874), a screenshot beside the picture in `Screens/Light` and `Screens/Dark` shows the same order, spacing, sizes and colors. Text may differ by a few points in width.
- [ ] Every slice in `Screens/FullLength` and every matching picture in `Screens/States` has been checked the same way.
- [ ] Nothing is cut off on the narrowest supported iPhone (375 pt) or the widest (440 pt).
- [ ] Light and dark both look deliberate. No white edges around pictures, no gray boxes behind circuits.

## Works right

- [ ] Every tappable thing goes where `Docs/4-Screens.md` says. There are no dead rows.
- [ ] Swiping back works on every pushed screen, and each tab remembers its place.
- [ ] The tab bar is visible on every pushed screen. The live bar shows and hides as described.
- [ ] Today, the live bar and the live race always show the same lap and leader.
- [ ] Norris passes Leclerc after a few simulated laps, the rows slide, and the map numbers follow.
- [ ] Hiding results leaves no winner or leader visible anywhere.
- [ ] Turning a series off removes it everywhere.
- [ ] Settings, reminders, saved stories, recent searches and hidden results survive a restart.

## Works for everyone

- [ ] Largest accessibility text size: everything is readable and nothing overlaps.
- [ ] VoiceOver: headings, rows and buttons read clearly, in order.
- [ ] Reduce Motion: cars stand still, nothing springs.
- [ ] Live dots never pulse, blink or glow, in any setting.
- [ ] Reduce Transparency and Increase Contrast: all text stays readable.
- [ ] All hit areas are at least 44 x 44 pt.

## Clean code

- [ ] No warnings from new files. Previews exist for each screen in light and dark, and for its states.
- [ ] No hex colors, sample names or dates inside views, apart from the few fixed colors on Settings and Pro.
- [ ] No `Date()` in app logic.
- [ ] The live race scrolls smoothly on a real iPhone and does not animate when off screen.
- [ ] The old files and image sets listed in `README.md` are gone.

## Final message to Logan

Say what was built, list anything that differs from the pictures and why, and repeat the open points from `README.md`.
