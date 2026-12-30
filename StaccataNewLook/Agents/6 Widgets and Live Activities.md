# Agent 6: widgets and Live Activities

Start after agent 1 is merged. Pictures: `Screens/6 Widgets and Live Activities`. Your files: `StaccataWidgets`. Change `Staccata/Data/WidgetState.swift` or the Live Activity files in `Features/Live` only if you must.

1. Every widget has one big thing, one big name and one small line. Nothing more.
2. **The track fills up as the race goes on.** The part still to come is the same picture in gray. Put the color picture on top with a mask: the track outline drawn as a thick line, about 10.5% of the picture's width, trimmed to how far the race is. The outlines are already in `Staccata/Data/hero-paths.json`.
3. Under a safety car the track is yellow. `hero-austria-yellow` shows how it should look. For the other tracks, make it from the gray picture with a yellow `colorMultiply`, and compare it with that one.
4. Two live races share one Live Activity.
5. With results hidden there are no names until you tap Show. That includes VoiceOver.
6. Clear and tinted icons: everything also works in one color.
7. WidgetKit has a memory limit. Use the small pictures that are already in `WidgetImages.xcassets`, not the big ones from the app.

## Done when

- [ ] My own simulator pictures, light and dark, match `Screens/6 Widgets and Live Activities` side by side.
- [ ] Before the start, live, two races, safety car, finished and hidden all work on the Lock Screen and in the Dynamic Island.
- [ ] It works on the smallest iPhone the app supports, and with the largest text nothing is cut off or overlaps.
- [ ] VoiceOver reads each card in a sensible order, and Reduce Motion replaces movement with a fade.
- [ ] The app builds without new warnings, and all tests pass.
