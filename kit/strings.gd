class_name Strings
extends RefCounted
## Every player-facing string, kept in one place for later localization.

# Shell
const BACK: String = "Back"
const PLAY: String = "Play"
const CONTINUE: String = "Continue"
const RIVALS: String = "Rivals"
const SETTINGS: String = "Settings"
const HOW_TO_PLAY: String = "How to play"
const QUIT_TITLE: String = "Quit %s?"
const KEEP_PLAYING: String = "Keep playing"
const QUIT: String = "Quit"
const VERSION_LINE: String = "%s %s"
const STARS_TOTAL: String = "%d of %d stars"

# Title
const APP_TITLE: String = "Echo Duel"
const TAGLINE: String = "Every card you play comes back for three more rounds."
const CONTINUE_VS: String = "Next: %d. %s"
const ALL_BEATEN: String = "Every rival beaten. Chase three stars."

# Ladder
const LOCKED: String = "Beat %s to unlock"
const REWARD: String = "Win: %s"
const REWARD_TAKEN: String = "Won %s"
const FINAL_RIVAL: String = "Final rival"
const CHAPTER_BOSS: String = "Chapter boss"
const CHAPTER: String = "Chapter %d of %d"
const CHAPTER_NAMES: Array[String] = [
	"Apprentice Hall", "Lantern Docks", "Glass Orchard", "Salt Marsh", "Clocktower",
	"Ember Wastes", "Mirror Lake", "Storm Spire", "Hushed Vault", "The Last Hall",
]
const PREV_CHAPTER: String = "Previous chapter"
const NEXT_CHAPTER: String = "Next chapter"
const NEW_TWIST: String = "New twist: %s"
const CHAPTER_CLEARED: String = "%s cleared"
const CHAPTER_OPENS: String = "%s is open"

# Twists, in LevelDef.Twist order
const TWIST_NAMES: Array[String] = ["Head start", "Short fuse", "Narrow hand", "Wide hand", "Worn", "Kindled"]
const TWIST_TEXT: Array[String] = [
	"The rival starts with echoes already on its track.",
	"Only %d rounds. If no one falls, the bigger health share wins.",
	"You both hold 3 cards instead of 4.",
	"You both hold 5 cards instead of 4.",
	"You start with %d health instead of 30.",
	"You start with %s already echoing on your track.",
]
const TWISTS: String = "Twists"

# Rival intro
const DUEL: String = "Duel"
const HP: String = "%d HP"
const RIVAL_DECK: String = "Their deck"
const YOUR_REWARD: String = "First win: pick one of these"
const STYLES: Array[String] = [
	"Brawler. Hits hard and often.",
	"Warden. Guards first, strikes later.",
	"Planner. Sets up echoes for rounds ahead.",
]

# Duel
const ROUND: String = "Round %d"
const ROUND_OF: String = "Round %d of %d"
const YOU: String = "You"
const PAUSE: String = "Pause"
const HELP: String = "Help"
const PICK_A_CARD: String = "Pick a card"
const PLAY_CARD: String = "Play %s"
const SKIP: String = "Tap to skip"
const CONTINUE_TAP: String = "Tap to continue"
const OPENING: String = "Every card you play echoes for 3 more rounds."
const PICKS: String = "%s picks..."
const PLAYS: String = "%s plays %s"
const ECHOES_NEXT: String = "%d of your cards echo next round."
const ECHOES_NEXT_ONE: String = "1 of your cards echoes next round."
const FORECAST: String = "Your echoes this round"
const FORECAST_NONE: String = "No echoes yet. Your first card starts the track."
const NOW: String = "now"
const ECHO: String = "echo"
const SILENT: String = "empty"
const RECOIL: String = "Recoil %d"
const HUSHED: String = "HUSHED"
const VICTORY: String = "Victory"
const DEFEAT: String = "Defeat"
const DRAW: String = "Draw"

