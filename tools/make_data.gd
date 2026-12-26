extends SceneTree
## Writes data/cards.tres and data/ladder.tres. Run:
## godot --headless --path . -s tools/make_data.gd
## Levels past the original rivals are built from the chapter tables below. Rival
## health and AI skill for those come from tools/level_hp.json, which
## tools/tune_levels.gd writes by playing each level with a bot.

const K := CardDef.Kind
const S := DuelistDef.Style
const T := LevelDef.Twist

## id, title, kind, play, echo, recoil, text
const CARDS: Array = [
	["jab", "Jab", K.STRIKE, 3, 2, 0, "Quick hit that keeps stinging."],
	["slash", "Slash", K.STRIKE, 5, 1, 0, "Big now, faint later."],
	["slow_fuse", "Slow Fuse", K.STRIKE, 1, 3, 0, "Weak now. Burns hotter as it echoes."],
	["storm", "Gathering Storm", K.STRIKE, 0, 4, 0, "Nothing now. Thunders for three rounds."],
	["wildfire", "Wildfire", K.STRIKE, 7, 3, 1, "Huge hit. Burns you a little each time."],
	["needle", "Needle", K.PIERCE, 2, 2, 0, "Slips past guard."],
	["leech", "Leech", K.DRAIN, 2, 1, 0, "Heals you for the damage it lands."],
	["brace", "Brace", K.GUARD, 5, 2, 0, "Block damage this round."],
	["mirror", "Mirror Ward", K.GUARD, 2, 3, 0, "Light now, sturdy in echo."],
	["bulwark", "Bulwark", K.GUARD, 9, 0, 0, "A wall for one round only."],
	["shatter", "Shatter", K.BREAK, 4, 2, 0, "Strip the rival's guard before attacks land."],
	["focus", "Focus", K.CHARGE, 2, 1, 0, "Every attack this round hits harder."],
	["surge", "Surge", K.CHARGE, 1, 2, 0, "Charge that grows in echo."],
	["patch", "Patch", K.MEND, 4, 1, 0, "Heal now, a little more later."],
	["siphon", "Siphon", K.DRAIN, 3, 1, 0, "Drinks deep now, sips later."],
	["bastion", "Bastion", K.GUARD, 3, 3, 0, "Holds firm for rounds to come."],
	["hush", "Hush", K.HUSH, 1, 1, 0, "Cancel the rival's newest echo."],
	["silence", "Silence", K.HUSH, 2, 0, 0, "Cancel the rival's two newest echoes, once."],
	["crescendo", "Crescendo", K.STRIKE, 2, 1, 0, "+1 for each other card on your track.", "crescendo"],
	["thrum", "Thrum", K.PIERCE, 3, 1, 0, "A deep note that ignores guard."],
	["muffle", "Muffle", K.HUSH, 1, 1, 0, "Cancel the rival's oldest echo.", "muffle"],
	["undertow", "Undertow", K.BREAK, 3, 3, 0, "Pulls guard away now and later."],
	["feedback", "Feedback", K.GUARD, 3, 1, 0, "Blocks, then hits back for half of what you blocked.", "feedback"],
	["cadence", "Cadence", K.DRAIN, 2, 2, 0, "Steady sips of health."],
	["overtone", "Overtone", K.MEND, 1, 1, 0, "+1 heal for each different kind on your track.", "overtone"],
	["refrain", "Refrain", K.GUARD, 2, 2, 0, "The same guard, round after round."],
	["resound", "Resound", K.CHARGE, 1, 1, 0, "Your newest echo fires twice this round.", "resound"],
	["fortissimo", "Fortissimo", K.STRIKE, 8, 0, 2, "One huge blow that hurts you too."],
	["canon", "Canon", K.CHARGE, 0, 3, 0, "Nothing now. Charges your attacks in echo."],
	["coda", "Coda", K.STRIKE, 4, 4, 1, "Big now and big later. Costs you a little each time."],
]
## The two new cards each chapter from the fifth brings, in chapter order. The first is the
## reward at the chapter's middle level and the second the boss's reward. Later rivals mix
## the new cards of earlier chapters into their decks.
const NEW_CARDS: Array = [
	["crescendo", "thrum"],
	["muffle", "undertow"],
	["feedback", "cadence"],
	["overtone", "refrain"],
	["resound", "fortissimo"],
	["canon", "coda"],
]
## First chapter (0-based) of NEW_CARDS, and the chapter slot whose level gives the first card.
const NEW_CARDS_FROM: int = 4
const NEW_CARD_SLOT: int = 4

