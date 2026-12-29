<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/hero-dark.png">
  <img src="docs/images/hero-light.png" width="960" alt="Tidemark at sunset: the Week page of its window under a purple-orange sky, each day a tank of water, and two cards of water for its plans floating on the sea, the sun setting behind them (a starry night with the moon in dark mode).">
</picture>

<p align="center"><b>Your Claude Code week, and your plans' limits, as a tide under a sky that follows your clock.</b></p>
<p align="center">A card of water for each plan beside your Dock, a battery for each in the menu bar, and a window that turns your week into tides: what you built, when, under which sky, and what's rising.</p>

<p align="center">
  <a href="#get-started"><img src="https://img.shields.io/badge/macOS-14%2B-5b6470" alt="macOS 14+"></a>
  <a href="#build-from-source"><img src="https://img.shields.io/badge/Swift-6-e0583b" alt="Swift 6"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-Unlicense-3a78c4" alt="License: Unlicense"></a>
  <a href="https://github.com/wbuf81/tidemark/actions/workflows/ci.yml"><img src="https://github.com/wbuf81/tidemark/actions/workflows/ci.yml/badge.svg" alt="Tests"></a>
  <a href="#cost"><img src="https://img.shields.io/badge/Free-no%20account%2C%20no%20server-2e9a48" alt="Free: no account, no server"></a>
</p>

<p align="center"><b><a href="#new-in-12-your-pace-on-the-water">New in 1.2</a> · <a href="#new-in-11-the-window-under-the-sky">New in 1.1</a> · <a href="#what-it-does">What it does</a> · <a href="#see-it-move">See it move</a> · <a href="#how-it-works">How it works</a> · <a href="#get-started">Get started</a> · <a href="#questions">Questions</a> · <a href="#privacy">Privacy</a></b></p>

<p align="center"><a href="https://github.com/wbuf81/tidemark/releases/latest"><b>Download for Mac</b></a></p>

<p align="center"><sub>An independent app for people who use Claude Code. Not made by Anthropic.</sub></p>

## New in 1.3: themes, and the week first

Five animated themes join Water. Right-click the widget → <i>Theme</i>. In each, the scene fills up as you use the plan, just as the water does:

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/themes-dark.png">
    <img src="docs/images/themes-light.png" width="720" alt="The widget in five themes: Tokyo 99, a neon city; Low orbit, a planet rising; Nebula, glowing gas; Night drive, a road under a striped sun; and Falling blocks. Each card shows the week used, whether it will last, the 5 hours and which plan to use.">
  </picture>
</p>

Pick <i>Card</i> → <b>Week first</b> to make the week the big number, with whether it will last, when it resets, your 5 hours as a bar, and <b>Switch</b> on the plan to use next. It works with every theme, Water included.

## New in 1.2: your pace on the water

Each water card now shows where its water would stand **right now** if you used the week evenly: halfway through the week, the mark is halfway up. Under the mark, you have room. Over it, you're running hot. Right-click the widget and pick how it looks under <i>Pace mark</i>:

<table>
  <tr>
    <td width="33%" valign="top">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/images/pace-edges-dark.png">
        <img src="docs/images/pace-edges-light.png" alt="Two water cards with small pointers on their left and right edges: Personal's pointers above its water, Harbor Labs's under its water's surface.">
      </picture>
      <br><b>Edges</b> (the default)<br>Small pointers on the card's edges, clear of the words.
    </td>
    <td width="33%" valign="top">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/images/pace-line-dark.png">
        <img src="docs/images/pace-line-light.png" alt="Two water cards with a dotted line across each at its even pace, stepping around the words.">
      </picture>
      <br><b>Dotted line</b><br>Across the card, stepping around the words.
    </td>
    <td width="33%" valign="top">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/images/pace-ghost-dark.png">
        <img src="docs/images/pace-ghost-light.png" alt="Two water cards with a dotted wave at even pace; Harbor Labs's water above its wave glows orange.">
      </picture>
      <br><b>Ghost tide</b><br>A dotted wave; any water above it glows warm.
    </td>
  </tr>