# Event log
const OWNER_YOU: String = "Your"
const OWNER_RIVAL: String = "%s's"
const ECHO_SUFFIX: String = " echo"
const EV_HUSHED: String = "%s is hushed"
const EV_FROZEN: String = "%s is frozen"
const EV_HUSHES: String = " hushes %d echo"
const EV_HUSHES_MANY: String = " hushes %d echoes"
const EV_HUSH_NONE: String = " finds nothing to hush"
const EV_GUARDS: String = " guards %d"
const EV_BREAKS: String = " breaks %d guard"
const EV_BREAK_NONE: String = " finds no guard"
const EV_CHARGES: String = " charges +%d"
const EV_HEALS: String = " heals %d"
const EV_HEAL_NONE: String = " heals nothing"
const EV_RECOIL: String = ", recoil %d"
const EV_HIT: String = " %s for %d"
const EV_BLOCKED: String = " (%d blocked)"
const VERBS: Array[String] = ["hits", "pierces", "drains"]
const FLOAT_HUSH: String = "Hush"
const FLOAT_NO_ECHO: String = "No echo"
const FLOAT_BLOCKED: String = "%d blocked"
const FLOAT_RECOIL: String = "-%d recoil"
const FLOAT_FULL: String = "Full"

# Coach (first duel only)
const COACH: Array[String] = [
	"Pick any card. It fires now at its left number.",
	"Your card is echoing on your track. It fires again at its right number.",
	"Echoes stack. Up to three fire with every new card.",
	"Watch the rival's track too. Guard against what is coming back.",
]

# Pause
const PAUSED: String = "Paused"
const RESUME: String = "Resume"
const RESTART_DUEL: String = "Restart duel"
const LEAVE_DUEL: String = "Leave duel"
const LEAVE_CONFIRM: String = "Leave this duel? This round and the ones before it are lost."
const LEAVE: String = "Leave"
const STAY: String = "Stay"