## id, title, epithet, hp, style, skill, color, reward, deck
const RIVALS: Array = [
	["pip", "Pip", "the Apprentice", 20, S.BRAWLER, 0.3, "#7fc8f8", "shatter",
		["jab", "jab", "slash", "slash", "brace", "patch", "focus", "siphon"]],
	["marrow", "Marrow", "Hedge Knight", 22, S.WARDEN, 0.45, "#9ccf7a", "hush",
		["bastion", "brace", "jab", "jab", "slash", "needle", "slow_fuse", "leech", "siphon"]],
	["vesper", "Vesper", "of the Twin Blades", 23, S.BRAWLER, 0.4, "#f28aa0", "leech",
		["jab", "jab", "jab", "slash", "slash", "focus", "needle", "brace"]],
	["oro", "Oro", "the Patient", 24, S.PLANNER, 0.5, "#f5c26b", "storm",
		["slow_fuse", "slow_fuse", "storm", "mirror", "mirror", "jab", "patch", "patch"]],
	["sable", "Sable", "the Quiet Hand", 26, S.PLANNER, 0.65, "#b39ddb", "surge",
		["hush", "hush", "needle", "needle", "slow_fuse", "storm", "brace", "jab", "slash", "leech"]],
	["grist", "Grist", "Iron Wall", 27, S.WARDEN, 0.7, "#a1a8b8", "bulwark",
		["bastion", "bastion", "brace", "siphon", "siphon", "leech", "needle", "slash"]],
	["ember", "Ember", "Queen of Cinders", 28, S.BRAWLER, 0.8, "#ff8a50", "wildfire",
		["wildfire", "slash", "jab", "jab", "jab", "mirror", "patch", "patch"]],
	["last_echo", "The Last Echo", "Keeper of Rounds", 29, S.PLANNER, 0.7, "#e0e0ff", "",
		["storm", "slow_fuse", "surge", "hush", "shatter", "mirror", "patch", "leech", "needle", "slash"]],
]

const PLAYER_DECK: Array = ["jab", "jab", "slash", "slow_fuse", "slow_fuse", "brace", "brace", "focus", "patch", "needle"]



## Deck templates for the new rivals: a base list, then swaps applied one at a time as
## the rival grows stronger. A swap is [card out, card in]; an empty card out adds.
const DECKS: Dictionary = {
	"blades": [["jab", "jab", "jab", "slash", "slash", "focus", "brace", "patch"],
		[["jab", "wildfire"], ["brace", "mirror"], ["patch", "siphon"], ["", "needle"], ["jab", "shatter"]]],
	"wall": [["bastion", "brace", "mirror", "jab", "slash", "siphon", "leech", "needle"],
		[["jab", "storm"], ["needle", "shatter"], ["brace", "bulwark"], ["", "slow_fuse"], ["leech", "wildfire"]]],
	"tides": [["slow_fuse", "slow_fuse", "storm", "mirror", "jab", "patch", "surge", "needle"],
		[["jab", "storm"], ["needle", "hush"], ["patch", "bastion"], ["", "surge"], ["slow_fuse", "leech"]]],
	"hush": [["hush", "hush", "needle", "needle", "slow_fuse", "brace", "jab", "slash"],
		[["jab", "silence"], ["brace", "bastion"], ["slash", "storm"], ["", "leech"], ["needle", "shatter"]]],
	"cinder": [["wildfire", "slash", "jab", "jab", "focus", "brace", "patch", "patch"],
		[["jab", "wildfire"], ["brace", "mirror"], ["patch", "siphon"], ["", "surge"], ["jab", "shatter"]]],
	"leech": [["leech", "leech", "siphon", "brace", "bastion", "patch", "jab", "needle"],
		[["jab", "storm"], ["patch", "siphon"], ["needle", "shatter"], ["", "surge"], ["brace", "mirror"]]],
	"needle": [["needle", "needle", "needle", "focus", "surge", "jab", "brace", "patch"],
		[["jab", "shatter"], ["brace", "mirror"], ["patch", "leech"], ["", "focus"], ["needle", "storm"]]],
	"storm": [["storm", "surge", "slow_fuse", "slow_fuse", "mirror", "bastion", "patch", "hush"],
		[["patch", "siphon"], ["slow_fuse", "storm"], ["mirror", "bastion"], ["", "needle"], ["hush", "silence"]]],
}
const MAX_SWAPS: int = 5
## Portrait headgear count, as in view/rival_portrait.gd.
const LOOKS: int = 8

