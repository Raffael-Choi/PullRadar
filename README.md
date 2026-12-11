<p align="center">
  <img src="Media/logo.png" width="160" alt="PullRadar logo">
</p>

<h1 align="center">PullRadar</h1>

<p align="center">
  Know before you pull. A slim bar on every enemy nameplate fills from green to red
  as you approach the mob's aggro radius. Full bar = it attacks.
</p>

<p align="center">
  <b>World of Warcraft: Forever</b> · learns the real aggro radius from your pulls · no setup needed
</p>

---

## Features

- **One glance, no numbers.** A bar above enemy nameplates fills as you get closer
  to the aggro radius and shifts from green over yellow to red. When it is full and
  pulsing, you are inside the radius. Colors for color-blind players are included.
- **Learns the real radius.** Forever's aggro radius differs from Classic and no game
  file tells it. PullRadar learns it from real pulls and from mobs that let you stand
  close or pass by, per level difference, and gets more accurate the more you play.
  Looting and stealth are learned on their own.
- **About one yard precise.** The game only reports distance in 5-yard steps.
  PullRadar combines those steps with your own position to estimate the distance to
  about a yard, and follows patrolling mobs too. In instances, where your position is
  hidden, it times the steps instead.
- **Stays out of the way.** Bars only fade in when you get close, and disappear for
  mobs that are already fighting, neutral mobs, players and pets. Optionally only for
  your target and mouseover.
- **Your look.** Choose texture, border and size of the bars; textures of your other addons
  (such as Details) are in the list too.
- **Extra bar (optional).** A larger bar at a fixed place for the most dangerous mob, so
  you do not have to search the nameplates.
- **Optional warning.** A sound and/or a short screen flash when a bar fills up.
- **Line-of-sight fade (optional).** Fades bars of mobs hidden behind walls or hills.
- **Share what was learned.** Export and import as one line of text.
- **Minimap button.** Left-click opens the options, right-click shows or hides the bars,
  drag it to move it. Works with minimap button collectors.
- **Options window** (`/pr`) with an overview of what was learned and live previews, and a
  debug window for bug reports.

## Install

