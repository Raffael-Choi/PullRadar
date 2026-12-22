# Changelog

## 1.2.0

- Show a plain count for a compact, stable group when all its speeds are hidden.
- Detect slow waves approaching a stationary player, including a final sprint.
- Recognize isolated stationary pairs that appeared at different times
  and converged in measured range as you approached.
- Check neighboring rows for interchangeable enemies before showing
  a four based on limited history or pooled level variations.
- Show a plain count for an isolated pair after one split if at least
  three independent close pulls in that room support it.
- Keep the same pair visible through brief range changes and doorways.
- Recognize familiar elite and normal enemies moving together at
  different speeds past stationary enemies.
- Hide a learned pair that switches partners among three enemies of
  the same level and rank.
- Recognize groups of four to seven running toward you before they stop.
- Keep a stationary front trio visible when a later row briefly overlaps it.
- Use earlier range separation to keep bystanders out of large dungeon
  groups as you approach.
- Withhold a gold chain when nearby enemies of the same rank make a
  learned group of five or more ambiguous.
- Keep a familiar front pair visible through brief range changes in a crowd.
- Use arrival time, range and rank to avoid splitting a compact four into
  two familiar pairs. Keep the four together during short movements inside it.
- Preserve observation time for the same stationary pair across doorways
  while checking the new room's local history.
- Log staggered dungeon pulls as one observation with the original forecast,
  wave sizes and timing. Record room changes during the approach.
- Recognize isolated dungeon pairs sooner, including parallel walkers
  that appear shortly before combat. Show a plain count for early estimates.
- Distinguish two stationary pairs that appeared in separate rows from a
  single group of four. Keep confirmed groups intact.
- Require repeated splits in a named room before rejecting a similar
  pair one level away. Keep direct evidence for the original pair.
- Avoid extending a gold chain across a gap to an unrelated enemy when
  a nearby plate disappears.
- Require additional evidence for large stationary groups. Recognize
  isolated pairs and familiar trios or quartets inside larger crowds.
- Apply local split evidence across a one-level change in one enemy.
  Record when nearby dungeon nameplates appeared to help review predictions.
- Recognize moving dungeon groups across small speed differences and
  staggered range crossings. Show groups that run in and stop together
  sooner, before combat starts.
- Use recent co-pulls to suggest a distant stationary partner for a
  runner in the same room. Skip ambiguous pairs and keep this estimate
  separate from gold-chain evidence.
- Learn recurring groups in Dire Maul and other dungeons with missing room
  names. Try alternate area labels and map IDs, and require stronger evidence
  when the location is imprecise.
- Combine compatible level variations for fully observed groups. Preserve
  stationary groups through brief changes in range without changing aggro
  distances or warning timing.
- Prefer two familiar neighboring groups over a loose match for one large
  pack. Learn their range order across separate pulls in the same room.
- Skip ambiguous substitutions and double pulls when learning. Retry
  missed corrections without removing later observations.
- Withhold unsupported high counts when several rows of enemies overlap.
- Keep known groups visible while new plates settle. Use recent range
  changes to distinguish neighboring packs with similar levels.
- Avoid counting exchanged enemies as two failed predictions. Repair
  earlier paired penalties when the saved pull history verifies the swap.
- Show a gold chain beside the count on nameplates and the extra bar
  for recurring dungeon packs. Check the evidence score in `/pr debug`.
- Learn group compositions across runs, allow a one-level variation
  within each rank and keep matching separated members. Reuse earlier
  pulls, learn from splits and include six initial Stratholme patterns.
- Keep confirmed dungeon packs visible when speeds become unavailable.
  A stationary majority can support an initial estimate after a longer
  observation. Record recent sightings locally even without a pull.
- Estimate dungeon groups from range changes, compact groups of stationary
  enemies, and local history of simultaneous pulls. Show the source in
  `/pr debug` and record the forecast before combat hides the label.
- Show dungeon counts before the distance bar fills. Recognize stationary
  packs sooner, keep the count when members start running at different
  speeds and distinguish learned groups standing beside each other.
- Give distant pack counts a faint empty bar. Allow late nameplates to
  settle into a group, avoid splitting a pack based on one previous pair
  and check enemy movement before treating range changes as shared motion.
- Match a late patrol member with help from two established members.
  Save a short local history of ranges and predictions before a pull.
- Expand the starting data from 68 to 101 outdoor pulls. Each new observation
  involved one normal mob that targeted the player directly.
- Keep plausible looting pulls in the separate loot model even when ordinary
  pulls have very little variation. The extra range still requires four observations.
- Learn separate outdoor and instance profiles. Distinguish elite observations,
  reduce the effect of outliers and avoid counting matching shipped samples twice.
- Ignore ambiguous group pulls and late threat confirmations. Only a complete
  range bracket can trigger a full bar, glow or warning.
- Track stationary mobs using range crossings and improve patrol and walk-by estimates.
- Suppress uncertain neighbor counts and record confirmed results in the local journal.
- Share both profiles and nearby-mob observations with PR2. Existing PR1 exports
  still import. Checksums and capacity checks protect stored data.
- Cancel pending observations when forgetting data, handle failed gathering casts,
  and normalize version notifications.

- **Mobs that come along.** A "+2" means two more enemies may join the fight.
  PullRadar learns the usual assist radius outdoors. Confirmed NPC pets and owners
  count each other separately at any distance, even in instances when the game
  exposes the relationship. Toggle the count with `/pr chain` or in the options.
- **Outdoor patrols.** Count enemies that cross range boundaries together on
  nameplates and the extra bar. Record passing formations in the local journal
  and keep confirmed patrol outcomes separate from assist distance estimates.
- Recognize staggered patrols by their crossing times and gaps. Use measurements
  from both legs of a turn to locate stationary groups. Remember repeated
  stationary encounters in the same area while they remain in the journal.
- Save the last displayed counts for each mob in simultaneous pulls, including
  party encounters and groups joining a fight already in progress.

## 1.1.0

- **New options window** (`/pr`, or left-click on the minimap button): an overview of what
  PullRadar learned, with a chart and your last pulls, and all settings with live previews.
- **Better bars:** larger, with the game's own texture and border and a soft glow when full.
  Choose texture (also those of your other addons), border, width and thickness, and show the
  yards left next to the bar if you like.
- **Extra bar** (`/pr hud`, off by default): a larger bar at a fixed place for the most
  dangerous mob, with its name and the yards left. Move it with `/pr move`.
- **Color-blind colors** (`/pr colors`): blue, white and orange.
- **Stealth:** pulls while you are stealthed are learned on their own. From four of them on,
  the bars use the shorter radius while you are stealthed.
- **Learns from walk-bys:** a mob that lets you pass shows that its radius is smaller. Counts
  little for now, because a wall between you looks the same.
- The pull log leaves out pulls by others in your group, which filled it in dungeons.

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
