# Store listing text

For Play Console > Grow users > Store presence. Every number below was checked against `rules/` and `data/` for version 1.8.1.

## App name (max 30)

Echo Duel: Card Battle

(The launcher label on the phone stays "Echo Duel".)

## Short description (max 80)

Offline card duels where every card you play strikes again. No ads.

## Full description (max 4000)

Every card you play comes back for three more rounds.

Echo Duel is an offline card battler about planning ahead. Each round you and your rival pick one card in secret. It fires now, then it echoes: for the next three rounds it fires again at its echo power. All your echoes fire every round, so a weak card now can win the next three.

HOW IT PLAYS
- Pick one card from your hand. Your rival picks at the same time.
- Your card fires at its left number, then echoes at its right number for three rounds.
- Eight card kinds (Hush, Guard, Break, Charge, Strike, Pierce, Drain and Mend) resolve in a fixed order.
- Bring the rival to zero health to win, or keep the bigger share of health when the rounds run out.

WHAT'S INSIDE
- 100 levels in 10 chapters, from Apprentice Hall to The Last Hall.
- Six twists that change the rules: head starts, short fuses, narrow and wide hands and more.
- 30 cards, some with their own rules. Win new ones and build a deck of 10 to 12.
- Level your cards up with Shards earned from duels.
- Three Echo Powers to unlock: Amplify, Freeze and Rewind. Take one into each duel.
- A daily duel, and the Gauntlet: three rivals in a row, then five after your first clear, with your health carried over.
- Six duelists to play as, in eight colours.

PLAY YOUR WAY
- No ads and no in-app purchases.
- Works offline. No account needed.
- Settings for sound, vibration, reduced motion, screen shake and battle speed.

Plan two rounds ahead, read the rival's echo track, and time your strongest card for when everything lines up.

## Category and tags

- App or game: Game
- Category: Card
- Tags (up to 5): Card battle, Card, Strategy, Collectible cards

Play Console only accepts tags from its own list, which Google does not publish. These four come from a [third-party copy of the list](https://apptweak.com/aso-blog/complete-list-of-available-google-play-store-tags), so skip any that the console does not offer. That list has no "Offline", "Single player" or "Deck building" game tag.

## Contact details

- Email: your developer contact email (required, shown publicly; the privacy policy sends questions here)
- Website (optional): https://nikhil914.github.io/
- Privacy policy URL: https://nikhil914.github.io/echo-duel/privacy/

The website is not the GitHub repo, so the link keeps working if the repo is ever made private.

## Graphics (in graphics/)

| Asset | File | Play spec |
| --- | --- | --- |
| App icon | icon-512.png | 512 x 512, 32-bit PNG |
| Feature graphic | feature-graphic.png | 1024 x 500, no alpha |
| Phone screenshots | screenshot-1 to 6 | 1080 x 1920, 9:16, 24-bit PNG with no alpha (2 to 8 needed) |

Screenshot 1 shows an echo firing mid-duel; keep it first. The screenshots come from `tools/screenshots.gd` at 1080x1920 and can be redrawn with the command below. It saves them with an alpha channel, so convert them to 24-bit PNG before uploading:

```sh
xvfb-run -a ~/godot/godot --path . --rendering-driver opengl3 --resolution 1080x1920 \
  -s tools/screenshots.gd -- /tmp/shots
```
