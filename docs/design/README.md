# UI mockup

Open [ui-mockup.html](ui-mockup.html) in a browser. It covers the main menu, vehicle and terrain selection, shop, settings, pause, results, and the loading and error states, in Persian and English.

The driving screen runs a small demo so the HUD can be reviewed. It is not the game physics: the vehicle follows the ground line and cannot jump or roll over. Hold the pedals or the left and right arrow keys to drive. Prices, stats, upgrade effects, and nitro duration are sample values and remain [open decisions](../spec.md#open-implementation-decisions). Changes made in the mockup are not saved.

The bar below the phone is for review only. Link directly to a screen with a hash, such as `ui-mockup.html#shop/paint/en`.

Artwork is original SVG. The [Lalezar](https://fonts.google.com/specimen/Lalezar) and [Vazirmatn](https://fonts.google.com/specimen/Vazirmatn) fonts use the SIL Open Font License and load from Google Fonts, with system fonts as the offline fallback.

The buggy keeps the wheel, wheelbase, cage, and body proportions of `LightweightBuggy` in `lib/game`. Spacing uses 4, 8, 12, and 16 px steps. Descriptions and values sit in bordered boxes so they stay readable at phone size.

The layout follows patterns seen in the store screenshots of [Hill Climb Racing](https://apps.apple.com/app/id564540143) and Hill Climb Racing 2: vehicle in the middle, a labelled back button, a green start button at the bottom, and pedals in the bottom corners. No artwork from those games is used.
