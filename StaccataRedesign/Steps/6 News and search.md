# Step 6: News, stories and Search

Pictures: `Screens/6 News and search`. Measurements: `6-…`.

**News.** The page title with `ProfileButton`. Under it a row of capsules: All, Formula 1, WEC, GT World, IMSA, IndyCar. 44 high, the chosen one is `MainButton` with `OnMainButton` text, the others are `SurfaceFill`. They scroll sideways and end 16 from the right edge. This replaces the row of helmets, so `NewsShelf` and `ShelfDock` can go.

One card per story, never a list of rows:

- **Our own story** first and bigger: the chip GUIDE and "Austria", "3 min read" at the right, the headline in `.title.bold()`, and the track with its numbered corners.
- **Others:** the chip with the series, the place, and "Yesterday" at the right. The headline in `.title3.weight(.semibold)`. At the bottom left the source with `arrow.up.right`. At the bottom right the track, or the helmet of the series when there is no track.
- Day titles between them once they are older than yesterday.
- Stories that give away a hidden result stay out, with the same card as now to show them.

**A story** (`ArticleView`), half open at 520. A `PanelPage` with the track and the numbered corners in the scene. The marks in the data belong to the `circuit-…` picture. For the upright picture take the point of the circuit path that is closest to the mark, and use the point with the same index in the hero path. **Header:** the headline in `.title.bold()` and the byline, no number. **Buttons:** save and share. The intro is `.title3.weight(.semibold)`, the text `.body` with more line spacing. Saved stories are kept, because the profile lists them.

**Search.** Same parts as now in the new look: recent searches as rows, series as cards with a helmet (body in the series color, white stripe), circuits as small cards that scroll sideways.

**Done when**

- Every story is a card, and each one says where it opens.
- The corners sit on the right place on the upright Austria track.