## Twist each chapter brings in; chapters after the last one mix all of them.
const CHAPTER_TWIST: Array[int] = [-1, T.HEAD_START, T.SHORT_FUSE, T.NARROW_HAND, T.WIDE_HAND, T.WORN, T.KINDLED]
## Chapter positions (0-based within the chapter) that use the chapter's new twist.
const NEW_TWIST_SLOTS: Array[int] = [1, 2, 4, 5, 7, 8, 9]
## Cards the player starts with on the track in Kindled levels.
const KINDLED_CARDS: Array[String] = ["mirror", "surge", "slow_fuse", "bastion"]
## Reward for beating each chapter's boss, by chapter.
const BOSS_REWARDS: Array[String] = ["mirror", "bastion", "siphon", "silence"]

## Per chapter: base hue, then its new rivals in level order (the last is the boss):
## id, title, epithet, style, deck template. Chapter 1 starts with the eight originals;
## chapter 10 brings the originals back, and "look" -1 means a fresh portrait.
const CHAPTERS: Array = [
	[0.56, [
		["wren", "Wren", "the Understudy", S.PLANNER, "tides"],
		["hollow_bell", "Hollow Bell", "Warden of the Hall", S.WARDEN, "wall"],
	]],
	[0.10, [
		["tallow", "Tallow", "the Wick Trimmer", S.BRAWLER, "blades"],
		["brine", "Brine", "Dockhand", S.WARDEN, "wall"],
		["moth", "Moth", "of the Lamps", S.PLANNER, "tides"],
		["corra", "Corra", "Rope Runner", S.BRAWLER, "needle"],
		["quill", "Quill", "Harbor Clerk", S.PLANNER, "hush"],
		["gannet", "Gannet", "Gull Caller", S.BRAWLER, "cinder"],
		["ferro", "Ferro", "Chain Keeper", S.WARDEN, "leech"],
		["lumen", "Lumen", "Night Ferryman", S.PLANNER, "storm"],
		["kestrel", "Kestrel", "Tide Scout", S.BRAWLER, "blades"],
		["harrow", "Harrow", "Lantern Admiral", S.PLANNER, "storm"],
	]],
	[0.33, [
		["pell", "Pell", "Fruit Thief", S.BRAWLER, "blades"],
		["sorrel", "Sorrel", "the Grafter", S.WARDEN, "leech"],
		["vitri", "Vitri", "Glassblower", S.PLANNER, "tides"],
		["bram", "Bram", "Thornward", S.WARDEN, "wall"],
		["alder", "Alder", "the Pruner", S.BRAWLER, "needle"],
		["kiln", "Kiln", "Ember Child", S.BRAWLER, "cinder"],
		["dew", "Dew", "Morning Picker", S.PLANNER, "hush"],
		["hask", "Hask", "Husk Knight", S.WARDEN, "wall"],
		["opal", "Opal", "Lens Maker", S.PLANNER, "storm"],
		["gardener", "The Gardener", "of Brittle Boughs", S.PLANNER, "tides"],
	]],
	[0.22, [
		["reedling", "Reedling", "Marsh Guide", S.PLANNER, "tides"],
		["murk", "Murk", "the Mire Born", S.WARDEN, "leech"],
		["heron", "Heron", "Stilt Dancer", S.BRAWLER, "needle"],
		["silt", "Silt", "Mudlark", S.BRAWLER, "blades"],
		["fen", "Fen", "Wisp Lighter", S.PLANNER, "hush"],
		["brack", "Brack", "Salt Miner", S.WARDEN, "wall"],
		["sedge", "Sedge", "Basket Weaver", S.PLANNER, "storm"],
		["mallow", "Mallow", "Bog Brewer", S.WARDEN, "leech"],
		["tern", "Tern", "Shore Sentinel", S.BRAWLER, "cinder"],
		["old_mire", "Old Mire", "Queen of the Flats", S.WARDEN, "leech"],
	]],
	[0.12, [
		["tock", "Tock", "Second Hand", S.BRAWLER, "blades"],
		["rivet", "Rivet", "Brass Guard", S.WARDEN, "wall"],
		["gimbal", "Gimbal", "Balance Wright", S.PLANNER, "tides"],
		["spindle", "Spindle", "Hour Spinner", S.PLANNER, "storm"],
		["chime", "Chime", "Bell Ringer", S.BRAWLER, "needle"],
		["latch", "Latch", "Lock Picker", S.PLANNER, "hush"],
		["ratchet", "Ratchet", "the One Way", S.BRAWLER, "cinder"],
		["verge", "Verge", "Escapement", S.WARDEN, "leech"],
		["dial", "Dial", "Face Reader", S.PLANNER, "tides"],
		["horologist", "The Horologist", "Master of Hours", S.PLANNER, "storm"],
	]],
	[0.03, [
		["ash", "Ash", "Dune Strider", S.BRAWLER, "blades"],
		["flint", "Flint", "Spark Seeker", S.BRAWLER, "cinder"],
		["scoria", "Scoria", "Rock Hound", S.WARDEN, "wall"],
		["pyre", "Pyre", "Ash Monk", S.PLANNER, "hush"],
		["char", "Char", "Coal Runner", S.BRAWLER, "needle"],
		["sirocco", "Sirocco", "Wind Rider", S.PLANNER, "storm"],
		["clinker", "Clinker", "Slag Knight", S.WARDEN, "leech"],
		["tinder", "Tinder", "Fire Starter", S.BRAWLER, "cinder"],
		["mirage", "Mirage", "Heat Ghost", S.PLANNER, "tides"],
		["kiln_mother", "Kiln Mother", "Heart of the Waste", S.BRAWLER, "cinder"],
	]],
	[0.50, [
		["ripple", "Ripple", "Shallows Dancer", S.BRAWLER, "needle"],
		["halcyon", "Halcyon", "Kingfisher", S.BRAWLER, "blades"],
		["nacre", "Nacre", "Shell Diver", S.WARDEN, "wall"],
		["lull", "Lull", "the Calm", S.PLANNER, "hush"],
		["shade", "Shade", "Reflection", S.PLANNER, "tides"],
		["sheen", "Sheen", "Ice Skater", S.BRAWLER, "cinder"],
		["mere", "Mere", "Lake Warden", S.WARDEN, "leech"],
		["prism", "Prism", "Light Bender", S.PLANNER, "storm"],
		["wane", "Wane", "Moon Watcher", S.PLANNER, "hush"],
		["stillwater", "Stillwater", "the Unbroken Surface", S.WARDEN, "wall"],
	]],
	[0.66, [
		["arc", "Arc", "Spark Page", S.BRAWLER, "needle"],
		["gale", "Gale", "Wind Herald", S.BRAWLER, "blades"],
		["nimbus", "Nimbus", "Cloud Shepherd", S.PLANNER, "storm"],
		["squall", "Squall", "Rain Lancer", S.BRAWLER, "cinder"],
		["cirrus", "Cirrus", "High Watcher", S.WARDEN, "wall"],
		["bolt", "Bolt", "Storm Courier", S.BRAWLER, "needle"],
		["zephyr", "Zephyr", "Soft Step", S.PLANNER, "hush"],
		["torrent", "Torrent", "Flood Knight", S.WARDEN, "leech"],
		["halo", "Halo", "Storm Eye", S.PLANNER, "tides"],
		["thunderhead", "Thunderhead", "Lord of the Spire", S.PLANNER, "storm"],
	]],
	[0.76, [
		["mute", "Mute", "Archive Ghost", S.PLANNER, "hush"],
		["whisper", "Whisper", "Page Turner", S.PLANNER, "tides"],
		["cipher", "Cipher", "Code Keeper", S.WARDEN, "wall"],
		["vellum", "Vellum", "Scroll Warden", S.WARDEN, "leech"],
		["hollow", "Hollow", "Echo Thief", S.BRAWLER, "needle"],
		["tacit", "Tacit", "the Unspoken", S.PLANNER, "hush"],
		["warding", "Warding", "Vault Guard", S.WARDEN, "wall"],
		["murmur", "Murmur", "Lamp Reader", S.PLANNER, "storm"],
		["rune", "Rune", "Seal Bearer", S.BRAWLER, "cinder"],
		["curator", "The Curator", "Keeper of Silence", S.PLANNER, "hush"],
	]],
	[0.0, [
		["pip_2", "Pip", "the Master", S.BRAWLER, "blades", 0],
		["marrow_2", "Marrow", "Knight Errant", S.WARDEN, "wall", 1],
		["vesper_2", "Vesper", "of a Thousand Blades", S.BRAWLER, "blades", 2],
		["oro_2", "Oro", "the Inevitable", S.PLANNER, "tides", 3],
		["sable_2", "Sable", "the Silent Storm", S.PLANNER, "hush", 4],
		["grist_2", "Grist", "Unmoving Mountain", S.WARDEN, "leech", 5],
		["ember_2", "Ember", "Queen of the Inferno", S.BRAWLER, "cinder", 6],
		["wren_2", "Wren", "Leading Role", S.PLANNER, "tides"],
		["hollow_bell_2", "Hollow Bell", "Tolling Again", S.WARDEN, "wall"],
		["last_echo_2", "The Last Echo", "Unbound", S.PLANNER, "storm", 7],
	]],
]
const LEVEL_COUNT: int = 100
const HP_FILE: String = "res://tools/level_hp.json"