</table>

<p align="center"><sub>Personal is under its mark, Harbor Labs is over it. With <i>Water shows</i> set to 5 hours, the mark is the 5 hours' even pace.</sub></p>

## New in 1.1: the window under the sky

<p align="center">
  <img src="docs/images/sky-day.gif" width="800" alt="The Week page fading from dawn (a peach sky with a low sun) to day (pale blue, high sun) to sunset (purple into orange) to night (navy, stars and a crescent moon), its tanks of water taking each sky's colours.">
</p>
<p align="center"><sub>Dawn, day, sunset, night: the whole window takes the sky of the moment, like the widget. (Settings → Widget → <i>Sky follows the time of day</i> turns it off.)</sub></p>

- **Week** tells you what your week meant: where the hours went, under which sky you worked, and how it compares with a usual week. Each day is a tank of water; the calendar's evening hours glow like a sunset.
- **Month** is one tide: your high tide, your biggest week, your longest run of days and your slack water (the days you rested).
- **Trends** stacks your projects as layers of water and tells you what's rising, what's steady, and whether you're a morning person.
- **Usage** borrows your widget's own water cards, and draws the week as a tide with *even pace* to stay under.
- **Names & tags** explains itself: rename, tag and hide, with an example of each.
- **It's quick:** pages open the moment you click them.

## What it does

