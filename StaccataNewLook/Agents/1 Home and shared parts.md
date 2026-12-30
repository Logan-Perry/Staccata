# Agent 1: Home and the shared parts

**This one runs alone and first.** Everyone else builds on it.

Pictures: `Screens/1 Home`. Your files: `Staccata/Design`, `Staccata/Colors.xcassets`, `Staccata/Features/Today`, `Staccata/Features/Live/LiveBar.swift`, `Staccata/App/AppShell.swift`.

## Part 1: the shared parts

1. Change the colors in the README table and add `PageFill` and `CardFill`. The other screens will change color at once. That is expected.
2. Make one card for the whole app from "The card" in the README, with an option for the mountains. Change `cardBackground` and `panelCard` to it, so there are not two kinds.
3. Make shared parts for: the page top with mountains, the big name with a number at its right, three small columns (Rain, Track, Tires), a row with a time and a track, the two buttons side by side, and the word tabs. Look in `Design` first and change what is there before you write something new.
4. Copy `Assets/Images` into `Staccata/StaccataDesign.xcassets/Images`.
5. Write `CLAUDE.md` in the main folder of the project. Short: how to build and test, "read `StaccataNewLook/README.md` first", the twelve rules, and a list of the shared parts with one line each.

## Part 2: Home

From top to bottom:

1. Day name, your helmet at the right, and a chip for each race today. A tap on a chip or a sideways swipe changes the race.
2. The track on the mountains with the first three cars on it, the name, the lap or time, and the first three names. No card around any of this. Before the start there are two buttons in place of the names.
3. Card: what matters now, with its bars, the three small columns and two buttons.
4. Card: Also today. The time is big, the track is at the right.
5. Card with mountains: Next Sunday, with three races to choose from. The chosen one has a `CardFill` block with radius 20.
6. Card: Worth reading, with the brake disc.

Keep everything that works today: Edit Home still changes the order and hides parts, results stay hidden when that is on, and the live bar appears when you scroll.

## Done when

- [ ] My own simulator pictures, light and dark, match `Screens/1 Home` side by side.
- [ ] All five kinds of Home work: a lap race live, a timed race live, later today, NASCAR, and no race today.
- [ ] It works on the smallest iPhone the app supports, and with the largest text nothing is cut off or overlaps.
- [ ] VoiceOver reads each card in a sensible order, and Reduce Motion replaces movement with a fade.
- [ ] The app builds without new warnings, and all tests pass.
