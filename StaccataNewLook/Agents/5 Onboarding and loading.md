# Agent 5: onboarding and the loading animations

Start after agent 1 is merged. Pictures: `Screens/5 Onboarding and loading`. Your files: `Staccata/Features/Onboarding`, `Staccata/Features/Opening`.

The onboarding from `StaccataOnboarding` is already in the app and its logic is right. **Keep the logic, the order of the steps and the 3D helmet. Change the look and the movement.** Every exact time and curve is in `Reference/Onboarding prototype source.html`.

1. **Welcome:** the track draws itself on the mountains. The words and Get Started are in a card at the bottom.
2. **Series:** six cards with helmets. They are gray until you pick them, then the color fades in and a number shows the order. Follow All fills them one after the other.
3. **Helmet and Stripe:** the same sliding control as in Profile. Dragging it to Stripe goes to the next step, back goes back.
4. **Reveal:** the helmet turns slowly, "Looks fast."
5. **Alerts:** the five start lights go out, then a sample alert drops in. **The popup from Apple may only appear after a tap on Turn On Alerts.** Not Now and Skip never use it up.
6. **Pro:** your helmet drives in third place on the track. Skip is at the top right and Continue Free below the button. It must never feel like a paid app.
7. **Ready:** the helmet drives onto the track of your first race. A tap on See Today's Races leads into Home, and the track does not move while Home appears around it.
8. **Every normal opening:** the brake pad grows into Home, its three slots become the first three names, and the track draws itself. See the frame by frame picture.
9. **The first opening ever:** the logo stays in one piece. See the frame by frame picture.

Heavy work at launch waits until the animation is over.

## Done when

- [ ] My own simulator pictures, light and dark, match `Screens/5 Onboarding and loading` side by side.
- [ ] I ran all of it five times with Start Over: once with everything picked, once with one series, once with Skip everywhere, once with alerts denied, and once with Reduce Motion.
- [ ] It works on the smallest iPhone the app supports, and with the largest text nothing is cut off or overlaps.
- [ ] VoiceOver reads each card in a sensible order, and Reduce Motion replaces movement with a fade.
- [ ] The app builds without new warnings, and all tests pass.
