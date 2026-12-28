Build the testing reset, NASCAR, the series order, the two loading animations and the new onboarding. Everything you need is in the `StaccataOnboarding` folder next to the project.

Before you change anything:

1. If something is not committed yet, commit it, so we can always go back.
2. Read `StaccataOnboarding/README.md` completely.
3. Read the code you are about to change. Reuse what is there. Do not write a second version of something we already have.

Then work through `StaccataOnboarding/Steps` in order, 1 to 10. **Do one step, then stop.** Do not start the next one, and do not prepare it, until I say OK. For each step:

- Read its file and look at its pictures in `Screens`, light and dark.
- Tell me your plan in a few lines.
- Build it, run it, and compare your own screenshots with the pictures. Fix what is different before you show me.
- Go through "Done when" one line at a time and tell me what passes and what does not.
- Commit, send me screenshots in light and dark, and wait for my OK.

The steps:

1. A reset button for testing
2. NASCAR, as our sixth series
3. The order of my series
4. The loading animation into Today, for every normal launch
5. Onboarding: Welcome and Series
6. Onboarding: painting the helmet
7. Onboarding: alerts and Pro
8. Onboarding: Ready, and landing on Today
9. The loading animation for the very first open
10. The whole run, and proof that the reset is not in the final app

What matters most to me:

- **The reset button comes first, because I need it to test everything after it.** It is called Start Over, it is at the very bottom of Profile, and it puts the app back to factory settings: everything I chose is gone and the onboarding starts again from the first frame.
- **The reset button is only for testing. It must never be in the final version.** Not hidden, not switched off: not in the app at all. Put all of it inside `#if DEBUG`. In step 10, build Release, search the built app for it, and show me that nothing is found.
- **Alerts are the most important step of the onboarding,** because Apple shows that popup only once. It may only appear after I tap Turn On Alerts. "Not Now" and "Skip" must never use it up.
- The onboarding must not feel like a paid app. Skip is always easy to find, also on the Pro page.
- The animations have to be smooth on my iPhone. If something heavy runs at launch, move it until after the animation.
- **NASCAR comes before the onboarding,** so everything after it is built for six series. Its races, results and tracks are in `StaccataOnboarding/NASCAR`. Do not make up data: what is missing there stays out of the app.
- Support the largest text, VoiceOver, Reduce Motion and Increase Contrast in every step, not at the end.
- No pulsing dots, nothing faded because it has not started yet, red text only for things I can tap. Screenshots only, no videos.

If Xcode needs me to sign in or click something, stop and tell me exactly what to click.

Start with step 1, and stop after it.