func _init() -> void:
	var book: CardBook = CardBook.new()
	for row: Array in CARDS:
		var c: CardDef = CardDef.new()
		c.id = row[0]
		c.title = row[1]
		c.kind = row[2]
		c.play_power = row[3]
		c.echo_power = row[4]
		c.recoil = row[5]
		c.text = row[6]
		if row.size() > 7:
			c.effect = row[7]
		book.cards.append(c)
	_save(book, "res://data/cards.tres")
	var ladder: LadderDef = build_ladder(load("res://data/cards.tres"), _load_tuned())
	_save(ladder, "res://data/ladder.tres")
	quit()


## Builds the whole campaign. tuned maps a level index (as a string) to
## {"hp": rival health, "skill": rival skill, "swaps": deck upgrades}; levels it
## leaves out use the defaults.
static func build_ladder(book: CardBook, tuned: Dictionary) -> LadderDef:
	var ladder: LadderDef = LadderDef.new()
	ladder.book = book
	ladder.player_hp = 30
	ladder.player_deck = PackedStringArray(PLAYER_DECK)
	for row: Array in RIVALS:
		var d: DuelistDef = DuelistDef.new()
		d.id = row[0]
		d.title = row[1]
		d.epithet = row[2]
		d.hp = row[3]
		d.style = row[4]
		d.skill = row[5]
		d.color = Color(row[6])
		d.reward = row[7]
		d.deck = PackedStringArray(row[8])
		d.look = ladder.rivals.size()
		ladder.rivals.append(d)
		var lv: LevelDef = LevelDef.new()
		lv.rival = d
		lv.reward = d.reward
		ladder.levels.append(lv)
	for level: int in range(ladder.levels.size(), LEVEL_COUNT):
		var t: Dictionary = tuned.get(str(level), {})
		ladder.levels.append(make_level(ladder, level, int(t.get("hp", default_hp(level))), float(t.get("skill", -1.0)), int(t.get("swaps", -1))))
	return ladder


