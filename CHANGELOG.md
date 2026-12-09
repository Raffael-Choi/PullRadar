# Changelog

## 1.0.1

- Better starting values: the built-in data now holds 68 real pulls instead of 24, so a
  fresh install starts closer to the real radius (about 12 yd at equal level).
- The pull log no longer records pulls while you are already fighting (adds, chain pulls).
  They were most of the log and pushed the useful entries out.

## 1.0.0

First release for World of Warcraft: Forever.

- Bar on enemy nameplates that fills from green to red as you approach the aggro radius;
  full and pulsing means you are inside the radius.
- Learns the aggro radius from real pulls and from mobs that stay calm while you stand
  close, per level difference; nothing is learned while you are stealthed.
- Built-in starting data from real play, plus export and import of what was learned.
- Distance to about one yard by combining the game's 5-yard range checks with your own
  position; patrolling mobs are followed too. In instances, where your position is
  hidden, the timing of the 5-yard marks is used instead of the middle of the step.
- Learns in instances too: there the game hides whom a mob targets, so a pull waits a
  moment for you to show up on the mob's threat list.
- Optional warning sound and screen flash when a bar fills up (off by default).
- Optional "only target and mouseover" for less clutter (off by default).
- Optional line-of-sight fade for mobs hidden behind walls or hills.
- Debug window (`/pr debug`) showing measurements and why pulls were or were not learned.
- Quiet pull log in the saved variables for analysing odd values.
- Looting, opening chests and gathering: pulls then are kept apart, and the extra
  distance mobs notice you from while you loot is learned and added to the bars.
- Tells you when a newer version is out, once two other players in your group, raid or
  guild use it.
- Translations: German, French, Spanish, Italian, Portuguese, Russian, Korean and
  Chinese (simplified and traditional), with the game client's distance unit.
- Minimap button (LibDBIcon): left-click opens the options, right-click shows or hides
  the bars, drag to move.
- Options panel (Esc > Options > AddOns > PullRadar), addon menu entry and `/pr` commands.
