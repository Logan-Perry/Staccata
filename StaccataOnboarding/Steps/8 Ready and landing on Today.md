# Step 8: onboarding, Ready and landing on Today

Pictures: `Screens/8 Ready`. The page it lands on is our normal Today.

## Ready

It ends on something they made, not on a form.

- **You're on the grid**, and one line about their first race. The first one in their order that is live, otherwise the next one:
  - "Austria is live right now."
  - "Your first race is The Glen at 12:10 PM."
  - "Your first race is Mid-Ohio, next Sunday."
  - "Your first race is São Paulo, on July 12."
- With Pro, one more sentence: "Pro is on, free until July 5." Seven days from the app's `now`.
- Button: **See Today's Races**. Under it: "You can change all of this in your profile".

Their helmet shrinks to a quarter, flies to the start line in 0.8 seconds, and draws the track of that race by driving on it, 3.2 seconds. Then it keeps driving, 9 seconds a lap. It looks where it is going, with the turning pictures from step 6.

## Landing on Today

A tap on the button sets `hasStarted`, and the onboarding fades out over the real Today in 0.45 seconds. The helmet does not fade. It flies from the track to its place in the profile button at the top right, 1.05 seconds, turning around once, and settles with a small bounce. That is also how people learn where their profile is.

The loading animation does not play here.

**Reduce Motion:** the helmet stands on the start line of the complete track. Then a normal fade, no flight.

**Done when**

- The last frame of the flight is exactly on the profile button. No jump when the real one takes over.
- The race in the sentence is the first card on Today.
- Closing and opening the app now goes straight to Today with the animation from step 4.
- VoiceOver lands on the title of Today.