## One generated level. A negative skill or swap count uses the default for its slot.
static func make_level(ladder: LadderDef, level: int, rival_hp: int, skill: float = -1.0, swaps: int = -1) -> LevelDef:
	var c: int = level / LadderDef.CHAPTER_SIZE
	var p: int = level % LadderDef.CHAPTER_SIZE
	var boss: bool = p == LadderDef.CHAPTER_SIZE - 1
	var first: int = RIVALS.size() if c == 0 else c * LadderDef.CHAPTER_SIZE
	var rows: Array = CHAPTERS[c][1]
	var row: Array = rows[level - first]
	var d: DuelistDef = DuelistDef.new()
	d.id = row[0]
	d.title = row[1]
	d.epithet = row[2]
	d.style = row[3]
	d.hp = rival_hp
	d.deck = deck_from(row[4], swaps if swaps >= 0 else default_swaps(level))
	d.skill = skill if skill >= 0.0 else default_skill(level)
	if row.size() > 5:
		var original: DuelistDef = ladder.rivals[row[5]]
		d.color = original.color
		d.look = original.look
	else:
		var hue: float = fposmod(float(CHAPTERS[c][0]) + (p - 4.5) * 0.03, 1.0)
		d.color = Color.from_hsv(hue, 0.5 if boss else 0.42, 0.97)
		d.look = (level * 3 + c) % LOOKS
	var lv: LevelDef = LevelDef.new()
	lv.rival = d
	lv.chapter = c
	lv.boss = boss
	if boss and c < BOSS_REWARDS.size():
		lv.reward = BOSS_REWARDS[c]
	var fresh: int = c - NEW_CARDS_FROM
	if fresh >= 0 and fresh < NEW_CARDS.size():
		if p == NEW_CARD_SLOT:
			lv.reward = NEW_CARDS[fresh][0]
		elif boss:
			lv.reward = NEW_CARDS[fresh][1]
	_mix_new_cards(d, c, p)
	for t: int in twists_for(c, p):
		apply_twist(lv, t, ladder.book, c, p)
	return lv