<table>
  <tr>
    <td width="50%" valign="top">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/images/feature-water-dark.png">
        <img src="docs/images/feature-water-light.png" alt="The widget beside the Dock under a sunset sky (a starry night in dark mode): Personal, 34% of its 5 hours with the water at 58% of the week; Harbor Labs, 12% with the water at 81%; Lighthouse Co, out, its water brimming with a red glow.">
      </picture>
      <br><b>Each plan is a card of water</b><br>
      Beside your Dock, each plan is a card with the water rising as you use the week. The big number is your 5 hours. The sky behind it follows the time of day, from dawn to a starry night, with the sun or moon shimmering on the water. Right-click for <i>Big number</i> and <i>Water shows</i> to swap them.
    </td>
    <td width="50%" valign="top">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/images/feature-working-dark.png">
        <img src="docs/images/feature-working-light.png" alt="The widget's two cards: Personal's water choppy, with bubbles rising, because Claude Code is working on it, and Harbor Labs's water flat.">
      </picture>
      <br><b>Choppy while Claude Code works</b><br>
      When Claude Code is working on a plan, that plan's water gets choppy and bubbles rise. It settles back to a gentle sway when Claude Code stops, and a plan that's out brims to the top with a red glow.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/images/feature-week-dark.png">
        <img src="docs/images/feature-week-light.png" alt="The Week page under a day sky: 19h 20m so far, already past a usual week, where the hours went and under which sky, a tank of water for each day, and the calendar.">
      </picture>
      <br><b>Your week, and what it meant</b><br>
      Every Claude Code session and Cowork task on a calendar, with the commits each made. Above it: the week in one sentence, where the hours went, whether you worked into sunset, and how it compares with a usual week. Copy it as a picture for your weekly update.
    </td>
    <td width="50%" valign="top">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/images/feature-month-dark.png">
        <img src="docs/images/feature-month-light.png" alt="The Month page: 72h 30m in October so far, four tide facts (high tide, biggest week, longest run, slack water), the month as one tide, and every day as a pool of water.">
      </picture>
      <br><b>The month as one tide</b><br>
      Busy days rise, weekends drop to slack water. Four tide facts teach you something about your month, and every day is a pool: the deeper, the longer the day.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/images/feature-trends-dark.png">
        <img src="docs/images/feature-trends-light.png" alt="Trends: a usual week of 18h 50m, eight weeks as stacked layers of water by project with notes for the biggest and quiet weeks, and cards for what is rising and what dominates.">
      </picture>
      <br><b>Trends that explain themselves</b><br>
      Eight weeks or a quarter as layers of water, one colour per project. It says what's rising, what's steady, what takes the biggest share and when in the day you work. Click a project for its own tide.
    </td>
    <td width="50%" valign="top">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/images/feature-usage-dark.png">
        <img src="docs/images/feature-usage-light.png" alt="Usage: Harbor Labs runs out Saturday afternoon; each plan as a big water card with its verdict; this week as a tide with the even-pace diagonal, the forecast and the locked hours.">
      </picture>
      <br><b>Usage, with the answer first</b><br>
      The headline says it, like <i>Harbor Labs runs out Saturday afternoon</i>. Then each plan's water card, the week as a tide with <i>even pace</i> to stay under, your pace and your busiest hours.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/images/feature-battery-dark.png">
        <img src="docs/images/feature-battery-light.png" alt="The menu bar with two batteries: Personal 42% left, Harbor Labs 19% left in amber.">
      </picture>
      <br><b>A battery in the menu bar</b><br>
      Each plan's week as a battery: full at the reset, draining as you go, amber when it will run out early, red and <i>Out</i> when it has.
    </td>
    <td width="50%" valign="top">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/images/feature-details-dark.png">
        <img src="docs/images/feature-details-light.png" alt="The details card for Harbor Labs: its water card on top, then 74 hours until empty if the pace holds, locked 19 hours, a fast pace, the week as a line and the busiest hours.">
      </picture>
      <br><b>The details, one click away</b><br>
      Click a plan or a battery: its water card, when it runs out if the pace holds, how long you'd be locked out, your pace, the week as a line and your busiest hours. From the widget it opens above the card.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/images/feature-names-dark.png">
        <img src="docs/images/feature-names-light.png" alt="Names & tags: six projects, three cards explaining rename, tag and hide titles, and the table with colours, tag chips and hours as water.">
      </picture>
      <br><b>Names and tags</b><br>
      Call projects and sessions what you'd say out loud, tag them for Trends, move sessions between projects, and hide a project's titles from your pictures and reports.
    </td>
    <td width="50%" valign="top">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/images/feature-report-dark.png">
        <img src="docs/images/feature-report-light.png" alt="The weekly report: three lines about last week, written by Claude Code.">
      </picture>
      <br><b>A three-line weekly report</b><br>
      Ready when you open it: plain, from your week's numbers, or written by your own Claude Code.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/images/feature-notch-dark.png">
        <img src="docs/images/feature-notch-light.png" alt="The notch at rest, two tiny glasses of water with their numbers, above the notch open, the same two water cards on black.">
      </picture>
      <br><b>Or in the notch</b><br>
      It can rest as a small notch at the right edge of the screen, a tiny glass of water for each plan, and open into the same cards when you hover.
    </td>
    <td width="50%" valign="top">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/images/feature-private-dark.png">
        <img src="docs/images/feature-private-light.png" alt="First run's “What Tidemark reads”, with a switch for Claude Code sessions, first messages, git commits and Cowork tasks.">
      </picture>
      <br><b>Private by design</b><br>
      You choose what it reads. No server and no analytics: your calendar stays on your Mac, and claude.ai is read only if you turn plan limits on.
    </td>
  </tr>
</table>

## See it move

<p align="center">
  <img src="docs/images/working.gif" width="640" alt="The widget's two water cards: Personal's water goes from still to choppy with bubbles rising as Claude Code starts working on it, then settles flat again when it stops.">
</p>
<p align="center"><sub>The water gets choppy while Claude Code works on that plan, and settles when it stops.</sub></p>

<p align="center">
  <img src="docs/images/click-a-plan.gif" width="640" alt="Clicking Harbor Labs's water card in the widget opens its details card above it.">
</p>
<p align="center"><sub>Click a plan for its details. Esc, or a click anywhere else, closes it.</sub></p>

## How it works

Tidemark is one small app. It reads what's already on your Mac, and claude.ai only if you ask it to. Nothing goes through us.