# Results
const NEXT_RIVAL: String = "Next rival"
const RETRY: String = "Retry"
const TRY_AGAIN: String = "Try again"
const NEW_CARD: String = "New card for your deck"
const PICK_CARD: String = "Pick a card to keep"
const PICK_NOTE: String = "Tap one. If you leave without picking, you keep the first."
const PICKED: String = "You picked %s"
const PICKED_DECK: String = "It's in your deck now."
const PICKED_SWAP: String = "It's in your deck in place of a %s. Change that any time in Your deck."
const PICKED_COLLECTION: String = "It's in your collection. Add it from Your deck."
const DECK: String = "Your deck"
const SHARDS: String = "%d Shards"
const SHARDS_EARNED: String = "+%d Shards (%d in all). Spend them in Your deck."
const CARD_LEVEL: String = "Lv %d"
const CARD_KIND_LEVEL: String = "%s · Lv %d"
const CARD_POWERS: String = "%d now, %d echo"
const CARD_UPGRADE: String = "Level %d: %d Shards"
const CARD_UPGRADE_A11Y: String = "Level %s up to %d for %d Shards: %d now, %d echo"
const CARD_TOP: String = "Top level"
const DECK_BUTTON: String = "Your deck (%d cards)"
const DECK_COUNT: String = "%d cards (%d to %d)"
const DECK_NOTE: String = "Pick the cards you duel with, up to %d copies of a card. Shards from duels level a card up to 3, and each level adds 1 to its now or echo power. Rivals level their cards as the ladder climbs too."
const RIVAL_CARD_LEVEL: String = "Their cards are level %d"
const POWERS: Array[String] = ["Amplify", "Freeze", "Rewind"]
const POWER_TEXT: Array[String] = [
	"This round your echoes fire at their now power.",
	"This round the rival's echoes don't fire.",
	"The card you played last comes back to your hand.",
]
const POWER_TOP: Array[String] = [
	"Level 5: each echo also gets +1.",
	"Level 5: lasts 2 rounds.",
	"Level 5: also heals 3.",
]
const POWER_USED_LINE: Array[String] = [
	"Amplify! Your echoes fire at full power this round.",
	"Freeze! The rival's echoes are frozen.",
	"Rewind! Your last card is back in your hand.",
]
const POWER_METER: String = "%s %d/%d"
const POWER_READY: String = "%s ready"
const POWER_USED: String = "%s used"
const POWER_A11Y: String = "Echo Power %s. %s"
const ECHO_POWER: String = "Echo Power"
const POWER_NOTE: String = "Pick one power for your duels. Each of your echoes that fires fills its meter; when it is full, tap it once in that duel. Level it up with Shards: levels 2 to 4 fill the meter sooner, and level 5 makes the power stronger."
const POWER_LOCKED: String = "Opens after rival %d"
const POWER_LEVEL: String = "Lv %d · meter %d"
const POWER_PICK: String = "Use"
const POWER_PICKED: String = "In use"
const POWER_UPGRADE: String = "Level %d: %d Shards"
const CHALLENGES: String = "Challenges"
const CHALLENGES_BUTTON: String = "Challenges · %s"
const DAILY_READY: String = "daily duel ready"
const DAILY_DONE_SHORT: String = "daily duel won"
const DAILY_DUEL: String = "Daily duel"
const DAILY_VS: String = "Rival %d: %s"
const DAILY_NOTE: String = "A new rival each day. Win for %d Shards and keep your streak going."
const DAILY_WON: String = "Won today. A new rival comes tomorrow."
const DAILY_STREAK: String = "Streak: %d days"
const DAILY_PLAY: String = "Play the daily duel"
const DAILY_AGAIN: String = "Play it again"
const GAUNTLET: String = "Gauntlet"
const GAUNTLET_NOTE: String = "%d rivals you have beaten, one after another, and your health carries over. Each win gives back %d health, then you take a new card, a card level or %d health, for this run only. %d Shards per win, %d more for clearing it."
const GAUNTLET_BEST: String = "Best run: %d of %d"
const GAUNTLET_LOCKED: String = "Opens after rival %d"
const GAUNTLET_START: String = "Start a run"
const GAUNTLET_CONTINUE: String = "Duel rival %d of %d"
const GAUNTLET_STEP: String = "%d of %d beaten · %d HP"
const GAUNTLET_CLEARED: String = "Gauntlet cleared!"
const GAUNTLET_LONGER: String = "Runs are now %d rivals long."
const GAUNTLET_OVER: String = "Run over: %d of %d beaten"
const BOON_HEAD: String = "Take one for this run"
const BOON_CARD: String = "New card: %s"
const BOON_LEVEL: String = "Level up: %s"
const BOON_HEAL: String = "Heal %d"
const POWER_NONE: String = "None picked. Pick one in Your deck."
const DECK_HAVE: String = "%d in deck, %d owned"
const DECK_ADD: String = "Add a %s"
const DECK_REMOVE: String = "Take out a %s"
const STAT_ROUNDS: String = "Rounds"
const STAT_HP: String = "HP left"
const STAT_DEALT: String = "Damage dealt"
const WON_IN: String = "Won in %d rounds with %d HP left."
const WON_CLOSER: String = "You both fell in round %d, but %s fell further."
const LOST_CLOSER: String = "You both fell in round %d, but you fell further."
const LOST_HP: String = "%s won with %d HP left."
const LOST_ROUNDS: String = "Out of rounds. %s kept more health."
const DRAW_DOWN: String = "Both of you fell in round %d."
const DRAW_EVEN: String = "Dead even after %d rounds."
const BIGGEST_HIT: String = "Biggest blow: %s for %d."
const TIPS: Array[String] = [
	"Guard echoes block every round they fire. Stack them before big hits land.",
	"Break strips guard before attacks. Time it while their guard echoes.",
	"Hush cancels the newest echo. Save it for their strongest card.",
	"Slow cards grow in echo. Play them early so all three echoes land.",
]