## Twists for a chapter slot. Each chapter from the second brings in one new twist and
## uses it on most of its levels; the rest replay an older one. The last chapters mix
## two at a time.
static func twists_for(c: int, p: int) -> Array[int]:
	var out: Array[int] = []
	if c == 0:
		return out
	var pool: Array[int] = []
	for i: int in range(1, mini(c + 1, CHAPTER_TWIST.size())):
		pool.append(CHAPTER_TWIST[i])
	if c < CHAPTER_TWIST.size():
		if NEW_TWIST_SLOTS.has(p):
			out.append(CHAPTER_TWIST[c])
		elif pool.size() > 1:
			out.append(pool[(c * 3 + p) % (pool.size() - 1)])
		return out
	if c == CHAPTERS.size() - 1 and p == LadderDef.CHAPTER_SIZE - 1:
		# The final rival: both sides start with echoes already sounding.
		out.append_array([T.HEAD_START, T.KINDLED])
		return out
	out.append(pool[(c * 7 + p * 3) % pool.size()])
	if p % 3 == 2 or p == LadderDef.CHAPTER_SIZE - 1:
		var second: int = pool[(c * 5 + p * 2 + 1) % pool.size()]
		if second != out[0] and not _clash(second, out[0]):
			out.append(second)
	return out


## Pairs that never share a level: the two hand sizes, and a head start on top of
## lower health, which together end duels before you can answer.
static func _clash(a: int, b: int) -> bool:
	var pair: Array[int] = [mini(a, b), maxi(a, b)]
	return pair == [T.NARROW_HAND, T.WIDE_HAND] or pair == [T.HEAD_START, T.WORN]


static func apply_twist(lv: LevelDef, t: int, book: CardBook, c: int, p: int) -> void:
	match t:
		T.HEAD_START:
			var count: int = 1 if c < 5 else 2
			lv.rival_opening = opening_echoes(lv.rival.deck, book, count)
		T.SHORT_FUSE:
			lv.max_rounds = 10 if lv.boss else 12
		T.NARROW_HAND:
			lv.hand_size = 3
		T.WIDE_HAND:
			lv.hand_size = 5
		T.WORN:
			lv.player_hp = 24
		T.KINDLED:
			lv.player_opening = PackedStringArray([KINDLED_CARDS[p % KINDLED_CARDS.size()]])