```mermaid
flowchart LR
  subgraph mac["Your Mac"]
    app["<b>Tidemark</b><br/>widget · menu bar · window"]
    cc["<b>Claude Code's history</b><br/>titles, times, projects"]
    git["<b>git</b><br/>your own commits"]
    hooks["<b>Claude Code hooks</b><br/>which plan it's working on, if you add them"]
    cal[("<b>Your calendar</b><br/>a folder on this Mac")]
  end
  claude["<b>claude.ai</b><br/>your plan's usage, only with plan limits on"]
  none["<s>Servers of ours</s><br/>none · no analytics · no account"]
  cc --> app
  git --> app
  hooks --> app
  app --> cal
  claude -.->|your own sign-in| app
  classDef base fill:#8c959f1f,stroke:#8c959f
  classDef tide fill:#0969da1a,stroke:#2f81f7
  classDef off fill:none,stroke:#8c959f,stroke-dasharray:5 4
  class app,cc,git,hooks,cal base
  class claude tide
  class none off
  style mac fill:#8c959f14,stroke:#8c959f
```

### What it reads, and when

| What | When | Why |
|---|---|---|
| Claude Code's projects folder | As files change: names and times, never what's in them | Which plan Claude Code is working on |
| Each session's title, time and project | When the calendar refreshes | Your week |
| `git log` in those projects | With the calendar, your own commits only | The commits each session made |
| claude.ai's usage page | About every 3 minutes, only with plan limits on | The water, batteries and forecasts |
| `~/.claude/settings.json` | About every 30 seconds | Whether Tidemark's hooks are in |

A new week gets 12 hours before Tidemark forecasts a run-out from it, so a fresh reset never shows red.

## Get started