# Settings
const SOUND: String = "Sound"
const VIBRATION: String = "Vibration"
const REDUCE_MOTION: String = "Reduce motion"
const REDUCE_MOTION_SUB: String = "No shaking, flashes, drifting rings or sparks."
const BATTLE_SPEED: String = "Battle speed"
const SPEED_NAMES: Array[String] = ["Normal", "Fast", "Instant"]
const SPEED_SUBS: Array[String] = [
	"Every hit and block plays in full.",
	"Rounds play back about twice as fast.",
	"No replay. Totals show at once.",
]
const SCREEN_SHAKE: String = "Screen shake"
const SCREEN_SHAKE_SUB: String = "The board shakes when you take a hit."
const INSTANT_ROUND: String = "You dealt %d and took %d."
const YOUR_LOOK: String = "Your look"
const YOUR_LOOK_SUB: String = "Pick the duelist who plays your cards."
const AVATAR_TITLE: String = "Choose your duelist"
const AVATAR_LOOKS: String = "Look"
const AVATAR_COLOURS: String = "Colour"
const AVATAR_DONE: String = "Done"
const AVATAR_CONTINUE: String = "To the duel"
const AVATAR_NAMES: Array[String] = ["Wanderer", "Tinker", "Bard", "Squire", "Wisp", "Masked"]
const AVATAR_BLURBS: Array[String] = [
	"Deep hood, a staff with a ring.",
	"Goggles up, tuning fork ready.",
	"Feathered cap and a hand bell.",
	"Open helm and a round buckler.",
	"A flame for a head, an orb at hand.",
	"A painted mask and a folding fan.",
]
const COLOUR_NAMES: Array[String] = ["Sea", "Sky", "Violet", "Rose", "Amber", "Gold", "Moss", "Silver"]
const A11Y_AVATAR: String = "%s, %s"
const A11Y_YOUR_BUST: String = "You: %s"
const REPLAY_TUTORIAL: String = "Replay first duel tips"
const TUTORIAL_RESET: String = "Tips will show in your next duel."
const CREDITS: String = "Credits"
const PRIVACY: String = "Privacy"
const PRIVACY_TEXT: String = "Echo Duel works fully offline. It has no ads, no accounts and no analytics, and it sends nothing over the network itself. In the Google Play version, the Play Store checks for a newer version of the game and downloads it if you agree. Your progress and settings stay on this device and are removed when you uninstall the game."
const CREDITS_LINES: Array[String] = [
	"Design, code, card art and sound are original to Echo Duel.",
	"Fredoka font by The Fredoka Project Authors, SIL Open Font License 1.1.",
	"Built with the Godot Engine, MIT license.",
]

# App updates
const UPDATE_TITLE: String = "Update available"
const UPDATE_TEXT: String = "A newer version of Echo Duel is ready to download. You can keep playing while it does."
const UPDATE: String = "Update"
const UPDATE_LATER: String = "Later"
const UPDATE_READY_TITLE: String = "Update ready"
const UPDATE_READY_TEXT: String = "The new version is downloaded. The game closes to install it, and your progress is kept."
const UPDATE_RESTART: String = "Restart to update"
const UPDATE_FAILED_TITLE: String = "Update didn't finish"
const UPDATE_FAILED_TEXT: String = "Check your connection and try again, or carry on with this version."

# How to play
const HOW_TO: Array[String] = [
	"Each round you and the rival both pick one card in secret.",
	"Your card fires now at its left number.",
	"Then it echoes: for the next 3 rounds it fires again at its right number. The dots on an echo show how many times it has left.",
	"All echoes fire every round, so a weak card now can win the next three.",
	"Each round goes Hush, Guard, Break, Charge, attacks, then Mend. Guard and charge last one round.",
	"If you both fall in the same round, the one further below zero loses.",
]
const CARD_KINDS: String = "Card kinds"

# Accessibility
const A11Y_CARD: String = "%s, %s card. Fires %d now, %d as echo. %s"
const A11Y_ECHO: String = "%s echo, fires %d, %d rounds left"
const A11Y_EMPTY_ECHO: String = "Empty echo slot"
const A11Y_HP: String = "%s health %d of %d"
const A11Y_HIDDEN: String = "Rival card, face down"
const A11Y_NO_CARD: String = "No card yet"
