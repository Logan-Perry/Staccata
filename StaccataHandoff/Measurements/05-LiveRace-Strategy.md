# 05-LiveRace-Strategy: exact measurements

Light appearance, 402 pt wide canvas, scroll position 0. Origin is the top left of the screen, and y keeps counting past 874 for content you scroll to. Text sizes are size/line height. Indented rows sit inside the row above. The tab bar, status bar, home indicator, keyboard, progress ticks and moving car dots are left out.

| Element | Content | x | y | w | h | Style |
|---|---|--:|--:|--:|--:|---|
| · image | circuit-austria | -9 | 166 | 420 | 313 |  |
| · shape |  | 20 | 120 | 59 | 26 | fill SeriesF1/BrandRed, radius 13px |
| · · shape |  | 29 | 129.5 | 7 | 7 | fill Card/white, radius 7px |
| · · text | Live | 42 | 125 | 26 | 16 | 13/18 semibold, white |
| · text | Formula 1 | 88 | 123 | 70 | 19 | 15/20 medium, InkSecondary |
| · text | Austrian Grand Prix | 20 | 154 | 306 | 41 | 34/41 bold, Ink |
| · text | Red Bull Ring, Spielberg | 20 | 197 | 181 | 20 | 17/22 regular, InkSecondary |
| · text | Lap | 20 | 453 | 33 | 20 | 17/22 semibold, Ink |
| · text | 32 | 53 | 453 | 21 | 20 | 17/22 semibold, Ink |
| · text | of 71 | 74 | 453 | 45.5 | 20 | 17/22 semibold, Ink |
| · text | 39 to go | 323.5 | 454 | 58.5 | 19 | 15/20 medium, InkSecondary |
| · button |  | 16 | 522 | 370 | 56 | fill Card/white, radius 28px, card shadow |
| · · icon |  | 34 | 538.5 | 23 | 23 | color Ink |
| · · text | Watch on Apple TV | 69 | 540 | 151.5 | 20 | 17/22 semibold, Ink |
| · · icon |  | 360 | 543 | 8 | 14 | color Ink |
| · shape |  | 16 | 596 | 370 | 44 | fill SurfaceFill, radius 22px |
| · · tap area |  | 19 | 599 | 121.5 | 38 | radius 19px |
| · · · text | Order | 59.5 | 608 | 40 | 19 | 15/20 medium, Ink |
| · · button |  | 140.5 | 599 | 121.5 | 38 | fill Card/white, radius 19px |
| · · · text | Strategy | 170.5 | 608 | 61 | 19 | 15/20 semibold, Ink |
| · · tap area |  | 261.5 | 599 | 121.5 | 38 | radius 19px |
| · · · text | Updates | 293 | 608 | 58.5 | 19 | 15/20 medium, Ink |
| · text | Tyre stints | 20 | 663.5 | 99 | 24 | 20/25 bold, Ink |
| · shape |  | 177.5 | 670 | 12 | 12 | fill SeriesGTWC/TyreMedium, radius 6px |
| · text | M is medium | 196.5 | 666 | 89 | 19 | 15/20 medium, InkSecondary |
| · shape |  | 301.5 | 670 | 12 | 12 | fill TyreHard, radius 6px |
| · text | H is hard | 320.5 | 666 | 61.5 | 19 | 15/20 medium, InkSecondary |
| · shape |  | 16 | 706 | 370 | 492 | fill Card/white, radius 28px, card shadow |
| · · text | Russell | 34 | 728 | 51 | 19 | 15/20 semibold, Ink |
| · · shape |  | 130 | 726 | 238 | 24 | fill SurfaceFill, radius 12px |
| · · · shape |  | 130 | 726 | 70.5 | 24 | fill SeriesGTWC/TyreMedium |
| · · · · text | M | 139 | 730 | 12 | 16 | 13/24 bold, OnGold |
| · · · · text | 21 | 177 | 730 | 16.5 | 16 | 13/24 bold, OnGold |
| · · · shape |  | 202.5 | 726 | 37 | 24 | fill TyreHard |
| · · · · text | H | 209.5 | 730 | 9.5 | 16 | 13/24 bold, OnGold |
| · · text | Antonelli | 34 | 772 | 62.5 | 19 | 15/20 semibold, Ink |
| · · shape |  | 130 | 770 | 238 | 24 | fill SurfaceFill, radius 12px |
| · · · shape |  | 130 | 770 | 77 | 24 | fill SeriesGTWC/TyreMedium |
| · · · · text | M | 139 | 774 | 12 | 16 | 13/24 bold, OnGold |
| · · · · text | 23 | 183.5 | 774 | 16.5 | 16 | 13/24 bold, OnGold |
| · · · shape |  | 209 | 770 | 30 | 24 | fill TyreHard |
| · · · · text | H | 216 | 774 | 9.5 | 16 | 13/24 bold, OnGold |
| · · text | Hamilton | 34 | 816 | 63 | 19 | 15/20 semibold, Ink |
| · · shape |  | 130 | 814 | 238 | 24 | fill SurfaceFill, radius 12px |
| · · · shape |  | 130 | 814 | 87 | 24 | fill SeriesGTWC/TyreMedium |
| · · · · text | M | 139 | 818 | 12 | 16 | 13/24 bold, OnGold |
| · · · · text | 26 | 193.5 | 818 | 16.5 | 16 | 13/24 bold, OnGold |
| · · · shape |  | 219 | 814 | 20 | 24 | fill TyreHard |
| · · · · text | H | 226 | 818 | 9.5 | 16 | 13/24 bold, OnGold |
| · · text | Verstappen | 34 | 860 | 82 | 19 | 15/20 semibold, Ink |
| · · shape |  | 130 | 858 | 238 | 24 | fill SurfaceFill, radius 12px |
| · · · shape |  | 130 | 858 | 107.5 | 24 | fill TyreHard |
| · · · · text | H | 139 | 862 | 9.5 | 16 | 13/24 bold, OnGold |
| · · text | Leclerc | 34 | 904 | 52 | 19 | 15/20 semibold, Ink |
| · · shape |  | 130 | 902 | 238 | 24 | fill SurfaceFill, radius 12px |
| · · · shape |  | 130 | 902 | 64 | 24 | fill SeriesGTWC/TyreMedium |
| · · · · text | M | 139 | 906 | 12 | 16 | 13/24 bold, OnGold |
| · · · · text | 19 | 170 | 906 | 16.5 | 16 | 13/24 bold, OnGold |
| · · · shape |  | 196 | 902 | 43.5 | 24 | fill TyreHard |
| · · · · text | H | 203 | 906 | 9.5 | 16 | 13/24 bold, OnGold |
| · · text | Norris | 34 | 948 | 43.5 | 19 | 15/20 semibold, Ink |
| · · shape |  | 130 | 946 | 238 | 24 | fill SurfaceFill, radius 12px |
| · · · shape |  | 130 | 946 | 84 | 24 | fill SeriesGTWC/TyreMedium |
| · · · · text | M | 139 | 950 | 12 | 16 | 13/24 bold, OnGold |
| · · · · text | 25 | 190 | 950 | 16.5 | 16 | 13/24 bold, OnGold |
| · · · shape |  | 216 | 946 | 23.5 | 24 | fill TyreHard |
| · · · · text | H | 223 | 950 | 9.5 | 16 | 13/24 bold, OnGold |
| · · text | Piastri | 34 | 992 | 44.5 | 19 | 15/20 semibold, Ink |
| · · shape |  | 130 | 990 | 238 | 24 | fill SurfaceFill, radius 12px |
| · · · shape |  | 130 | 990 | 74 | 24 | fill SeriesGTWC/TyreMedium |
| · · · · text | M | 139 | 994 | 12 | 16 | 13/24 bold, OnGold |
| · · · · text | 22 | 180 | 994 | 16.5 | 16 | 13/24 bold, OnGold |
| · · · shape |  | 206 | 990 | 33.5 | 24 | fill TyreHard |
| · · · · text | H | 213 | 994 | 9.5 | 16 | 13/24 bold, OnGold |
| · · text | Hadjar | 34 | 1036 | 46.5 | 19 | 15/20 semibold, Ink |
| · · shape |  | 130 | 1034 | 238 | 24 | fill SurfaceFill, radius 12px |
| · · · shape |  | 130 | 1034 | 60.5 | 24 | fill SeriesGTWC/TyreMedium |
| · · · · text | M | 139 | 1038 | 12 | 16 | 13/24 bold, OnGold |
| · · · · text | 18 | 167 | 1038 | 16.5 | 16 | 13/24 bold, OnGold |
| · · · shape |  | 192.5 | 1034 | 47 | 24 | fill TyreHard |
| · · · · text | H | 199.5 | 1038 | 9.5 | 16 | 13/24 bold, OnGold |
| · · text | Lawson | 34 | 1080 | 55 | 19 | 15/20 semibold, Ink |
| · · shape |  | 130 | 1078 | 238 | 24 | fill SurfaceFill, radius 12px |
| · · · shape |  | 130 | 1078 | 107.5 | 24 | fill TyreHard |
| · · · · text | H | 139 | 1082 | 9.5 | 16 | 13/24 bold, OnGold |
| · · text | Gasly | 34 | 1124 | 40 | 19 | 15/20 semibold, Ink |
| · · shape |  | 130 | 1122 | 238 | 24 | fill SurfaceFill, radius 12px |
| · · · shape |  | 130 | 1122 | 67 | 24 | fill SeriesGTWC/TyreMedium |
| · · · · text | M | 139 | 1126 | 12 | 16 | 13/24 bold, OnGold |
| · · · · text | 20 | 173.5 | 1126 | 16.5 | 16 | 13/24 bold, OnGold |
| · · · shape |  | 199 | 1122 | 40 | 24 | fill TyreHard |
| · · · · text | H | 206 | 1126 | 9.5 | 16 | 13/24 bold, OnGold |
| · · text | The number is the lap each driver stopped on. | 34 | 1167 | 278 | 16 | 13/18 regular, InkSecondary |
| · gradient |  | 0 | 0 | 402 | 62 |  |
| · glass | Back to Today | 16 | 60 | 44 | 44 | radius 22px |
| · · icon |  | 27.5 | 71.5 | 21 | 21 | color Ink |
| · glass |  | 294 | 60 | 92 | 44 | radius 22px |
| · · tap area | Alert me about this race | 296 | 60 | 44 | 44 |  |
| · · · icon |  | 307.5 | 71.5 | 21 | 21 | color Ink |
| · · tap area | Share this race | 340 | 60 | 44 | 44 |  |
| · · · icon |  | 351.5 | 71.5 | 21 | 21 | color Ink |
| · gradient |  | 0 | 778 | 402 | 96 |  |