1. **Download Tidemark and drag it to Applications** <img src="https://img.shields.io/badge/takes-~1%20min-6e7781" alt="takes about 1 minute">. From the [latest release](https://github.com/wbuf81/tidemark/releases/latest). Not an admin on this Mac? Your own Applications folder (in your home folder) works too.

   <p align="center"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/step-download-dark.png"><img src="docs/images/step-download-light.png" alt="Finder with Tidemark being dragged to the Applications folder" width="640"></picture></p>

2. **Open it. macOS says it can't check Tidemark: click Done.** Tidemark isn't signed by Apple, so macOS asks you to allow it once.

   <p align="center"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/step-not-opened-dark.png"><img src="docs/images/step-not-opened-light.png" alt="The macOS message “Tidemark” Not Opened, with a Done button" width="640"></picture></p>

3. **Open System Settings → Privacy & Security, scroll down and click Open Anyway.** Then Open Anyway again and your Mac's password. Only the first time.

   <p align="center"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/step-open-anyway-dark.png"><img src="docs/images/step-open-anyway-light.png" alt="System Settings, Privacy & Security, with the Open Anyway button" width="640"></picture></p>

4. **Choose what Tidemark reads.** Claude Code sessions and git commits, on this Mac.

   <p align="center"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/step-reads-dark.png"><img src="docs/images/step-reads-light.png" alt="The What Tidemark reads step with a switch for each source" width="640"></picture></p>

5. **Optional: turn on plan limits.** Sign in to claude.ai in Tidemark's window. Read the warning first.

   <p align="center"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/step-plan-limits-dark.png"><img src="docs/images/step-plan-limits-light.png" alt="The Show your plan's limits sheet with Anthropic's warning" width="640"></picture></p>

6. **Find it beside your Dock and in the menu bar.** Click a plan for its details, or the widget for the window.

   <p align="center"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/step-widget-dark.png"><img src="docs/images/step-widget-light.png" alt="The Tidemark widget beside the Dock: a card of water for each plan" width="640"></picture></p>

## Questions

**Is Tidemark made by Anthropic?**
No. It's an independent app for people who use Claude Code. Claude is Anthropic's trademark.

**Is reading claude.ai allowed?**
Not officially. Anthropic hasn't approved apps reading claude.ai with your sign-in, so it's off unless you turn it on, and Anthropic could block it. Everything else works without it.

**Why does the menu bar say 42% when the widget says 58%?**
The battery shows what's left of the week, like your Mac's battery. The widget's small <i>7d</i> number, and its water, show how much of the week you've used. Its big number is your 5 hours. Same plan, same reading.

**Why did the window turn dark at 5 PM?**
The window follows the sky, like the widget: light at dawn and by day, dark at sunset and at night. Turn off Settings → Widget → <i>Sky follows the time of day</i> to have it follow your Mac's light or dark look instead.

**What are the little marks on the water's edges?**
Your pace: where the water would be by now if you used the plan evenly from one reset to the next. Water under them has room; over them, the plan fills early. Right-click the widget → <i>Pace mark</i> for a dotted line, the ghost tide, or none.

**What's the dashed diagonal on Usage?**
Even pace: using a plan evenly from one reset to the next. Stay under it and the week lasts; above it, the plan fills early, and the chart shows when.

**What do the red stripes mean?**
In a plan's details and the Usage chart, time you'd be locked out: if you keep your current pace, the plan runs out before it resets, and the stripes are the hours from then to the reset.

**Why does macOS warn me when I first open it?**
Tidemark isn't signed by Apple (that costs $99 a year). Steps 2 and 3 above allow it once. The code is all here to read.

**Does it cost anything?**
No. It's free, and in the public domain (the Unlicense). The weekly report uses a little of your Claude plan only if you ask Claude Code to write it.

**Where does my data go?**
Nowhere. Tidemark has no server and no analytics; it keeps everything in your Library folder, and Delete all data removes it.

**Which plans work?**
Whatever claude.ai's Settings → Usage shows for your account, one card of water and one battery per plan you belong to.

## Privacy

What Tidemark reads, what it keeps and where, and what the optional claude.ai reading does are all in [PRIVACY.md](PRIVACY.md). Short version: there are no analytics and no Tidemark server, and your calendar stays on your Mac. Whatever you switch off, Tidemark still watches Claude Code's projects folder for file changes (never opening the files) and reads Claude Code's settings file to see whether its hooks are there. Two things you switch on yourself send something out: reading claude.ai's usage page (plan limits), and "Write it with Claude Code", which sends the week's summary (titles, projects, hours and commit subjects; first messages only if you turned them on) to Anthropic through your own Claude Code.

## Cost

Tidemark is free. Reading Claude Code's history and git costs nothing. Only if you ask Claude Code to write the weekly report does that use a little of your Claude plan.

## Build from source

You need macOS 14 or later and Xcode 16 (or its Command Line Tools).

```sh
git clone https://github.com/wbuf81/tidemark
cd tidemark
./build.sh
```

`./test.sh` runs the tests. See [CONTRIBUTING.md](CONTRIBUTING.md) for the rest.

## Uninstall

Open Tidemark's Settings → Advanced → Uninstall…. It removes the hooks it added to Claude Code, the login item, your data and settings, then quits. The app stays in Applications: drag Tidemark to the Bin.

(Settings → Week → Delete all data is smaller: it keeps the imported copy of an old calendar and the Claude Code hooks.)

To do it by hand:

1. While Tidemark is still running, in Settings → Advanced choose Remove hooks (this removes only the entries marked `# tidemark` from Claude Code's settings). If the app is already gone, delete the lines marked `# tidemark` from `~/.claude/settings.json` yourself.
2. Quit Tidemark, then drag it from Applications to the Bin.
3. Delete `~/Library/Application Support/Tidemark`.
4. Delete the preferences: `~/Library/Preferences/io.github.wbuf81.tidemark.plist`.
5. Delete the claude.ai sign-in and caches: `~/Library/WebKit/io.github.wbuf81.tidemark`, `~/Library/HTTPStorages/io.github.wbuf81.tidemark` (and the `.binarycookies` file beside it), `~/Library/Caches/io.github.wbuf81.tidemark` and `~/Library/Saved Application State/io.github.wbuf81.tidemark.savedState`.

## License

Public domain, via the [Unlicense](LICENSE): use it, change it, sell it, no credit needed.
