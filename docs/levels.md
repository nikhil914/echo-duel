# Echo Duel levels (1.2.0)

The rival ladder grows from 8 rivals to 100 levels in 10 chapters of 10. This note
records how the levels are built and tuned, so they can be changed later without
hand-editing a hundred entries.

## Shape

| Chapter | Name | Levels | New twist |
|---------|------|--------|-----------|
| 1 | Apprentice Hall | 1-10 | none (the 8 original rivals, then Wren and Hollow Bell) |
| 2 | Lantern Docks | 11-20 | Head start |
| 3 | Glass Orchard | 21-30 | Short fuse |
| 4 | Salt Marsh | 31-40 | Narrow hand |
| 5 | Clocktower | 41-50 | Wide hand |
| 6 | Ember Wastes | 51-60 | Worn |
| 7 | Mirror Lake | 61-70 | Kindled |
| 8 | Storm Spire | 71-80 | mixes earlier twists, up to two per level |
| 9 | Hushed Vault | 81-90 | mixes earlier twists, up to two per level |
| 10 | The Last Hall | 91-100 | the original rivals return; The Last Echo is the final rival |

- Every 10th level is a chapter boss: gold border on the map, "Chapter boss" on the
  intro, and a "chapter cleared" line on the first win.
- Bosses of chapters 1 to 4 add a card to your deck (Mirror Ward, Bastion, Siphon,
  Silence), on top of the 7 cards the original rivals give.
- Levels 1-8 are the original rivals at the same index (level 8 was softened in the reward
  retune below), so stars in an existing save stay on the same rivals and level 9 opens for
  anyone who beat level 8.

## Twists

Twists only change how a duel starts; the round rules are the same everywhere.

| Twist | Setup |
|-------|-------|
| Head start | The rival starts with 1 echo on its track (2 from chapter 6). Support echoes are picked first, so it never opens with a free knockout. |
| Short fuse | 12 rounds (10 for a boss). If no one falls, the bigger health share wins. |
| Narrow hand | Both sides hold 3 cards. |
| Wide hand | Both sides hold 5 cards. |
| Worn | You start with 24 health. |
| Kindled | You start with one of your echoes already on the track. |

Each chapter from 2 to 7 uses its new twist on 7 of its 10 levels and replays an
older twist on the other 3, so a twist is taught on a few levels before it mixes in.
Every third level and each boss can add a second twist. A level never pairs the two hand
sizes, or Head start with Worn, since together they end a duel before you can answer.
The final rival always has Head start and Kindled: both sides open with echoes sounding.

## Rivals and difficulty

New rivals are built in `tools/make_data.gd` from three parts:

- **Chapter tables:** name, epithet, AI style and a deck template for each rival.
- **Deck templates:** 8 themes (blades, wall, tides, hush, cinder, leech, needle,
  storm), each a base deck plus up to 5 upgrades applied in order.
- **Tuning:** rival health, number of upgrades and AI skill per level, stored in
  `tools/level_hp.json`.

`tools/tune_levels.gd` writes the tuning. For each level it plays seeded duels with
an expert bot (the planner AI at full skill) and searches for the settings that put
the bot's win rate on the target curve:

- chapter 1 ends at 72% and 65% on its two tuned levels,
- a chapter opens near 90% (chapter 2) down to about 66% (chapter 10),
- dips and recovers through the chapter,
- and bottoms out at its boss, from about 52% down to about 32% for the final rival.

It moves health first. If a rival is still too easy at its health cap it upgrades
the deck; if it is still too hard at the health floor it uses a plainer deck and only
then lowers the AI's skill, never below 0.6. Guard-heavy decks get a lower health cap
so their duels do not drag on to the round limit, and bosses keep a health floor so
they read as bosses.

To change levels: edit the tables, run the tuner for the levels you touched, then
rebuild the data.

```sh
~/godot/godot --headless --path . -s tools/tune_levels.gd -- levels=24,25   # or from=8 to=99
~/godot/godot --headless --path . -s tools/make_data.gd
~/godot/godot --headless --path . -s tools/balance_bot.gd -- games=100 skill=1.0
```

