<p align="center">
  <img src="Media/logo.png" width="160" alt="PullRadar logo">
</p>

<h1 align="center">PullRadar</h1>

<p align="center">
  Know before you pull. A slim bar on every enemy nameplate fills from green to red
  as you approach the mob's aggro radius. A full bar marks the estimated pull distance.
</p>

<p align="center">
  <b>World of Warcraft: Forever</b> · estimates aggro radius from your pulls · no setup needed
</p>

---

## Features

- **One glance, no numbers.** A bar above enemy nameplates fills as you get closer
  to the aggro radius and shifts from green over yellow to red. When it is full and
  pulsing, you have reached the estimated radius. Colors for color-blind players are included.
- **Learns as you play.** Outdoor encounters and instance runs have separate profiles.
  The addon tracks pulls, calm encounters, walk-bys, looting and stealth.
- **Distance tracking.** Combines item range checks, movement and the locations where
  you crossed range boundaries. If position data is unavailable, it uses timing instead.
  Incomplete range coverage suppresses the warning.
- **Stays out of the way.** Bars only fade in when you get close, and disappear for
  mobs that are already fighting, neutral mobs, players and player pets. Optionally only for
  your target and mouseover.
- **Who comes along.** A "+2" means two more enemies may join the fight.
  An NPC and its pet count each other at any distance when the game confirms the
  relationship and both are alive and out of combat. For example, a warlock can
  bring an imp even when it stands well outside the usual assist radius.
  Use `/pr chain` to toggle the count on nameplates and the extra bar.
- **Dungeon packs.** Even when the game hides enemy names, PullRadar can
  estimate which enemies may fight together. It compares range changes,
  how long stationary enemies stay close and past pulls in the same area.
  A **gold chain** beside the count marks a group composition that has
  repeatedly entered combat together. The same icon appears on the extra bar.
  A faint empty bar identifies the plate a distant count belongs to. Use
  `/pr debug` on a target to see which clue it used.
- **Patrols outdoors.** A patrol of eight can show "+7" as it passes. PullRadar
  compares when the front and rear cross the same range boundaries. Longer
  columns need a consistent lead across three boundaries and a line of nearby
  walkers. A late arrival with one matching crossing needs support from
  two established members. Pairs on their own need prior evidence of help.
- **Standing groups.** Approaching at an angle gives PullRadar more information
  about which enemies stand together. A straight path can make groups on
  opposite sides look identical. When you start out standing still, PullRadar
  can recognize a group of three or more in one range bracket after two
  qualifying solo pulls with the same NPC types and counts in the same area.
- **Local journal.** PullRadar records passing patrols and saves the last
  nameplate and extra bar counts for each enemy entering combat at the same
  time. This includes party pulls. Simultaneous combat alone cannot establish
  who assisted whom. With counts enabled, the last 80 logged pulls can
  include up to 3.2 seconds of range, movement and prediction history for
  up to 24 plates per sample. A separate journal keeps the last 48 sightings
  of two or more idle enemies, even when you never pull them or no count
  appears. Each sighting stores up to 12 snapshots of display changes
  and missing measurements. These details stay local and do not train
  the aggro radius or group models.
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

Just play. The first pulls teach PullRadar the radius; later encounters refine the estimate. A chat line tells you when it
learned something (you can turn that off).

| Command | What it does |
| --- | --- |
| `/pr` | Open the options |
| `/pr on` · `/pr off` | Show or hide the bars |
| `/pr minimap` | Show or hide the minimap button |
| `/pr focus` | Only show bars for your target and mouseover (off by default) |
| `/pr chain` | Show how many others come along with a mob (on by default) |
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
agree with measurements. When you approach a stationary mob in a straight line,
three or more crossings can also estimate how far it stands to either side of the
path. If the two possible sides imply different assistance results, the count
may stay hidden. A missing count does not guarantee a single pull.

Where your position cannot be read (in instances), PullRadar times the marks instead:
when a mob crosses one, it is exactly that far away at that moment. How far you and the
mob moved (from your speeds) between two marks shows how much of that movement brings
you closer, and with that the distance is followed until the next mark. Standing still
keeps it; it never leaves the current 5-yard step. Until two marks were crossed, the
middle of the step is used.

**Aggro radius.** PullRadar uses a non-decreasing level curve. It reduces the
weight of outliers and estimates a separate adjustment for special classifications
such as elites. Matching personal measurements replace built-in observations.
Walk-bys and standing near calm enemies supply weaker evidence because obstacles
can prevent a pull. Simultaneous pulls stay out of the radius model.

An instance has its own learning profile. In a group, a pull needs a direct target
confirmation. If the game hides that target, PullRadar may learn very little.
Outside groups, the addon can also confirm that the mob targets you or that you
are tanking it within two seconds. If you act first, the uncertain pull is skipped.

