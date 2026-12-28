# Step 6: onboarding, painting the helmet

Pictures: `Screens/6 Helmet`.

The helmet begins as bare gray primer. People paint it themselves, so it feels like theirs.

## Helmet

- **Paint your helmet** / "It's your picture all over the app."
- The seven colors we have in `HelmetColor`, as dots.
- Button: "Pick a Color" (off), then **Next**. Under it: **Surprise Me**, a color other than the one it has.
- Until a stripe is chosen, the stripe has the color of the helmet.

## Stripe

- **Now the stripe** / "Turn it with your finger to see every side."
- Button: **Keep It Plain**, then **That's Mine**. Under it: Surprise Me, never the color of the helmet.

## The helmet that turns

`Assets/HelmetTurn` has 48 pictures, one for every 7.5 degrees, about 1 MB together. Picture 0 is the same view as our `helmet-body` pictures. Each file is 1024 x 1024 and holds four parts of 512 x 512:

| Top left | Top right | Bottom left | Bottom right |
|---|---|---|---|
| Light that has no color: visor, shine | Light on the helmet | Light on the stripe | Transparency |

**These are numbers, not colors.** Read the raw bytes. If the system converts their color space, everything comes out wrong. `Swift/HelmetPaint.metal` has the formula and the seven colors in linear light.

- It is shown 324 x 324, with its corner at 39, 180. A drag of one point turns it 0.83 degrees. It keeps rolling a little and stops by itself.
- A new color washes over it from the top left to the bottom right in 0.62 seconds, and it turns around once.
- Load the pictures off the main thread, and keep only the ones near the current side in memory.
- When it stands still at the front, show our normal large pictures. They are sharper.
- If the pictures cannot be loaded, use our normal ones and leave out the turning.

## Reveal

The peak of the whole onboarding, so give it room. The panel slides away and the scene goes dark in 0.6 seconds.

| Seconds | |
|---|---|
| 0.3 to 1.5 | Only a tenth of the light. A narrow beam goes over the helmet from left to right |
| 1.35 to 1.7 | The lights come on, and the helmet turns around once. A firm tap |
| 1.5 | **Looks fast.**, white, `.largeTitle` and bold, in the middle |
| 1.6 | "Red with a white stripe, painted by you." With one color: "Red all over, painted by you." |

A white button: **Continue**. It works from the first moment, so nobody has to wait.

**Reduce Motion:** no turning, no beam, no wash. Colors fade, and the words are there at once.

**Done when**

- Every color looks the same on the turning helmet as on our normal pictures. Put them next to each other.
- Turning it is smooth on a real iPhone, and memory does not keep growing.
- The helmet I made is in Profile, on Today and in the widgets afterwards.
- VoiceOver: the colors have names, and the helmet says "Your helmet, red with a white stripe".
