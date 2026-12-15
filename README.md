# Liberal Crime Squad · The Underground Edition

**[Play in your browser](https://woodk123.github.io/lcs-underground-edition/)** · [Download 0.8.0](#downloads) · [Changelog](upstream/assets/changelog.md)

Imagine running a political movement out of a homeless camp in Seattle with seven dollars to your name. Who spends the day raising money? Who writes the paper? And when half the squad ends up in hospital, who pays the bills?

The Underground Edition is a free, open-source political satire based on [Liberal Crime Squad: New Age](https://github.com/ashley-s-fox/lcs-new-age). Version **0.8.0** gives the game the look of an underground newspaper, from the cover to the morning reports. Classic keyboard controls are still available.

![The Underground Edition title screen with a red and black print of a woman addressing a crowd](docs/screenshots/cover.png)

## Your first day

1. Open **Daily plan** at headquarters. People laying low appear first. Choose **Assign order** or **Change order** to browse jobs. You can leave someone resting.
2. Pick a task and review the costs and risks. **Confirm order** commits it. A queued squad visit takes priority over individual work.
3. Choose **Wait a day** or **Carry out your plans**. When you get back, open **Day report** to see cash changes, training progress and crew news. Reopen the latest report from **Reports** until you leave the campaign.

Press **F1** for the field guide. Allow at least **1024 × 720** on desktop. Use the reading size control to enlarge the text. In the [phone layout](docs/TESTING.md#supported-window-sizes) introduced in 0.9.0, tap the menu at the top left for journal sections and the arrow beside Vehicles for more crew actions.

## Inside the campaign

**Five people, seven dollars and one car short.** The crew can reach downtown Seattle on foot, but Eastern Washington will have to wait.

![Headquarters showing five crew members, their skills and orders, and the Seattle district map](docs/screenshots/headquarters.png)

| Pick a face for the founder | Give the crew a voice |
| --- | --- |
| [![Founder portrait gallery with a larger preview of the selected face](docs/screenshots/founder.png)](docs/screenshots/founder.png) | [![Activism orders including community service, graffiti and writing for the Liberal Guardian](docs/screenshots/activism.png)](docs/screenshots/activism.png) |
| Your founder keeps that face across saves. | Write for the Liberal Guardian today. Streaming will have to wait until you have a studio. |

**The alarm goes off.** A fight at the police station has left four officers on the squad’s square. Stay or flee?

![Police station fight with a bloodstained floor, squad portraits, four opponents and the Fight and Flee choices](docs/screenshots/police-station-combat.png)

**A cruiser is 25 feet behind you.** Pull over, keep driving or take your chances on foot.

![A car pursuit in the Industrial District with a police cruiser closing in](docs/screenshots/pursuit.png)

**Chaz has lost 80% of his blood.** His medical record shows a collapsed right lung, the effect on his abilities and what treatment can do.

![Chaz Reasoner’s medical record with the right lung highlighted, a critical injury warning and blood loss](docs/screenshots/injury-dossier.png)

| Keep someone on the inside | Count the votes |
| --- | --- |
| [![Undercover network with an illustration of a red phone overlooking the city](docs/screenshots/network.png)](docs/screenshots/network.png) | [![The Liberal Agenda tracking laws, executive offices, Congress, the Supreme Court and the rival squad](docs/screenshots/agenda.png)](docs/screenshots/agenda.png) |
| A recruit who stays at work can take a monthly sleeper assignment. | Winning takes more than public support. Check the Agenda to see which institutions still stand in your way. |

*These are separate moments from the running 0.8.0 game. The fight and pursuit played out in-game. The medical example uses prepared wounds. [How the screenshots were captured](docs/screenshots/README.md).*

## Downloads

[The Underground Edition 0.8.0](https://github.com/woodk123/lcs-underground-edition/releases/tag/underground-v0.8.0) includes Windows, Linux and browser players, matching source and SHA-256 checksums. Extract the entire ZIP before playing.

- **[Windows player ZIP](https://github.com/woodk123/lcs-underground-edition/releases/download/underground-v0.8.0/LCS-Underground-Edition-underground-v0.8.0-Windows-x64-Player.zip)** — Windows 10/11 (64-bit). Double-click **lcs_new_age.exe**; no Python or Flutter needed.
- **[Linux x64 player ZIP](https://github.com/woodk123/lcs-underground-edition/releases/download/underground-v0.8.0/LCS-Underground-Edition-underground-v0.8.0-Linux-x64-Player.zip)** — Ubuntu 22.04 or compatible, with GTK 3. Run **./lcs_new_age**; keep `lib/` and `data/` alongside it.
- **[Browser player ZIP](https://github.com/woodk123/lcs-underground-edition/releases/download/underground-v0.8.0/LCS-Underground-Edition-underground-v0.8.0-Web-Player.zip)** — double-click **Play.cmd**. Requires Python 3.9 or later; opens **http://127.0.0.1:8765/**.

The **[matching source ZIP](https://github.com/woodk123/lcs-underground-edition/releases/download/underground-v0.8.0/LCS-Underground-Edition-underground-v0.8.0-Source.zip)** is a separate download for building or modifying the game. See [build instructions](docs/BUILDING.md). If you redistribute a player ZIP, keep its matching source available alongside it under GPL v2.

## Keeping your campaign

Save compatibility remains **1.5.6**. Keep using the same browser profile and address for browser saves. The hosted game, local browser player and native apps have separate storage. Export a save before switching devices or clearing browser data, then import it where you want to play.

The [hosted game](https://woodk123.github.io/lcs-underground-edition/) can move ahead of the numbered release. Check [its source and credits](https://woodk123.github.io/lcs-underground-edition/source.html) for the exact build.

**[Nightly builds](https://github.com/woodk123/lcs-underground-edition/releases?q=nightly-)** provide automatically checked Windows, Linux x64 and browser players when code or build inputs change. These are development prereleases; export important saves before trying them. The numbered release above remains available separately. See [nightly build details](docs/BUILDING.md#nightly-builds-on-github) and [workflow status](https://github.com/woodk123/lcs-underground-edition/actions/workflows/nightly.yml).

## Why this exists

I'm Kevin Wood. I contributed a few small features and bug fixes to LCS years ago. I've still got emails with Jonathan from 2009, which is slightly terrifying! Finding the Flutter version blew me away and got me tinkering again. It's lovely to see familiar names still keeping LCS going.

The game always reminded me a little of Gangsters: Organized Crime, so I started this vibe-coded fork to explore that style of interface. It's still very much a work in progress, and feedback is welcome.

The interface and artwork are being developed with AI assistance; the cover illustration, paintings and portraits are AI-generated. The project builds on Ashley S. Fox's New Age and the work of the wider LCS community.

## More information

- [Building and development](docs/BUILDING.md)
- [Repository development skill for Codex](.agents/skills/lcs-development/SKILL.md)
- [Development lessons and working practices](docs/DEVELOPMENT_LESSONS.md)
- [Architecture](docs/ARCHITECTURE.md)
- [Testing](docs/TESTING.md)
- [Development MCP and interactive playtesting](docs/DEV_MCP.md)
- [Changes and bug fixes](docs/ORIGINAL_CODE_CHANGES.md)
- [Versioning and releases](docs/VERSIONING.md)
- [Artwork and assets](docs/ASSETS.md)
- [Portrait library](docs/PORTRAIT_LIBRARY.md)

## Credits and license

The Underground Edition by **Kevin Wood**.

Based on [Liberal Crime Squad: New Age by Ashley S. Fox](https://github.com/ashley-s-fox/lcs-new-age), itself built on the original Liberal Crime Squad. Thanks to everyone who has kept the game alive over the years.

See [AUTHORS.md](AUTHORS.md) for the original credits. Distributed under the [GNU GPL v2](LICENSE).