**Nearby enemies.** Each pair is evaluated once per scan. PullRadar watches
outdoor solo pulls for three seconds. A neighbor must target you or your pet,
or show that you are tanking it. Foreign or uncertain combat provides no label.
The log records the previous prediction and the confirmed result when available.

**Dungeon groups.** Two synchronized range crossings can suggest a moving
pair when both enemies were moving. Walking toward stationary enemies can
also produce synchronized crossings, so PullRadar checks their own speeds.
Rows moving at slightly different speeds can stay together if their range
changes agree. When each row has its own synchronized crossings, one row
may trail the other by one range bracket. A group of four to seven can
also appear sooner if all were moving together, a majority crossed a
boundary toward you and the group came to a stop just before combat.
PullRadar can also show a plain count while four to seven enemies are
still running toward you at similar speeds. Most must have crossed a
range boundary toward you. If they stop at slightly different times,
the same group can keep its count for up to 0.7 seconds.

While you stand still, a compact wave of three to seven enemies can
also approach at walking speed. They must appear within half a second
of each other and keep moving for at least 1.4 seconds. A majority must
cross a range boundary toward you, with no one moving away.

An isolated pair of the same rank usually shows a plain `+1` after 1.4
seconds of parallel movement or 2.6 seconds of standing together. Two
plates that appear together and stay at nearly the same distance can
qualify after 2.4 seconds. A shared range crossing can shorten the wait
further. A third enemy close in range cancels this estimate.
Two stationary enemies that appeared at different times can also
qualify after 2.6 seconds in isolation if they cross the same boundary
at different times as you approach and end up within two yards of each
other in measured range. The count can stay visible when you stop.

When only two enemies appear together and walk at nearly the same speed
within one range step of each other, two consecutive scans can be enough.
A previous co-pull with those exact levels and ranks in the same named
room can support a count on the first scan if there are no recorded splits.
This early estimate alone never earns a gold chain.

After one split, three or more independent close pulls of the same pair
in a named room can still support a plain `+1` when only those two plates
are visible. This exception never selects a pair out of a crowd. If three
enemies share a rank and level and a learned pair switches partners,
PullRadar hides that pair while the same three remain ambiguous.

An elite and a normal enemy can walk together at different speeds.
PullRadar checks for an earlier co-pull in the same room with no splits,
exactly two walkers, and a sustained approach within a narrow range band.
This can identify them even beside stationary enemies.

Two stationary enemies can keep their observation time as you cross a
doorway in the same instance and difficulty. PullRadar checks the new
room's history immediately. A familiar front pair can keep its plain
`+1` for up to 0.7 seconds when a range change briefly puts it in a crowd.
Both original enemies must stay visible and separated from the back row.
An isolated pair can also keep its plain count through a brief gap in
range. While you walk through a doorway, the hold can last up to 2.6
seconds if both enemies stay put and cross range marks toward you.
Conflicting evidence in the new room cancels the hold.

Four stationary enemies can form two distinct rows. When each row arrived
in a separate wave and the same two pairs stay apart for 1.4 seconds,
PullRadar can show `+1` on each instead of `+3`. If all four appeared
together or the middle two are tied in range, this rule does not apply.
A known match for all four takes priority over this estimate.
An established four can stay together while one member walks within the
group for up to 3.2 seconds. Where the room is unknown, matching levels
alone cannot pick a pair out of a larger group. PullRadar also checks
when each row appeared, how far apart the rows are and whether the two
enemies have a distinct rank.

For groups of three or more, a stationary estimate usually needs 0.4 to
1.2 seconds. From five enemies on, PullRadar also checks for a distinct
row that arrived together or showed coordinated movement. It avoids
counting a slice of a larger crowd as an independent pack.
When another row appears behind an established stationary trio, the
same three enemies can keep their `+2` for up to 1.2 seconds. For a front
group of eight to twelve, PullRadar can remember which enemies were
clearly behind it before their ranges overlapped. This helps keep those
enemies out of the count as you approach.
The count updates every 0.2 seconds and tolerates a staggered start for
up to 0.7 seconds. This does not change the aggro radius or warning timing.

PullRadar remembers a measured standstill for up to 1.2 seconds when a
speed becomes unavailable. A new stationary pack needs a measured majority.
Once confirmed, a group can keep its count through longer gaps while the
same plates remain measurable and close together. Movement that breaks
the formation, combat and disappearing plates trigger a reassessment.
An established stationary group of three to seven can keep its count for
up to 3.2 seconds across a small range boundary. This requires the same
visible enemies. The extra 2.5 yards of tolerance apply only to grouping.

When every enemy's speed is unavailable, PullRadar can still show a plain
count. It needs two to seven enemies of the same rank that appeared within
half a second of each other. The same plates must stay within a six-yard
band of measured distances for at least 1.8 seconds. A missing speed
remains unknown in the log. This estimate alone never earns a gold chain.

