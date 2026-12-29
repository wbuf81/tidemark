Pictures the README refers to. All of them are drawn by the render mode (demo data, the fixed
render moment) in two files, <name>-light.png and <name>-dark.png, in this folder, plus three GIFs and the
share card. Nothing is captured by hand. To remake them after a UI change, run:

    scripts/make-readme-images.sh

(it runs `swift run Tidemark --render` into a temp folder, copies the readme-* pictures here,
builds the GIFs with ffmpeg and deletes the temp folder). The pictures come from
Sources/Tidemark/Render/ReadmeShots.swift and ReadmeScenes.swift. The windows in them are the real views, drawn
settled (the water risen), on skies drawn for the picture.

hero              The Week window at sunset (a starry night with the moon in dark) with Personal's and
                  Harbor Labs's water cards tilted on the sea and the sun setting; 1280 x 600 points (2560 px)
themes            The five animated themes, each with the week-first card
feature-<name>    The "What it does" tiles, all 880 x 560 points (1760 x 1120 px). The window tiles (week, month,
                  trends, usage, names) are the window or pane on a soft sky, centred, 48 pt from the top and
                  cut by the tile's foot: the day sky in light, the night sky with stars in dark. The others
                  (water, working, battery, details, report, notch, private) have the subject centred on the sky
step-download     Illustration: the Tidemark icon and an arrow into the Applications folder
step-not-opened   Illustration: an alert-style card, "Tidemark" Not Opened, with Done and Move to Bin
step-open-anyway  Illustration: a Privacy & Security row with the Open Anyway button highlighted
step-reads        First run, step 2: What Tidemark reads (the real view)
step-plan-limits  First run, step 3: Show your plan's limits? with the warning (the real view)
step-widget       The widget beside a Dock
pace-<kind>       The pace mark's three looks (edges, line, ghost): the widget's own render widget-pace-<kind>,
                  Personal under its mark and Harbor Labs over it, at the render's size
working.gif       Light only: the widget's two cards, Personal's water still, choppy with bubbles as Claude Code
                  works, then still again; 900 px wide
click-a-plan.gif  Light only: the widget alone for 1.5 s, then Harbor Labs's details card open above it
                  for 2.5 s; 640 px wide
sky-day.gif       Light only: the Week page's top band (no sidebar) from dawn to day to sunset to night and back
                  to dawn, 1.8 s each with 0.6 s crossfades; 800 px wide, 10 fps
social-card.png   The share card: 1280 x 640 px, under 1 MB (GitHub's limit), drawn as the light picture of
                  readme-share-card (the dark file the render also writes is the same picture, unused)

The share card is the repository's social preview, which GitHub only takes by hand: Settings -> General ->
Social preview -> Upload an image, then choose social-card.png from this folder. It isn't part of a release.

The three macOS pictures are drawings in Tidemark's palette, marked "Illustration"; they are not
copies of Apple's screens, so they never need recapturing for a new macOS.
Only <name>-light.png, <name>-dark.png, the three GIFs, social-card.png and this file are exported to the
public repository (scripts/export-allowlist.txt).