## Tests

- `tests/unit/test_campaign.gd`: 100 levels in 10 chapters, the first 8 are the
  originals, every deck and opening card exists, twists arrive one chapter at a time,
  rewards, `data/ladder.tres` matches the generator and the tuning file, and duels
  start with each level's setup.
- `tests/unit/test_winnable.gd`: the expert bot wins every level within 30 seeded
  tries.
- `tests/unit/test_save.gd`: an old save with stars on the 8 original rivals opens
  level 9.

## Decks and tuning

Levels were tuned with the old growing deck (`LadderDef.player_deck_for`), which the tests and
tuner still use. Players now duel with their own 10 to 12 card deck. Until a player edits it,
each picked card goes in and pushes out the oldest card. Planner bot at skill 0.7, 24 duels on
every 7th level: the old deck won 38% on average, starting deck plus the first two rewards only
18%, and the newest-card rule 43%. That last rule is the default, so an untouched deck keeps
pace with the tuning.

## Card levels and the retune

Since 1.4.0 both sides play levelled cards. `LadderDef.reference_deck` is the deck a player who
never edits it holds by each level, at `CardLevels.expected` (level 1 to rival 20, level 2 to
rival 50, level 3 after), and rivals play their decks at that same level. Rival health from level
9 on was retuned against that pairing: mean distance from the target win rate is 0.040, against
0.029 before, and mean rival health is 26.5 (26.6 before). A player who spends Shards ahead of
the expected level gets an edge over the curve.

## Echo Powers and tuning

Levels are tuned without Echo Powers, so a power is an edge on top of the curve. Expert bot on
every 7th level from 9, 12 duels each, using a level 1 power the moment it is ready: no power
wins 54%, Amplify 62%, Freeze 71%, Rewind 49% (the bot fires Rewind blindly; a player times it).
The meter fills in time to use the power in about half of all duels.

## New cards (1.6.0)

Chapters 5 to 10 each bring two cards (`MakeData.NEW_CARDS`): the middle rival (slot 5) gives
the first and the boss the second. From the next chapter on, every other rival swaps one card of
its deck for one of them. The reference deck now replaces the oldest card of a new card's kind
(else the oldest card of its role, attack or defence), because replacing the plain oldest card
left late decks with one or two attacks and made level 64 a 10% wall. Retuned again: mean
distance from the target is 0.044 and mean rival health 28.7. Nine levels sit easier than their
target at the health cap (rivals 36, 48, 61, 63, 70, 74, 88, 89 and 99, most of them slow
"wall" or "leech" rivals with a lower cap); none is harder than its target by more than 0.13.

## Stars, double knockouts and the reward retune

Three changes make good play pay off more often. Figures are the expert bot without Echo Powers
over all 100 levels.

- **Stars:** two stars need 20% health left and three need 40% (30% and 60% before). The bot
  earns three stars in 23% of its wins, up from 9%.
- **Double knockouts:** when both sides fall in the same round, the one further below zero loses.
  Only an exact tie is a draw. Draws fall from 20% of duels to 3%.
- **Curve:** the targets moved up by 5 to 23 points and levels 9 to 100 were retuned to them. The
  Last Echo on level 8 went from 30 health and 0.9 skill to 29 and 0.7. The bot wins 77%, 75%,
  75% and 64% on levels 7 to 10, and 65% over the whole ladder (59% before).

Outliers: Thunderhead (80) sits about 14 points harder than its target, Squall (74) 13. Rivals 36,
61, 63, 70, 88, 89, 99 and a few others sit easier than theirs, most at their health cap.

## Gauntlet

A run is three rivals until the first clear and five from then on. Each win gives back 14 health
(`Gauntlet.REST`) before the boon. The bot, healing when low and levelling a card otherwise,
clears 31% of first runs with 10 rivals beaten, and 45% and 31% of full runs with 40 and 100
beaten (80 runs each).