If two enemies entered combat together with a difference of over 20 and
up to 25 yards in their distances from you, the recent journal can help
identify a repeat. A plain `+1` requires the same named room, levels and
ranks, a runner approaching across two range marks and a stationary
partner farther away. The gap must be within one bracket of the earlier
observation. Ambiguous matches are skipped. This hint alone cannot earn
a gold chain.

PullRadar keeps the latest 120 observations and longer-term counts for
up to 2,048 compositions. It imports your existing pack history once.
In the same dungeon area, a learned formation can match at different
speeds. A known trio beside a known pair can show `+2` and `+1` separately.
One previous pair alone cannot split a larger group into copies of that pair.
An exact trio or quartet seen once can be picked out of a larger stationary
group if the members are unambiguous. This leaves other enemies unassigned.
When two learned packs overlap, PullRadar compares up to three seconds
of range changes to help place enemies in the right group. A stationary
majority that was already stable can shorten the wait when a plate changes.
An established match stays visible while new plates settle. Enemies with
the same level and rank can still be mistaken for each other.
When picking a learned group of five or more out of a crowd, PullRadar
withholds the gold chain if an extra enemy of the same rank appeared
at about the same time and stands among the possible members.
A group of four based on limited history or pooled level variations
also needs to be distinct. Two nearby alternatives matching members in
level, rank and arrival time can invalidate the estimate across rows.

When a loose level match could merge two familiar groups, PullRadar
checks whether the two smaller groups fit better. In the same room it
can also learn how they overlap in range order. This needs at least
three matching observations covering 75% of the comparable pulls, with
all members visible before the first group entered combat. A crowded
view of eight or more enemies spread across several range brackets
can leave the count blank until stronger evidence is available.

It watches which enemies enter combat within 0.45 seconds of one another,
including on party pulls. The journal combines staggered combat updates
from the same observation into one group record with the original forecast,
wave sizes and timing. It also notes changes of room during the approach.
If part of a predicted group stays visible and idle
through the observation window, that counts against future matches unless
swapping similar enemies explains the split. The addon skips ambiguous
substitutions and simultaneous pulls of two intact chains when learning.
A recorded split can suppress a guess in the same area if just one enemy
differs by one level and all ranks match. For pairs, this requires a named
room and at least two splits that outnumber the co-pulls. A single split
still counts against the exact pair. In areas without a room name, splits
must outnumber co-pulls before they affect a similar larger group.
Direct evidence for that exact
formation takes precedence. The inferred split is never saved as a new one.
On upgrade it checks for an earlier pair of mistaken penalties. It can
remove those two observations while keeping later evidence. Pack observations
stay separate from the aggro radius. `/pr forget` clears your local evidence.

**Gold chain.** In a named room a pattern needs at least two close co-pulls or three more
spread-out co-pulls. Splits reduce its score. `/pr debug` shows the score
out of 100 for a match at 75 or higher. This is a measure of past evidence.
It cannot guarantee a server link or identify individual enemies.
The instance, difficulty, area, group size and ranks must agree.
Levels may vary by one within each rank. PullRadar can recognize a group
across a gap of up to 20 yards in measured distance from you, and keep it
farther apart while the same nameplates remain measurable. To add enemies
across a gap to a group of two or more, the levels must match exactly.
If the room is unknown or a smaller group is already recognizable, the
full group must also have fought together across a gap without splits.

Six initial compositions come from Stratholme pulls with English subzone names.
Other client languages learn formations locally using their own subzone names.

If the room name is missing, PullRadar checks for a distinct minimap or
zone label, then a dungeon or micro map ID. A map may cover several rooms.
Map-only and instance-only observations stay separate. Both require an
evidence score of 80, including at least one close pull of that exact group.
Three close pulls with no splits qualify. Wide pulls alone cannot qualify.

Three close pulls of similar groups can also support a gold chain when
levels differ by at most one within each rank. Only observed compositions
without splits contribute. This applies to a whole, compact group. The
combined result never counts as another pull or extends to unseen levels.

**Sharing.** PR2 exports contain both radius profiles, including walk-bys, looting,
stealth and outdoor nearby-mob observations. Dungeon pack history, settings, the raw journal and excluded
observations stay local. PR1 imports still work. An invalid or oversized import
leaves the existing measurements intact. Older clients need an update to read PR2.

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

- Large hitboxes, patrols, and turns can reduce measurement accuracy.
- In dungeons, separate groups at similar distances can look identical.
  Missing nameplates or a staggered pull can also make the count too low.
  An empty label does not guarantee a single pull.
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
python tests/run.py --seeds
```

Releases are built by [BigWigsMods/packager](https://github.com/BigWigsMods/packager):
push a tag like `v1.0.0` and GitHub Actions uploads the zip to CurseForge and GitHub
Releases (see `.github/workflows/release.yml`). The icon is drawn by
`tools/make_icon.py`. To update the built-in starting data from real play, run
`/pr export` in game and `python tools/import_defaults.py "PR1:..."`.

For analysis, PullRadar keeps a quiet pull log (up to 300 entries including pulls, skipped pulls with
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
