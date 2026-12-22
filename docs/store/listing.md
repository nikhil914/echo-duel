# Store listing text

Paste these into Play Console > Grow users > Store presence > Main store listing.

## App name (max 30)

Echo Duel: Card Battle

(22 characters. The launcher label on the phone stays "Echo Duel".)

## Short description (max 80)

Offline card duels where every card you play strikes again. No ads.

## Full description (max 4000)

Every card you play comes back for three more rounds.

Echo Duel is an offline card battler about planning ahead. Each round you and your rival pick one card in secret. It fires now, then it echoes: for the next three rounds it fires again at its echo power. All your echoes fire every round, so a weak card now can win the next three.

HOW IT PLAYS
- Pick one card from your hand of four. Your rival picks at the same time.
- Your card fires at its left number, then echoes at its right number for three rounds.
- Eight card kinds (Strike, Pierce, Drain, Guard, Break, Charge, Hush and Mend) resolve in a fixed order.
- Bring the rival to zero health to win.

WHAT'S INSIDE
- 100 levels in 10 chapters, from Apprentice Hall to The Last Hall.
- Chapter twists: head starts, short fuses, narrow and wide hands and more.
- 30 cards, some with their own rules. Win new ones and build a deck of 10 to 12.
- Level your cards up with Shards earned from duels.
- One Echo Power per duel: Amplify, Freeze or Rewind.
- A daily duel and the Gauntlet, a run of five rivals with your health carried over.
- Design your own duelist look.

PLAY YOUR WAY
- No ads and no in-app purchases.
- Works offline. No account needed.
- Settings for sound, vibration, reduced motion and battle speed.

Plan two rounds ahead, read the rival's echo track, and time your strongest card for when everything lines up.

## Category and tags

- App or game: Game
- Category: Card
- Tags (pick up to 5 in the console): Card battler, Strategy, Deck building, Offline, Single player

## Contact details

- Email: your developer contact email (required, shown publicly)
- Website: https://github.com/nikhil914/echo-duel
- Privacy policy URL: https://nikhil914.github.io/echo-duel/privacy/

## Graphics (in graphics/)

| Asset | File | Play spec |
| --- | --- | --- |
| App icon | icon-512.png | 512 x 512, 32-bit PNG |
| Feature graphic | feature-graphic.png | 1024 x 500, no alpha |
| Phone screenshots | screenshot-1 to 6 | 1080 x 1920, 9:16, 24-bit PNG with no alpha (2 to 8 needed) |

Screenshot 1 shows echoes firing mid-duel; keep it first. The screenshots come from `tools/screenshots.gd` at 1080x1920 and can be redrawn with the command below. It saves them with an alpha channel, so convert them to 24-bit PNG before uploading:

```sh
xvfb-run -a ~/godot/godot --path . --rendering-driver opengl3 --resolution 1080x1920 \
  -s tools/screenshots.gd -- /tmp/shots
```
