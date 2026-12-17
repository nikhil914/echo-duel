# Characters and battle effects: research and plan

Status: proposal, December 2026. Based on `feature/levels-100` (100 rivals, version 1.2.0).
Nothing here is built yet. The last section lists the choices to make before phase 1 starts.

## 1. Recommendation

Build the characters as **vector cut-out rigs drawn in code**, the same way
`view/rival_portrait.gd` and `view/card_art.gd` already draw, and grow the effects on top of
the existing `RingLayer`, tweens and one small flash shader.

- Each character is a tree of `Node2D` parts (body, head, face, headgear, two hands, prop).
  Every part draws itself with `_draw()`, and poses are short tweens on part position,
  rotation and scale. This is a light form of 2D bones, with no imported art.
- One look is a small data record (shape ids plus a palette). 100 rivals and the player's
  avatars all come from one part library, so each rival gets its own silhouette with no
  extra download size.
- Effects follow one beat pattern for every card: wind-up, travel, impact (with hit-stop),
  settle. A pure `FxPlan` turns the round's event list into timed beats, so timing can be
  unit tested and kept under a budget.
- Add a **Battle speed** setting (Normal, Fast, Instant) in place of the "Fast replays"
  toggle. Tap to skip stays.
- Reduce motion swaps motion for colour: no shake, knockback, hit-stop or flashes.

Why this one: it adds well under 1 MB to a 57 MB APK, matches the flat UI, stays crisp at
any screen density, runs headless for tests and screenshots, needs no outside artist, and
works for all 100 rivals at once. Painted art can still be added later, part by part, because the
rig keeps parts separate (see option B in section 6).

## 2. What the repo looks like today

| Area | Today | What characters and effects touch |
|---|---|---|
| `rules/duel.gd` | `play_round()` returns an ordered event list. Each event holds `side, card, echo, kind, power, amount, blocked, recoil, cancelled`. Phases: hush, guard, break, charge, attacks (strike, pierce, drain), mend. | Nothing changes. Every effect can be driven from this list, so rules, the AI, the balance bot and the 118 tests stay as they are. |
| `view/duel_view.gd` | Replays events with one tween: 0.2 s, rival reveal 0.45 s, then one step per event (`ROUND_TIME` 2.9 s split into steps of 0.22 to 0.38 s), halved by "Fast replays". Effects: echo slot flash, ring pulses, sparks, floating numbers, a 16 px stage shake when you are hit, a red flush on the rival portrait. | The replay loop becomes "run the beats from `FxPlan`". Effect code moves out into `view/fx/`. The layout gains a player bust. |
| `view/rival_portrait.gd` | 170 px bust drawn from shapes, 8 looks (apprentice, knight, blades, sage, veiled, iron, cinders, keeper). It breathes, blinks, flinches, and greys out when defeated. | Becomes the starting point for the rig. Its 8 looks map onto part sets, so levels 1 to 8 keep their faces. |
| Player | Only the word "You", an HP bar and badges. No picture. | New avatar with a choice of looks. |
| `view/ring_layer.gd` | Ring pulses and sparks (max 40), drawn in one `_draw()`. | Stays the particle engine. It gets shards, motes and streaks. |
| `kit/sfx.gd` | 13 synthesised tones plus haptic patterns. No audio files. | One sound per beat, still synthesised. CC0 sound packs are optional. |
| `kit/save.gd` | Save v2 with `reduce_motion` and `fast_replay`. | New keys: `avatar`, `avatar_color`, `battle_speed`. `fast_replay = true` maps to Fast. |
| `rules/duelist_def.gd`, `tools/make_data.gd` | Rivals have `color` and `look` (0 to 7). New rivals get `look = (level * 3 + chapter) % 8` and a hue from their chapter. | `look` becomes a full `CharacterLook` (parts plus palette), written per rival in the chapter tables. |
| `main.gd` | Portraits on the ladder rows, the rival intro and the results. | All use the rig, with idle motion off for thumbnails. |
| `tools/screenshots.gd`, `tools/test.sh` | Screenshots run under xvfb with opengl3. `test.sh` fails on any engine warning. | Add an effects contact sheet: frames at fixed beat times. |
| Layout | 1080 x 1920 portrait, `canvas_items` stretch, `expand` aspect. Rival header, rival track, clash (two 230 x 300 cards and a callout), your track, your row, forecast, hand, play button. | Space is tight. The rival bust grows from 170 to about 240 px, and your bust (about 200 px) replaces the "You" tag. The clash strip is where shots fly. |

The brief said neither side has a picture. Rivals do have a small drawn bust. It is a good base,
but it has no arms, no props, no poses beyond a flinch, and only 8 looks for 100 rivals,
told apart by tint alone.

## 3. What comparable games do