- **CurseForge:** get it from the
  [PullRadar page on CurseForge](https://www.curseforge.com/wow/addons/pullradar), or
  search for *PullRadar* in the CurseForge app.
- **Manually:** download the latest zip from
  [Releases](https://github.com/Raffael-Choi/PullRadar/releases), unzip it and put the
  `PullRadar` folder into `World of Warcraft\_forever_\Interface\AddOns\`. Restart the game.

Found a bug or have an idea? [Open an issue](https://github.com/Raffael-Choi/PullRadar/issues).

Make sure enemy nameplates are shown (default key: **V**).

## Usage

Just play. The first pulls teach PullRadar the radius; with every pull where a mob
attacks you on its own, the bar gets more accurate. A chat line tells you when it
learned something (you can turn that off).

| Command | What it does |
| --- | --- |
| `/pr` | Open the options |
| `/pr on` · `/pr off` | Show or hide the bars |
| `/pr minimap` | Show or hide the minimap button |
| `/pr focus` | Only show bars for your target and mouseover (off by default) |
| `/pr sound` · `/pr flash` | Warning sound / screen flash when a bar fills (off by default) |
| `/pr colors` | Colors for color-blind players (off by default) |
| `/pr hud` | Extra bar at a fixed place for the most dangerous mob (off by default) |
| `/pr move` | Move the extra bar |
| `/pr lead <yards>` | Start filling this many yards before the radius (default 15) |
| `/pr size <number>` | Bar size, e.g. `1.5` |
| `/pr height <number>` | Move the bar up or down |
| `/pr los` | Toggle the line-of-sight fade |
| `/pr messages` | Toggle the chat line per learned pull |
| `/pr base <yards>` | Starting radius at equal level while little is learned (default 14) |
| `/pr export` · `/pr import` | Share what was learned as one line of text |
| `/pr forget` | Forget everything learned |
| `/pr reset` | Reset settings (keeps what was learned) |
| `/pr status` | Show what PullRadar knows right now |
| `/pr debug` | Debug window: what PullRadar measures for your target and why pulls were (not) learned |

`/pullradar` works as well.

## How it works

**Distance.** Addons cannot read where a mob stands. The game only answers
*"is this mob within X yards?"* for a few fixed distances (5, 10, 15 … 45 yards),
using items with that range. PullRadar also tracks your own exact position. Every
time a mob crosses one of those 5-yard marks while you move, that narrows down where
the mob stands. A small particle filter per mob keeps the candidate positions that
agree with all measurements, which gives a distance that is usually good to about a
yard. Candidates also carry a velocity: the game tells how fast a mob moves (not
where to), so patrols are followed as well.

Where your position cannot be read (in instances), PullRadar times the marks instead:
when a mob crosses one, it is exactly that far away at that moment. How far you and the
mob moved (from your speeds) between two marks shows how much of that movement brings
you closer, and with that the distance is followed until the next mark. Standing still
keeps it; it never leaves the current 5-yard step. Until two marks were crossed, the
middle of the step is used.

**Aggro radius.** When a mob attacks you without you attacking or casting first,
PullRadar stores how far away it was and its level difference. When you stand well
inside the expected radius for a few seconds and the mob stays calm, the radius must be
smaller; that counts half, because a mob behind a wall can fool it. A mob that lets you
pass shows the same, and counts a quarter. From all of this it fits the radius per level
difference (a line, plus extra care for level differences that behave differently). Pulls
after your own attacks, pulls of your pet, group aggro and obvious outliers are ignored.
Pulls collected from real play ship with the addon (`Defaults.lua`), so you start with a
good radius; your own play takes over quickly.

Inside instances the game hides whom a mob targets. There a pull waits up to two seconds
for you to show up on the mob's threat list. If you attack or cast first (which puts you
on that list anyway), or nothing shows up, it is not learned.

**Stealth.** Mobs notice you much later while you are stealthed, and nothing tells how much.
PullRadar keeps pulls that happen then apart from normal pulls. From four of them on, the
bars use the share of the normal radius they show while you are stealthed.

**Looting, opening and gathering.** Players report that mobs notice you from further
away while you loot a corpse, open a chest or gather a node; there is no official number.
PullRadar keeps pulls that happen then apart from normal pulls and learns from them how
much further they reached. From four such pulls on, the bars add that extra distance
while you loot (at most 10 yards); the normal radius is never changed by them.

**Line of sight.** No addon can ask whether a mob can see you; the server decides.
The optional fade uses WoW's own setting that fades nameplates of mobs hidden from
your camera. That is an approximation, not the mob's view.

## Limitations

- Mobs with very large hitboxes fall back to the 5-yard steps; patrols are followed,
  but less precisely than standing mobs.
- Until a few stealth pulls are learned, the bar shows the normal radius while you are
  stealthed (mobs notice you later then).
- Special mobs with a bigger radius and missing line of sight are not part of the
  estimate.
- In instances your position is not available. Timing the 5-yard marks works best when
  you walk steadily; right after you turn, the estimate can be off until the next mark
  (never by more than its 5-yard step). While the game hides your speed (often during
  combat), the middle of the step is used.

## Translations

PullRadar speaks English, German, French, Spanish (Spain and Latin America), Italian,
Portuguese (Brazil), Russian, Korean and Chinese (simplified and traditional), and uses
the distance unit of your game client (m, м, 미터, 码/碼). Slash commands stay in English.

German is written by a native speaker; the other languages have not been reviewed by
native speakers yet. Spotted something odd? Please [open an issue](https://github.com/Raffael-Choi/PullRadar/issues)
or a pull request for the file in `Locales/`. The tests check every translation for
missing texts and for format placeholders (`%s`, `%d`, ...) in the same order as English.

## Development

The addon runs against a simulated WoW API in `tests/`:

```sh
pip install -r tests/requirements.txt
python tests/run.py
```

Releases are built by [BigWigsMods/packager](https://github.com/BigWigsMods/packager):
push a tag like `v1.0.0` and GitHub Actions uploads the zip to CurseForge and GitHub
Releases (see `.github/workflows/release.yml`). The icon is drawn by
`tools/make_icon.py`. To update the built-in starting data from real play, run
`/pr export` in game and `python tools/import_defaults.py "PR1:..."`.

For analysis, PullRadar keeps a quiet pull log (the last 300 pulls, ignored pulls with
their reason, and non-pulls, each with zone, mob, distance and movement) in
`PullRadarDB.log` in `WTF\Account\<account>\SavedVariables\PullRadar.lua`. It never
leaves your computer unless you share the file.

## Credits

The list of range items is taken from
[LibRangeCheck-3.0](https://github.com/WeakAuras/LibRangeCheck-3.0)
(MIT License, Copyright (c) 2023 The WoWUIDev Community).

The minimap button uses LibStub, CallbackHandler-1.0, LibDataBroker-1.1 and
LibDBIcon-1.0, embedded in `Libs/` with their own licenses (see
[Libs/README.md](Libs/README.md)).

## License

[GPL-3.0](LICENSE)
