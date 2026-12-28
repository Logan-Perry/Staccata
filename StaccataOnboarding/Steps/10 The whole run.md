# Step 10: the whole run, and proof that the reset is not in the final app

Nothing new here. This step is for finding what is wrong.

## The whole run

On a real iPhone, with the app deleted first, so the real iOS popup comes once:

1. Go through everything without skipping, and allow alerts.
2. Start Over. Skip at the first chance, and tap Not Now.
3. Start Over. Go back on every step, change every answer, choose Pro.
4. The same again in dark mode, with the largest text, with Reduce Motion, and with VoiceOver.
5. The smallest and the largest iPhone we support.
6. Open the app ten times in a row from the Home Screen, and from a widget.

Write down everything that is not right, fix it, and tell me what it was.

## Proof

**The reset button and everything else for testing must not be in the final version.**

1. Build the Release configuration.
2. Search the built app, the program itself and every file next to it, for: `Start Over`, `TestingSection`, `Only in test builds`, `pretend`, `Test:`. Use `strings` for the program. **Nothing may be found.** If one of these words is in the app for another reason, show me where.
3. Check the Info.plist inside the built Release app: no `UIBackgroundModes`, and `UILaunchScreen` with our color.
4. Run the Release build and show me the bottom of Profile.
5. Make this a script, `Scripts/check-release.sh`, that fails when it finds something. Then we can run it before every upload.

**Done when**

- The run is clean, and you have shown me the output of the script.
- All tests pass, old and new.
- The old `FirstLaunchView` and everything only it used are gone.
