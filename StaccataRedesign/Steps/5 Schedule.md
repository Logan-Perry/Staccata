# Step 5: Schedule

Pictures: `Screens/5 Schedule`. Measurements: `5-…`.

This replaces the day and month views with one list. Commit first, and keep the old files until I have seen the new tab. I liked the day view with the hours, so I may want it back.

**The list.** The page title is the month you are looking at, "June", with a small chevron. It opens the calendar. "Earlier Races" in red text loads what is over. One card per weekend, with month titles between them:

- "This weekend", "Next Sunday" or "July 12" at the left, `.title3.weight(.semibold)`.
- At the right, `.subheadline` with a chevron: "2 at once until 10:30" when races overlap, otherwise the day.
- The tracks of that weekend side by side. With one race its track is centered.
- One `ListRow` per race: small helmet, short name, "Live, lap 32", "Ends 10:30" or "10 AM". Another day than Sunday goes in front: "Mon 3 PM".

Once you scroll, the title becomes a small glass capsule with the track and the date of the weekend at the top. Tapping it opens the calendar too.

**The calendar.** A glass card that drops down from the title, with one month, small dashes in the series colors under days with races, and today in a filled circle. Tapping a day scrolls the list there. Days without races are `InkSecondary`.

**The filter.** The round button at the right. A glass card with the five helmets to turn series on and off, only for this tab. Series that are off are gray and faded, and "Show All Series" brings them back.

**A weekend**, half open at 500. A `PanelPage` with all of its tracks in the scene. **Header:** "Sunday", "3 races", "June 28", "2 on now".

1. **Segments:** the days with sessions.
2. The sessions of that day as `ListRow`s with a second line. Tapping one opens the race.
3. **By the hour:** the same card as on Today, for that day.

**Done when**

- Scrolling the whole season is smooth.
- "At once" is right for every weekend. Write a test for the overlap, with a race that runs past midnight.
- Tapping the Schedule tab again goes back to this weekend.