## A starting track from the deck: support echoes (guard, charge, mend, hush, break)
## strongest first, then attacks weakest first, so a head start sets the rival up
## without landing a free knockout.
static func opening_echoes(deck: PackedStringArray, book: CardBook, count: int) -> PackedStringArray:
	var ids: Array = []
	for id: String in deck:
		if not ids.has(id) and book.get_card(id).echo_power > 0:
			ids.append(id)
	ids.sort_custom(func(a: String, b: String) -> bool:
		return _opening_rank(book.get_card(a)) < _opening_rank(book.get_card(b)) or (_opening_rank(book.get_card(a)) == _opening_rank(book.get_card(b)) and a < b))
	return PackedStringArray(ids.slice(0, mini(count, mini(ids.size(), Duel.ECHO_DEPTH))))


static func _opening_rank(card: CardDef) -> int:
	if card.is_attack():
		return 100 + card.echo_power
	return 10 - card.echo_power


## From the chapter after a pair of new cards arrives, every other rival swaps one card of
## its deck for one of them, so the rivals use the new cards too.
static func _mix_new_cards(d: DuelistDef, c: int, p: int) -> void:
	var known: int = c - NEW_CARDS_FROM
	if known <= 0 or p % 2 == 0 or d.deck.is_empty():
		return
	var pair: Array = NEW_CARDS[(p / 2) % mini(known, NEW_CARDS.size())]
	var card: String = pair[(p / 2 + c) % 2]
	d.deck[(p * 3 + c) % d.deck.size()] = card


static func deck_from(template: String, swaps: int) -> PackedStringArray:
	var deck: PackedStringArray = PackedStringArray(DECKS[template][0])
	var steps: Array = DECKS[template][1]
	for i: int in mini(swaps, steps.size()):
		var out_id: String = steps[i][0]
		if out_id != "":
			deck.remove_at(deck.find(out_id))
		deck.append(steps[i][1])
	return deck


static func default_swaps(level: int) -> int:
	var c: int = level / LadderDef.CHAPTER_SIZE
	var p: int = level % LadderDef.CHAPTER_SIZE
	return clampi(int(c * 0.5 + p * 0.15) + (1 if p == LadderDef.CHAPTER_SIZE - 1 else 0), 0, MAX_SWAPS)


static func default_skill(level: int) -> float:
	var c: int = level / LadderDef.CHAPTER_SIZE
	var p: int = level % LadderDef.CHAPTER_SIZE
	if p == LadderDef.CHAPTER_SIZE - 1:
		return minf(1.0, 0.86 + 0.015 * c)
	return clampf(0.55 + 0.045 * c + 0.025 * p, 0.0, 1.0)


## Highest rival health the tuner may pick. Guard-heavy decks get less, so their
## duels do not drag on to the round limit.
static func hp_cap(level: int) -> int:
	var c: int = level / LadderDef.CHAPTER_SIZE
	var p: int = level % LadderDef.CHAPTER_SIZE
	var rows: Array = CHAPTERS[c][1]
	var first: int = RIVALS.size() if c == 0 else c * LadderDef.CHAPTER_SIZE
	var slow: bool = ["wall", "leech"].has(rows[level - first][4])
	return (26 + int(c * 1.5) if slow else 28 + 2 * c) + (3 if p == LadderDef.CHAPTER_SIZE - 1 else 0)


## Starting guess for rival health before tuning.
static func default_hp(level: int) -> int:
	var c: int = level / LadderDef.CHAPTER_SIZE
	var p: int = level % LadderDef.CHAPTER_SIZE
	return 24 + 2 * c + int(p * 0.6) + (4 if p == LadderDef.CHAPTER_SIZE - 1 else 0)


static func _load_tuned() -> Dictionary:
	if not FileAccess.file_exists(HP_FILE):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(HP_FILE))
	return parsed if parsed is Dictionary else {}


func _save(res: Resource, path: String) -> void:
	var err: Error = ResourceSaver.save(res, path)
	if err != OK:
		push_error("cannot save %s: %d" % [path, err])
