# Changelog

## 1.2.0

- Your pace on the water: each water card shows where its water would stand right now if you used the week evenly, so
  halfway through the week the mark is halfway up. Water under the mark has room; water over it is running hot.
- Right-click the widget (or Settings → Widget) and pick Pace mark: Edges (small pointers on the card's edges, the
  default), Dotted line (across the card, stepping around the words), Ghost tide (a dotted wave, with any water above it
  glowing warm) or Off. It follows Water shows: with the 5 hours as the water, the mark is the 5 hours' even pace.
- On every water card: the widget, the side strip, the notch's open cards, a plan's details card and Usage. No mark when
  a plan is out, its reading is old, or its week hasn't started. VoiceOver reads it: "Even pace: 78% by now."

## 1.1.0

- The window lives under the sky. Like the widget, it follows the time of day: light at dawn and by day, dark at sunset
  and at night, with the sun or moon, stars and the water in the sky's colours. Settings → Widget → Sky follows the time of
  day turns it off, and the window then follows your Mac's light or dark look.
- Week: the hours in big numbers, your pace against a usual week, a one-sentence brief, Where it went, Under which sky you
  worked, a tank of water for each day, the calendar washed by its sky and a now line.
- Month: the month as one tide, four tide facts (high tide, biggest week, longest run, slack water) and a pool of water
  for every day.
- Trends: your projects as layers of water, a usual week line, notes on the chart, hover a week to see what was in it,
  Rising, Steady and Biggest share, When you work, words for each project, and one project's own tide.
- Usage: the widget's water cards at twice the size, a verdict for each plan, the Claude Code card, this week's tide with
  even pace and the forecast, your pace and your busiest hours.
- Names & tags: cards that explain rename, tag and hide, colours that match across tabs, tag chips and hours as water.
- Quicker: a page loads only when you open it and again only when something it shows changed, the usual week is kept,
  one shared clock runs the window's motion, and hovering redraws only the part under the mouse.
- Fixes: the tide sentence for a plan that is nearly out, crowded day labels and the slack water label.
- The README and its pictures show the 1.1 window, and there is a share card for the repository.

## 1.0.3

- A new look for the widget: each plan is a card of water. The water is how much of the week you've used, the big
  number is your 5 hours, with the week's number small beside it. The notch (small glasses of water at rest, the same
  cards when it opens), the side strip, the plan's details card and the plan-limits-off cards all use it.
- Right-click the widget for Big number and Water shows, to swap the 5 hours and the week.
- The sky behind the water follows the time of day: dawn, day, sunset and night, with the sun or moon and its path
  shimmering on the water, and stars at night. Idle water sways gently and catches the light; a plan that's out
  brims to the top with a red glow. Settings → Widget turns the sky or the idle motion off; Reduce Motion stills it.
- The water gets choppy while Claude Code works on a plan: both waves swell and fall, drift faster, and bubbles rise.
  It settles when Claude Code stops. The notch's small glass bobs.
- A plan's details card opens above its card, centred on it.
- Fixes from an audit of every screen: the menu bar's "needs you" dot sits clear of the battery and its number;
  a narrow strip says why a plan couldn't be read (refused, unavailable, changed); the Week calendar shows only the bar
  on a block too narrow for three letters; Settings dims the week sources you haven't chosen and the notification
  switches while macOS denies them; Usage says a plan is out when nothing is left, with singular minutes and hours;
  the widget's message card keeps its inset; and one rule decides whether the widget row has room for the 5-hour line.
- First run's last step shows the real water cards, and the README shows today's app.
- Removed: the Tide choice (Water level, Over the week), the status word and Claude Code chip on the widget, the
  week band, Sparks, Flow, Shimmer, and the widget and notch's rings and pies.

## 1.0.2

- The battery of the plan Claude Code is using shows bubbles rising while it works, and a blue dot when it needs you.
- Right-click the widget: the Tide check mark follows your choice, and "Show the week" hides or shows the week at
  the end (also in Settings → Widget).
- The README shows everything Tidemark does, with a picture of each part.

## 1.0.1

- The programs Tidemark runs (git for your commits, Claude Code for the weekly report) no longer stall
  when several run at once on a Mac with few cores.
- Builds with Xcode 16's Swift again.

## 1.0.0

First public release.

- One app, Tidemark: a widget beside the Dock (or a notch) and one window with Usage, Week,
  Month, Trends and Names & tags.
- The week calendar of Claude Code sessions and Cowork tasks, with commits, built on your Mac.
- Weekly report, plain or written by Claude Code.
- Plan limits and run-out forecast from claude.ai, off by default and behind a warning.
- Each plan is a tide in the widget: the water rises as its week fills, hatched where you'd be locked
  out. Right-click for "Water level" or "Over the week". Claude Code's status sits on the plan it's on.
- Click a plan, in the widget or the menu bar, for its details: what's left, when it runs out, your pace,
  the week as a line and your busiest hours.
- A battery per plan in the menu bar, showing what's left of its week.
- Usage on a moonlit tide: the answer as a headline, a card per plan, the week's chart and last week.
- Claude Code's status through hooks, off until you add them.
- Public domain (the Unlicense). Not signed by Apple: open it once with Open Anyway.
- Replaces Claude Dock and the Python week calendar; Tidemark offers to import your old weeks.
- Builds are versioned from one `VERSION` file and carry the app icon and the license;
  `release.sh` makes a universal zip with a checksum.