| Game | How the sides are shown | Card play and hits | What to take |
|---|---|---|---|
| Hearthstone | A hero portrait at each end of the board, with speech-bubble emotes. 21 of its 28 emote triggers fire on their own, for errors, thinking time and so on ([emotes](https://hearthstone.wiki.gg/wiki/emote)). | Spells have key beats, the cast and the hit, and the sound team scores those beats with fixed timing ([sound team](https://hearthstone.blizzard.com/en-us/news/23964694)). Custom effects are kept for special cards, and many cards share stock effects ([VFX team](https://outof.games/hearthstone/1178-why-the-hearthstone-animations-have-stepped-up-a-notch-recently)). | Portraits that react on their own. A cast beat and a hit beat. Shared effects for each card kind, with a few special ones. |
| Marvel Snap | No avatar. The cards are the characters, with 3D effects that break out of the frame ([art of Snap](https://www.marvel.com/articles/games/inside-the-art-of-marvel-snap)). | Battles last minutes. Snapping triggers a light show and haptics. There is a 60 fps setting ([Apple: Behind the Design](https://developer.apple.com/news/?id=sosm2p7q)). | Big effects can still fit in a short match. Use haptics. Make 60 fps the goal. |
| Legends of Runeterra | Champions live on cards and level up with a full-screen moment. | Attack lanes, with clear back-and-forth hits. | Save the full-screen moment for rare events (here: the KO and a three-echo resonance). |
| Pokemon TCG Live | 3D avatars with face, hair, outfit and accessories. Poses play at match start and on a win, and the loser gets no pose. Emotes slide the avatar on screen ([Bulbapedia](https://bulbapedia.bulbagarden.net/wiki/Pok%C3%A9mon_TCG_Live)). | Attacks look different by energy type. A knockout gets a red burst across the zone. | Pick an avatar from parts. Give it a start pose and a win pose. Colour effects by type, which here means card kind. |
| Slay the Spire | Animated 2D characters (Spine rigs), the player on the left facing enemies on the right. | Short lunges, hit flashes and damage numbers. The game lets you turn off screen shake and flashes ([accessibility list](https://www.familygamingdatabase.com/accessibility/Slay+the+Spire)). | Short lunges, not long cutscenes. Shake and flash switches. |
| Clash Royale | The King in his tower, with emotes as the only chat, which kept the community less toxic ([Game Developer](https://gamedeveloper.com/design/breaking-down-supercell-s-next-hit-clash-royale)). | Chunky, readable units. All play happens in the lower three quarters of the screen. | Big simple shapes and a few short reactions read best on a phone. |
| Monster Train | Unity, 2D characters stacked on the train floors ([Wikipedia](https://en.wikipedia.org/wiki/Monster_Train)). | Combat with a speed setting. | Players expect a way to speed up combat. |

Game feel sources:

- **Hit-stop.** Sakurai calls the freeze on impact crucial. It grows with damage, has a hard
  cap, and is shorter for projectiles ([Sakurai column](https://sourcegaming.info/2015/11/11/thoughts-on-hitstop-sakurais-famitsu-column-vol-490-1/)).
- **Screen shake and small touches.** "The Art of Screenshake" shows how 30 small tweaks
  change how a game feels, including shake that pushes against the direction of fire
  ([Game Developer](https://gamedeveloper.com/design/vlambeer-co-founder-shares-advice-on-building-better-action-games)).
- **Accessibility.** Give players a switch or a slider for shake and similar camera effects
  ([Xbox XAG 117](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/117)).
  Allow no more than three flashes, and no more than three red flashes, in any one second
  ([WCAG 2.3.1](https://www.w3.org/WAI/WCAG22/Understanding/three-flashes-or-below-threshold.html)).

## 4. Characters

### 4.1 How a character is built

- **Parts:** body (outfit), head shape, face (eyes and mouth), headgear, two floating hands
  (Rayman style: no arms to rig, and they read well at small sizes), one prop, and an
  optional aura.
- **Palette:** a main colour, a dark colour and an accent, all taken from the rival's
  `color`. Every part gets a 4 px dark outline so it stays readable at the 120 px ladder size.
- **Poses:** idle (breathe, blink, hands bob), wind-up, attack (lunge toward the foe),
  cast (hands up, glow), guard (prop raised), hurt (flinch, then a bigger stagger for
  hits of 6 or more), drained (leans in), heal (eyes closed, shoulders drop), win, lose
  and KO.
- **Speech bubble:** short text lines at three moments: the intro, the first time the
  character drops below half health, and the end of the duel. No voice, so no audio files
  and nothing to translate twice.
- **Archetype motion:** the AI style picks the body language. Brawlers lunge further and
  bounce, wardens lean back and plant, planners float and gesture.

### 4.2 The player's avatar

Pick it on the first launch (one screen, can be skipped) and change it any time in
Settings. Six looks and eight colours give 48 combinations. More come from stars: one new
part at every chapter boss. No purchases.

| Look | Silhouette | Prop | Win pose | Lose pose |
|---|---|---|---|---|
| Wanderer | Deep hood, glowing eyes | Walking staff with a ring | Plants the staff, and rings spread out | Hood drops over the eyes |
| Tinker | Goggles pushed up, round head | Tuning fork | Strikes the fork and the note rings | Goggles slip down crooked |
| Bard | Feathered cap | Small hand bell | Rings the bell above the head | Bell gives a dull clunk |
| Squire | Open-face helm | Round buckler | Raises the buckler | Sits down on the buckler |
| Wisp | Flame-shaped head, no neck | Floating orb | Spins and the orb flares | Flame shrinks to an ember |
| Masked | Plain oval mask with one painted ring | Folded fan | Snaps the fan open | Mask tilts and cracks |

Your bust faces up the screen toward the rival, in three-quarter view, so the two sides
read as facing each other on a portrait phone.

### 4.3 Chapter looks

Each chapter has a shared palette, a motif drawn faintly behind the board, and a family of
parts, so rivals from one chapter belong together but each still reads apart.

| Ch | Name | Palette | Backdrop motif | Part family |
|---|---|---|---|---|
| 1 | Apprentice Hall | Sky blue, chalk | Practice rings on a floor | The 8 original looks, plus a student and a bell |
| 2 | Lantern Docks | Amber, deep blue | Swaying lanterns, water lines | Caps, coats, ropes, lanterns |
| 3 | Glass Orchard | Leaf green, glass teal | Hanging glass fruit | Shears, glass lenses, leaf crowns |
| 4 | Salt Marsh | Olive, grey mist | Reeds and slow ripples | Waders, wide hats, nets, wisps |
| 5 | Clocktower | Brass, walnut | Turning gears | Gear crowns, monocles, keys, pendulums |
| 6 | Ember Wastes | Rust, ash | Drifting embers | Scarves, horns, coal, wraps |
| 7 | Mirror Lake | Silver, ice blue | Mirrored horizon | Shells, masks, skates, crescents |
| 8 | Storm Spire | Violet, electric cyan | Lightning far off | Spiked hair, capes, lances |
| 9 | Hushed Vault | Ink, parchment | Shelves and seals | Veils, quills, seal stamps, books |
| 10 | The Last Hall | White, gold, echo violet | Every motif, faded | The originals in finer, gilded versions |

### 4.4 Roster (100 rivals)

Look gives the 2 or 3 parts that make the silhouette. Manner sets the reactions: what the
rival does when hit hard, and how it takes a win or a loss. Deck themes from
`tools/make_data.gd` are in brackets.

**Chapter 1: Apprentice Hall**

| # | Rival | Look | Manner |
|---|---|---|---|
| 1 | Pip, the Apprentice | Pointed apprentice cap, big eyes, wooden practice sword | Eager. Squeaks when hit. Wins with a jump; loses by dropping the sword. |
| 2 | Marrow, Hedge Knight | Visor helm with one red plume, hedge-leaf shield | Proper. Salutes after a block. Bows on a loss. |
| 3 | Vesper, of the Twin Blades | Mask band across the eyes, two crossed blades behind | Show-off. Spins the blades on a win; sheathes them sharply on a loss. |
| 4 | Oro, the Patient | Topknot, round beard, hourglass | Calm. Turns the hourglass on each echo; never flinches more than a blink. |
| 5 | Sable, the Quiet Hand | Hood and veil, one finger raised | Silent. Every Hush comes with a "shh" gesture. Bubbles are just "…". |
| 6 | Grist, Iron Wall | Box helm with an eye slit, tower shield | Stubborn. Barely moves when hit; slow nod on a loss. |
| 7 | Ember, Queen of Cinders | Flame crown, smouldering cape | Proud. Laughs on big hits she lands; her crown gutters on a loss. |
| 8 | The Last Echo, Keeper of Rounds | Eyeless mask with ring halos | Eerie. Rings ripple out of the mask on every action. |
| 9 | Wren, the Understudy | Theatre cap, script scroll | Nervous. Checks the script when hit [tides]. |
| 10 | Hollow Bell, Warden of the Hall (boss) | Bell-shaped helm, rope sash | Solemn. Tolls when hit; the toll gets deeper as health drops [wall]. |

**Chapter 2: Lantern Docks**

| # | Rival | Look | Manner |
|---|---|---|---|
| 11 | Tallow | Wick-shaped hair, candle snuffer | Fidgety. Trims the wick after each attack [blades]. |
| 12 | Brine | Knit cap, anchor shoulder | Gruff. Shrugs off light hits [wall]. |
| 13 | Moth | Antennae, paper lantern | Dreamy. Drifts toward the light when charging [tides]. |
| 14 | Corra | Bandana, coiled rope | Quick. Rope-flicks every Pierce [needle]. |
| 15 | Quill | Visor cap, ledger | Fussy. Ticks the ledger when a hush lands [hush]. |
| 16 | Gannet | Beak hood, whistle | Loud. Whistles on a win [cinder]. |
| 17 | Ferro | Chain scarf, padlock | Grim. Rattles the chain on a Drain [leech]. |
| 18 | Lumen | Ferryman's hat, pole lamp | Kind. Tips the hat when you win [storm]. |
| 19 | Kestrel | Spyglass, scout feather | Sharp. Points out your guard before a Break [blades]. |
| 20 | Harrow, Lantern Admiral (boss) | Bicorne, lantern epaulettes | Commanding. Lanterns blaze on charge [storm]. |

**Chapter 3: Glass Orchard**

| # | Rival | Look | Manner |
|---|---|---|---|
| 21 | Pell | Leaf cap, apple in hand | Cheeky. Takes a bite when healing [blades]. |
| 22 | Sorrel | Grafting knife, vine sleeve | Patient. Vines creep on each Drain [leech]. |
| 23 | Vitri | Glass mask, blowpipe | Fragile. Cracks show as health drops [tides]. |
| 24 | Bram | Thorn crown, bark shield | Prickly. Thorns flare on block [wall]. |
| 25 | Alder | Pruning shears, apron | Neat. Snip sound on each Pierce [needle]. |
| 26 | Kiln | Clay helmet, little torch | Excitable. Hops on big hits [cinder]. |
| 27 | Dew | Basket, droplet earrings | Shy. Hides behind the basket when hit [hush]. |
| 28 | Hask | Husk armour, straw beard | Creaky. Sheds straw on each hit [wall]. |
| 29 | Opal | Stacked lenses | Curious. Lenses flip down on charge [storm]. |
| 30 | The Gardener (boss) | Glass watering can, wide sun hat | Gentle and eerie. Glass blossoms open on echoes [tides]. |

**Chapter 4: Salt Marsh**

| # | Rival | Look | Manner |
|---|---|---|---|
| 31 | Reedling | Reed crown, flute | Playful. Toots on each echo [tides]. |
| 32 | Murk | Mud mask, dripping hands | Slow. Hits sink in with a squelch [leech]. |
| 33 | Heron | Long beak hat, stilts | Graceful. Single-leg pose on block [needle]. |
| 34 | Silt | Goggles, mud-caked shovel | Scrappy. Flings mud on Strike [blades]. |
| 35 | Fen | Wisp lantern on a hook | Sly. The wisp darts off on Hush [hush]. |
| 36 | Brack | Hard hat, salt pick | Steady. Hums while guarding [wall]. |
| 37 | Sedge | Woven hat, basket | Busy. Weaves while charging [storm]. |
| 38 | Mallow | Brewer's cap, ladle | Jolly. Sips on each heal [leech]. |
| 39 | Tern | Sea-bird hood, flare | Alert. Flare pops on big hits [cinder]. |
| 40 | Old Mire (boss) | Crown of roots, bog lantern eyes | Ancient. The swamp rises behind her as health drops [leech]. |

**Chapter 5: Clocktower**

| # | Rival | Look | Manner |
|---|---|---|---|
| 41 | Tock | Clock-face head, one hand | Twitchy. Ticks on every beat [blades]. |
| 42 | Rivet | Brass helm, rivet gun | Loyal. Salutes on block [wall]. |
| 43 | Gimbal | Spinning rings around the head | Balanced. Tilts, never falls [tides]. |
| 44 | Spindle | Thread crown, spindle | Calm. Unspools on echoes [storm]. |
| 45 | Chime | Bell earrings, mallet | Bright. Chimes on each Pierce [needle]. |
| 46 | Latch | Keyring, lock-plate mask | Sneaky. Locks your slot on Hush [hush]. |
| 47 | Ratchet | Wrench, cog shoulder | Hot-headed. Cranks up on charge [cinder]. |
| 48 | Verge | Pendulum staff | Swaying. Swings on Drain [leech]. |
| 49 | Dial | Monocle with a dial | Reads you. Raises the monocle on your big plays [tides]. |
| 50 | The Horologist (boss) | Gear crown, many-armed clock behind | Precise. Gears speed up as health drops [storm]. |

**Chapter 6: Ember Wastes**

| # | Rival | Look | Manner |
|---|---|---|---|
| 51 | Ash | Wrapped face, dune cloak | Weary. Shakes off ash when hit [blades]. |
| 52 | Flint | Spark goggles, flint stones | Gleeful. Sparks on Strike [cinder]. |
| 53 | Scoria | Rock-plate shoulders | Heavy. Rocks crack off on Break [wall]. |
| 54 | Pyre | Monk hood, censer | Serene. Smoke rings on Hush [hush]. |
| 55 | Char | Coal sack, sooty grin | Cheerful. Leaves soot puffs [needle]. |
| 56 | Sirocco | Sand mask, billowing scarf | Restless. Scarf whips on charge [storm]. |
| 57 | Clinker | Slag helm, half-melted shield | Stoic. Drips when hit [leech]. |
| 58 | Tinder | Matchstick hair, flint gloves | Reckless. Burns itself on recoil and laughs [cinder]. |
| 59 | Mirage | See-through outline, shimmer | Tricky. Fades and reappears on block [tides]. |
| 60 | Kiln Mother (boss) | Furnace body, molten crown | Fierce. The furnace door opens on big hits [cinder]. |

**Chapter 7: Mirror Lake**

| # | Rival | Look | Manner |
|---|---|---|---|
| 61 | Ripple | Wave hair, ankle bells | Light-footed. Ripples on Pierce [needle]. |
| 62 | Halcyon | Kingfisher crest, dagger | Fast. Dives on Strike [blades]. |
| 63 | Nacre | Shell helm, pearl shield | Guarded. Shell snaps shut on block [wall]. |
| 64 | Lull | Sleep cap, half-closed eyes | Drowsy. Yawns on Hush [hush]. |
| 65 | Shade | Your mirror image, inverted colours | Mimic. Copies your last pose [tides]. |
| 66 | Sheen | Ice skates, frost scarf | Proud. Spins on a win [cinder]. |
| 67 | Mere | Reed crown, still-water robe | Quiet. Hardly ripples when hit [leech]. |
| 68 | Prism | Crystal head, light beams | Dazzling. Splits light on charge, capped by the flash limit [storm]. |
| 69 | Wane | Crescent moon hood | Wistful. Dims as health drops [hush]. |
| 70 | Stillwater (boss) | Perfect mirror mask, glass cloak | Unbroken. The mask cracks at half health [wall]. |

**Chapter 8: Storm Spire**

| # | Rival | Look | Manner |
|---|---|---|---|
| 71 | Arc | Spark crown, copper rod | Jittery. Crackles on every echo [needle]. |
| 72 | Gale | Wind-swept hair, fan blades | Breezy. Whooshes on Strike [blades]. |
| 73 | Nimbus | Cloud body, crook staff | Soft. Rains on heal [storm]. |
| 74 | Squall | Rain hood, lance | Fierce. Charges in on Strike [cinder]. |
| 75 | Cirrus | Feather helm, high tower shield | Aloof. Looks down on weak hits [wall]. |
| 76 | Bolt | Courier cap, lightning satchel | Hasty. Zips on Pierce [needle]. |
| 77 | Zephyr | Silk mask, soft slippers | Gentle. A whisper of wind on Hush [hush]. |
| 78 | Torrent | Wave helm, trident | Relentless. Floods on Drain [leech]. |
| 79 | Halo | Ring of clouds, still eye | Watchful. The eye opens on big plays [tides]. |
| 80 | Thunderhead (boss) | Storm-cloud mane, crown of bolts | Booming. Lightning frames the board as health drops [storm]. |

**Chapter 9: Hushed Vault**

| # | Rival | Look | Manner |
|---|---|---|---|
| 81 | Mute | Stitched-mouth mask, ghost tail | Silent. Bubbles show only symbols [hush]. |
| 82 | Whisper | Paper hood, turning pages | Soft. Pages flutter on echo [tides]. |
| 83 | Cipher | Lock mask, code wheel | Precise. Wheel turns on Hush [wall]. |
| 84 | Vellum | Scroll mantle, seal ring | Formal. Stamps a seal on block [leech]. |
| 85 | Hollow | Empty hood, stolen echo rings | Thief. Grabs at your track on Hush [needle]. |
| 86 | Tacit | Blank face, folded hands | Unreadable. No reaction until half health [hush]. |
| 87 | Warding | Vault-door shield, key helm | Dutiful. The door slams on block [wall]. |
| 88 | Murmur | Reading lamp, spectacles | Absorbed. Reads aloud as it charges [storm]. |
| 89 | Rune | Glowing glyph mask | Volatile. Glyphs burn on Strike [cinder]. |
| 90 | The Curator (boss) | Gloved hands, glass case of echoes | Collector. Puts your hushed echoes in the case [hush]. |

**Chapter 10: The Last Hall**

| # | Rival | Look | Manner |
|---|---|---|---|
| 91 | Pip, the Master | Pip's cap, gilded, real sword | Grown up. Same jump on a win, now with a flourish [blades]. |
| 92 | Marrow, Knight Errant | Battered helm, travel cloak | Worn. Salutes, then charges [wall]. |
| 93 | Vesper, of a Thousand Blades | Ring of floating blades | Flashy. Blades orbit faster as health drops [blades]. |
| 94 | Oro, the Inevitable | Hourglass halo | Unhurried. Sand pours on every echo [tides]. |
| 95 | Sable, the Silent Storm | Veil with stormlight | Silent and stormy. Thunder with no sound on Hush [hush]. |
| 96 | Grist, Unmoving Mountain | Mountain helm | Immovable. Knockback scaled to zero [leech]. |
| 97 | Ember, Queen of the Inferno | Blazing crown, wings of flame | Blazing. The background warms as she charges [cinder]. |
| 98 | Wren, Leading Role | Star cape, no script | Confident now. Bows to you on your win [tides]. |
| 99 | Hollow Bell, Tolling Again | Cracked bell helm, glowing crack | Final warning. Tolls the round count [wall]. |
| 100 | The Last Echo, Unbound (final) | Mask shattered, pure rings | Vast. Its echoes play as ghosts of every earlier boss [storm]. |

Writing the 100 bubble lines (intro, half health, end) is part of phase 4. Each line stays
under 40 characters.

## 5. Effects for each card kind

### 5.1 One beat pattern

Every action is wind-up, travel, impact, settle. Times are at Normal speed.

| Beat | Time | What happens |
|---|---|---|
| Wind-up | 80 to 120 ms | Character pose. The source card or echo slot glows and rings out. |
| Travel | 90 to 180 ms | A shot crosses the clash strip in the kind's colour and shape. Nothing travels for self effects (Guard, Charge, Mend). |
| Impact | 0 to 120 ms of hit-stop | The board freezes for 40 + 8 x damage ms, at most 120 ms. Then a target flash, knockback, sparks and the number. |
| Settle | 150 to 250 ms | Bars and badges ease to the new value and the pose relaxes. The next action's wind-up starts here, so beats overlap. |

A round runs on a budget, not a fixed step. Overlap shrinks the gaps when a round has many
events, so even a round with 8 echoes fits in about 3.5 s at Normal. A unit test checks that
every round stays inside the budget.

### 5.2 Card kinds

| Kind | Wind-up | Travel | Impact | Settle | Sound | Haptic |
|---|---|---|---|---|---|---|
| Hush (grey-blue) | Finger to lips, hands close | A soft ring that shrinks inward and drifts to the foe's newest echo | Rings collapse into the slot. A "mute" stamp lands, the slot greys, and a crack runs through the echo card. No shake. | The hushed echo dims to 40% | Falling filtered tone, then quiet | none |
| Guard (blue) | Prop raised | none | A hex shield blooms in front of the owner. Its thickness grows with the amount and the badge ticks up. | The shield hums faintly for the rest of the round | Bright "ting" | 10 ms |
| Block (Guard against an attack) | none | The attack shot arrives | The shield flashes, cracks for each point blocked and deflects sparks off to the side. The defender slides back 4 px with no hit-stop. The shield shatters when guard reaches 0. | The badge counts down | "Clang", pitched by the amount blocked | 15 ms |
| Break (yellow) | Hammer pull-back | A wedge spins across | It hits the shield, which shatters into 8 to 14 shards. 40 ms hit-stop. With no guard to break, the wedge bounces off and shows 0. | Shards fall and fade | Glass crunch | 20 ms |
| Charge (cyan) | Hands cup together | Motes spiral in from the edges | An aura ring wraps the character. Its brightness steps up with the amount, and the hands glow. | The aura stays for the round, and this round's attacks show it in their trail | Rising tone | none |
| Strike (red) | Lunge back | A slash arc flies, 140 ms | Hit-stop. The target flashes white for 60 ms, gets knocked back 10 to 28 px by damage, shakes (when you are hit), throws sparks and shows a red number. | Stagger pose, and the HP bar drains with a lagging ghost bar | Noise burst plus a low thump | 40 ms, 60 ms if 6 or more |
| Pierce (orange) | Narrow aim, eyes glint | A thin streak in 90 ms. It ignores the shield, which ripples but does not flash. | 30 ms hit-stop, a puncture spark on the far side, a small knockback | The streak fades out over 200 ms | Sharp "tsk" | 30 ms |
| Drain (pink) | Open hand | Strikes like Strike, a bit softer | Hit as Strike. Then 3 to 6 orbs, one per 2 damage dealt, arc back to the attacker's HP bar in 300 ms. | The heal number rises on the drainer | Hit sound, then a slurp up | 30 ms |
| Mend (green) | Eyes close | none | Green motes rise around the owner, a soft glow pulses and the HP bar fills with a shimmer. When already full, grey motes and the word "Full". | Shoulders relax | Warm two-note chime | none |
| Recoil (Wildfire) | none | none | Embers burst on the attacker, a short orange tint and a small flinch | none | Crackle | 20 ms |

### 5.3 Echoes

Echoes are what makes the game different, so they get their own look.

- **Ghost actor:** when an echo fires, a see-through copy of the character (60% alpha,
  echo violet) steps out from the echo slot and does the action. The real character stays
  in idle, so you can see at a glance that it was an echo and not the new card.
- **Age:** the echo just played is at 0.9 scale, the oldest at 0.7 and fainter. The slot
  gives off its rings first (as today).
- **Resonance:** when the played card and an echo of the same kind fire in one round, the
  rings sync and the second effect gets one extra ring and 20% more sparks. Three or more
  attacks in one round give the last one a bigger beat: a 1.5x hit-stop cap and a stronger
  flash on the target, still within the flash limit.
- **Hushed echo:** the ghost starts to step out, freezes and breaks into rings that fall
  inward.

### 5.4 Duel bookends

- **Intro:** both busts slide in, the rival's intro bubble shows, and the rings meet in
  the middle. About 1.2 s, and a tap skips it.
- **Reveal:** your card flies from the hand to the clash slot, and the rival's card flips
  (as today) with a short wind-up from the rival's bust.
- **KO:** 200 ms hit-stop, then 400 ms at 0.3x speed. The loser's bust breaks into rings
  and the winner does the win pose. The end-of-duel bubble shows on the results sheet.

### 5.5 Speed and skipping

| Setting | Effect |
|---|---|
| Normal | Full beats, about 2.5 to 3.5 s per round |
| Fast | All times x 0.55. Hit-stop is capped at 50 ms and ghost actors are skipped (slots still ring). |
| Instant | No replay. Badges, bars and floating totals update at once, with a short summary in the callout. |

Tap anywhere during a replay still skips to the end of the round, as `skip_animation()` does
today. "Fast replays" set to on carries over as Fast.

### 5.6 Reduce motion and flashing

- With Reduce motion on: no shake, knockback, hit-stop, slow motion, ghost movement or
  sparks. Effects become colour fades and static icons, and numbers fade in place.
- A flash limiter in the FX layer allows at most 3 flashes per second, never a full-screen
  flash, never a saturated red flash, and keeps each flash to the character area, well
  under a quarter of the screen. It is a hard limit in code, and a unit test checks it.
- New setting: **Screen shake** (on or off), apart from Reduce motion, as XAG 117 asks.
- Text never moves while you need to read it: the callout and the numbers stay put.

## 6. Tech options

APK size today: 57 MB (v1.1.0 debug APK, mostly the engine). "Mid-range" here means a
2020 to 2022 Android phone on the GL Compatibility renderer, at 60 fps.

| Option | How | Effort | APK added | Mid-range cost | Fit |
|---|---|---|---|---|---|
| **A. Vector cut-out in code (recommended)** | `Node2D` parts drawn with `_draw()`, posed by tweens. One canvas shader for the white flash. Particles from `RingLayer`, or `CPUParticles2D` where needed. | Medium: about 5 PRs | under 1 MB | Low. Parts only redraw while they move. Two busts come to about 60 to 100 polygons. | Matches the flat UI. Works for 100 rivals. Headless screenshots work. |
| B. 2D bones with painted parts | `Skeleton2D`, `Bone2D` and `Polygon2D` with textures ([Godot 2D skeletons](https://docs.godotengine.org/en/stable/tutorials/animation/2d_skeletons.html)). Parts from CC0 packs, for example [modular vector characters](https://opengameart.org/content/free-cc0-modular-animated-vector-characters-2d) or [Kenney modular characters](https://kenney.nl/assets/modular-characters), or a paid artist. | High, and painting 100 rivals needs an artist | 3 to 10 MB | Low to medium. Watch texture memory: a small PNG still takes full size in VRAM ([forum](https://forum.godotengine.org/t/why-is-a-50kb-png-spritesheet-using-over-18-mib-of-video-ram/6887)). | Looks richer, but CC0 parts clash with the flat UI unless restyled. A good upgrade path on top of A. |
| C. Frame-by-frame sprite sheets | `AnimatedSprite2D` | Very high for 100 rivals and 9 poses | 20 to 80 MB | Medium to high VRAM | Not realistic at this scale. |
| D. Pre-rendered 2.5D | Render 3D models in Blender to sheets | High, plus Blender in the pipeline | 20 to 60 MB | Like C | Same size problem as C. |
| E. Light 3D | Low-poly rigged CC0 models in a `SubViewport` | High | 5 to 15 MB | Medium to high: shader compile hitches on first use, plus heat | Clashes with the flat 2D UI. |
| Spine | Spine editor plus a runtime | Medium, but the runtime has to be built into the engine | 1 to 5 MB | Low | The runtime licence needs a Spine editor licence ([licence](https://raw.githubusercontent.com/EsotericSoftware/spine-runtimes/master/LICENSE)), which is a paid tool. It also adds a custom engine build. Skipped. |

Shared notes:

- **Particles:** keep `RingLayer`, which draws all sparks in one call, as the main particle
  engine. Use `CPUParticles2D` only if a shape needs it. GPU particles on the Compatibility
  renderer can stall the first time they compile, so warm any shader during the duel
  intro.
- **Assets and licences:** option A needs no art files. If B or sounds are added later,
  use CC0 only (for example Kenney's packs, which are
  [CC0](https://kenney.nl/assets/particle-pack)), list each pack in
  `third_party/LICENSES.md`, and ship no font or art under non-commercial terms.
- **Offline:** everything is local. No ads, analytics or downloads.
- **60 fps:** budget 4 ms a frame for effects on mid-range phones. Cap sparks (40 today,
  80 at most). Redraw only parts that are moving. Add no full-screen alpha layers.
  Check with Godot's monitors on a real device.
- **Headless screenshots:** `tools/screenshots.gd` already runs under xvfb. Add an FX
  contact sheet that pauses the replay at each beat of a scripted round and saves one PNG
  for each card kind, for PR review. CI stays ubuntu only.
- **Tests:** `FxPlan` is pure, so these can be unit tested: every kind has a recipe,
  round time stays under budget at every speed, Instant has no beats, Reduce motion has no
  shake, hit-stop or flash, and the flash limiter holds. Character looks are data, so a test
  checks that every rival has a valid, unique look.

## 7. Phased plan (one PR each)

Each phase has its own PR, tests, screenshots and a review. Nothing merges without
Nikhil's yes.

| Phase | PR | Contents | Done when |
|---|---|---|---|
| 0 | This one | This report | Nikhil picks the option and the first phase |
| 1 | Characters | `view/character/` rig and part library. Player avatar (6 looks x 8 colours) with a picker in Settings and on first launch. The rival portrait becomes a rig using the 8 original looks. Idle, hurt, win and lose poses. Your bust in the duel. Save keys. | The duel shows two characters that react. Tests and screenshots pass. |
| 2 | Effects core and speed | `FxPlan` and the beat runner, hit-stop, the flash shader and limiter, knockback, scaled shake, a Screen shake switch, Battle speed (Normal, Fast, Instant), Reduce motion paths. Strike, Pierce, Drain, Guard, block and Mend. | Every attack and defence has its effect. Budget and safety tests pass. |
| 3 | Echo effects | Hush, Break, Charge, recoil, ghost actors, resonance, intro, reveal and KO | All 8 kinds and echoes are done, with the FX contact sheet in the PR |
| 4 | 100 rivals | `CharacterLook` for each rival in `make_data.gd`, chapter palettes and backdrops, bubble lines, portraits on the ladder, intro and results | Each of the 100 rivals has its own look. Data tests pass. |
| 5 | Sound and polish | One synthesised sound for each beat, haptics tuning, a performance pass on a real phone, release notes for 1.3.0 | 60 fps on a mid-range phone and a ready release build |

Phases 1 to 3 change only `view/`, `kit/` and `main.gd`. Phase 4 also changes
`tools/make_data.gd`, `rules/duelist_def.gd` and `data/ladder.tres`. That data is on
`feature/levels-100`, so phase 4 needs PR #4 merged first, or has to be built on top of it.

## 8. Risks

| Risk | Mitigation |
|---|---|
| Characters drawn in code look plain | Strong silhouettes, outlines, a palette per chapter and props that move. Because the rig keeps parts separate, a painted part can replace a drawn one later (option B). |
| Duels get slower | A round budget with a unit test, overlapping beats, Fast and Instant speeds, tap to skip |
| Not enough room on short phones | The busts shrink with the layout's minimum size. Check at 16:9 and at 20:9. |
| Photosensitivity or motion sickness | Flash limiter, Screen shake switch, Reduce motion, no full-screen or red flashes |
| Frame drops on old 32-bit phones (armeabi-v7a is still exported) | Redraw only what moves, cap particles, test on a real device in phase 5, and a lighter effects path |
| Effects that don't match the result | Effects are driven by the same events the rules return, and the board syncs to the duel after every round (as `_finish_round()` does today) |
| PR #4 is not merged | Phases 1 to 3 do not need it. Phase 4 does. |
| Asset licence surprises | Option A uses no outside art. Anything added later is CC0 and listed in `third_party/LICENSES.md`. |

## 9. Decisions needed

1. Option: A (vector cut-out in code, recommended), or B (painted parts on 2D bones).
2. First phase: phase 1 (characters) is recommended, since the effects need the busts.
3. Base branch: build on `feature/levels-100`, or wait until PR #4 is merged into `main`.
