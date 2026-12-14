# Echo Duel UI redesign (1.1.0)

Working brief and record for the 1.1.0 UI pass. It follows the same redesign
protocol used for the other games, with the template slots filled in for this one
and the parts written for puzzle boards adapted to a card duel.

## Brief

- **Game:** Echo Duel, an offline card duel where every card you play fires again
  for the next three rounds, so you plan what will still be echoing later.
- **Stack:** Godot 4.6.3, GDScript, Android (portrait, 1080 x 1920 canvas).
- **Monetization:** none. No ads, purchases, lives or timers.
- **Theme:** echoes and resonance. Rings spreading out from a card are the visual
  for "this comes back", used on the logo, the backdrop, card plays and echo fires.
- **Chapter theme (`N`):** every rival has its own colour; the duel backdrop, name
  and ladder row take it. There are 8 rivals, so no separate worlds.
- **Hint rule:** not used. A card duel has no single right move, so the hint
  economy becomes a help sheet reachable from the duel and a short coach in the
  first duel.

Hard limits kept: rules, card data, rival behaviour and existing tests are untouched;
new tests only add coverage. Art is drawn in code, the only font is Fredoka (OFL),
every string lives in `kit/strings.gd`, and CI is unchanged.

## Audit

| # | Where | Problem | Fix |
|---|-------|---------|-----|
| E1 | All buttons | Dark text on violet, about 3.6:1 contrast | White button text; primary, secondary and quiet button styles |
| E2 | All text | Fredoka loaded at its default weight 300, thin on a phone | Weighted `FontVariation`: 500 body, 600 to 650 headings |
| E3 | Every screen | Sizes and colours hard-coded per widget | Design tokens in `kit/ui.gd` (colour roles, type scale, spacing, radii, motion) |
| E4 | Cards | Card text 22 to 26 px, flavour text on hand cards about 8 sp | Card type 28 px and up; hand cards drop flavour text, the callout shows it for the picked card |
| E5 | Everywhere | Strings scattered through scripts | `kit/strings.gd` |
| E6 | Level select | Grid of numbers with rival names pushed in afterwards | Rival ladder: portrait, name, epithet, stars, reward card, current rival pulses, locked rows dimmed with the unlock rule |
| E7 | Before a duel | No way to see who you face | Rival intro: portrait, style, HP, deck make-up by kind, first-win reward card |
| E8 | Title | Text only; Play always opened the level grid | Drawn logo, Continue straight to the next rival, Rivals, How to play, gear for settings |
| E9 | Duel | Back left the duel at once, losing it | Pause sheet: Resume, How to play, Restart duel, Leave duel with a confirm |
| E10 | Duel | Round limit of 20 never shown | "Round 3 of 20" in the top bar |
| E11 | Duel | Always-on "pick a card" hint line | First-duel coach, four short steps, then gone; can be replayed from settings |
| E12 | How to play | A wall of text only reachable from the title | Numbered steps plus card kinds, also as a sheet from the duel's help button |
| E13 | Duel | No sign of what your echoes will do this round | "Your echoes this round" row with totals per kind |
| E14 | Duel | Clash labels overlapped the rings; empty middle | Tighter clash row; the callout carries the play-by-play |
| E15 | Duel | Play button read "..." during the replay | Pick a card, Play Jab, Tap to skip, Tap to continue |
| E16 | Results | Same plain sheet for win and loss | Win: defeated rival, stars fill one by one, rounds, HP left, damage dealt, new card. Loss: what happened, the rival's biggest blow, one tip; Try again is the main button |
| E17 | Settings | "Sound: On" buttons | Switch rows: sound, vibration, reduce motion, fast replays; replay first-duel tips; credits; privacy |
| E18 | Motion | No reduce motion | Turns off drifting rings, screen shake, sparks, portrait breathing and the ladder pulse; halves card pops |
| E19 | Accessibility | No names on drawn widgets; no keyboard | Names and descriptions on cards, echo slots, health bars, icon buttons, forecast and deck rows; callout read politely; keys 1 to 4 pick, Enter plays or skips, Esc pauses |
| E20 | Feel | One coin sound for everything | Sounds per kind (guard, break, charge, hush, heal), star sound, patterns for invalid, win and loss; pooled sparks (40 max, 1.2 s max) on hits |
| E21 | Rival portrait | Static | Breathes and blinks, flinches on hits, greys out when beaten |
| E22 | Save | Unversioned keys, fixed path | Version 2 with migration from 1, defaults for new keys, path settable for tests |

Template items adapted or left out:

- **Hint economy:** replaced by the help sheet and coach (see Brief).
- **Colour-blind mode:** not added as a toggle. Every card kind already has its own
  drawn icon, so kind never depends on colour alone.
- **Light theme, music volume:** left for a later pass; the game has no music.
- **Daily duel, share text, review prompt:** out of scope for a UI pass.

## Phases

1. Tokens, type, button styles, strings, icons and switches (E1 to E5).
2. Rival ladder, rival intro, title, save v2 and first-duel coach (E6 to E8, E11, E22).
3. Duel screen: top bar with pause and help, round limit, forecast, clash row,
   button states, keyboard (E9, E10, E12 to E15).
4. Results sheets (E16).
5. Sounds, haptic patterns, sparks, portrait life (E20, E21).
6. Accessibility names, settings, credits and privacy (E17 to E19).
7. Polish: screenshots, version 1.1.0 (code 2).

## Tests

- `tests/unit/test_save.gd`: defaults, reload, v1 migration, broken file,
  stars only going up, unlock order.
- `tests/unit/test_duel_summary.gd`: echo forecast totals and order, round tally,
  biggest hit per side, loss tips.

## Screenshots

`tools/screenshots.gd` renders every main screen with its own save file:

```sh
xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 540x960 \
  -s tools/screenshots.gd -- docs/screenshots/after
```

Before and after sets are in `docs/screenshots/`.
