extends Node
## Versioned JSON save in user://save.json. Keys are free-form per game; DEFAULTS
## lists the ones every build knows about.

signal changed

const PATH: String = "user://save.json"
const VERSION: int = 6
const DEFAULTS: Dictionary = {
	"stars": {},
	"sound": true,
	"haptics": true,
	"reduce_motion": false,
	"fast_replay": false,
	"battle_speed": 0,
	"screen_shake": true,
	"tutorial_done": false,
	"avatar": 0,
	"avatar_color": 0,
	"avatar_chosen": false,
	"picks": {},
	"deck": [],
	"deck_auto": true,
	"offer_pending": -1,
	"shards": 0,
	"card_levels": {},
	"power_pick": -1,
	"power_levels": {},
	"gauntlet": {},
	"gauntlet_best": 0,
	"daily_won": -1,
	"daily_streak": 0,
	"daily_pick_day": -1,
	"daily_pick": 0,
	"update_later": {},
}

var path: String = PATH
var data: Dictionary = {}


func _ready() -> void:
	load_data()


func load_data() -> void:
	data = DEFAULTS.duplicate(true)
	data["version"] = VERSION
	if not FileAccess.file_exists(path):
		return
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		return
	if json.data is Dictionary:
		data.merge(migrate(json.data), true)
	data["version"] = VERSION


## Brings an older save up to VERSION. Version 1 had no tutorial flag; anyone who
## already has a star has played a duel, so they skip the first-duel tips.
static func migrate(old: Dictionary) -> Dictionary:
	var d: Dictionary = old.duplicate(true)
	var from: int = int(d.get("version", 1))
	if from < 2:
		var stars_map: Variant = d.get("stars", {})
		if stars_map is Dictionary and not (stars_map as Dictionary).is_empty():
			d["tutorial_done"] = true
	# "Fast replays" became the Fast battle speed.
	if not d.has("battle_speed") and bool(d.get("fast_replay", false)):
		d["battle_speed"] = 1
	if not d.get("stars", {}) is Dictionary:
		d["stars"] = {}
	if not d.get("picks", {}) is Dictionary:
		d["picks"] = {}
	if not d.get("deck", []) is Array:
		d["deck"] = []
	if not d.get("card_levels", {}) is Dictionary:
		d["card_levels"] = {}
	if not d.get("power_levels", {}) is Dictionary:
		d["power_levels"] = {}
	if not d.get("gauntlet", {}) is Dictionary:
		d["gauntlet"] = {}
	if not d.get("update_later", {}) is Dictionary:
		d["update_later"] = {}
	for key: String in ["gauntlet_best", "daily_won", "daily_streak", "daily_pick_day", "daily_pick"]:
		var v: Variant = d.get(key, DEFAULTS[key])
		d[key] = int(v) if (v is int or v is float) else int(DEFAULTS[key])
	var pp: Variant = d.get("power_pick", -1)
	d["power_pick"] = int(pp) if (pp is int or pp is float) and int(pp) >= -1 and int(pp) < EchoPower.COUNT else -1
	var shards: Variant = d.get("shards", 0)
	d["shards"] = maxi(0, int(shards)) if (shards is int or shards is float) else 0
	d["version"] = VERSION
	return d


func flush() -> void:
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_warning("Save: cannot write %s" % path)
		return
	f.store_string(JSON.stringify(data))
	f.close()
	changed.emit()


func get_value(key: String, fallback: Variant = null) -> Variant:
	return data.get(key, DEFAULTS.get(key, fallback) if fallback == null else fallback)


func set_value(key: String, value: Variant) -> void:
	data[key] = value
	flush()


func stars(level: int) -> int:
	var all: Dictionary = data.get("stars", {})
	return int(all.get(str(level), 0))


func set_stars(level: int, value: int) -> void:
	var all: Dictionary = data.get("stars", {})
	if value > stars(level):
		all[str(level)] = value
		data["stars"] = all
		flush()


func total_stars() -> int:
	var total: int = 0
	var all: Dictionary = data.get("stars", {})
	for v: Variant in all.values():
		total += int(v)
	return total


func is_unlocked(level: int) -> bool:
	return level == 0 or stars(level - 1) > 0


## First level not yet beaten, or -1 when every level has at least one star.
func next_level(count: int) -> int:
	for i: int in count:
		if stars(i) == 0:
			return i
	return -1


func sound_on() -> bool:
	return bool(data.get("sound", true))


func haptics_on() -> bool:
	return bool(data.get("haptics", true))


func reduce_motion() -> bool:
	return bool(data.get("reduce_motion", false))


func fast_replay() -> bool:
	return bool(data.get("fast_replay", false))


## 0 Normal, 1 Fast, 2 Instant (FxPlan.Speed).
func battle_speed() -> int:
	return int(data.get("battle_speed", 0))


func screen_shake() -> bool:
	return bool(data.get("screen_shake", true)) and not reduce_motion()


# --- Cards between duels ---


func picks() -> Dictionary:
	var p: Variant = data.get("picks", {})
	return (p as Dictionary).duplicate() if p is Dictionary else {}


func picked(level: int) -> String:
	return str(picks().get(str(level), ""))


func owned(ladder: LadderDef) -> PackedStringArray:
	return DeckRules.collection(ladder, picks())


func deck(ladder: LadderDef) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var v: Variant = data.get("deck", [])
	if v is Array:
		for id: Variant in v:
			out.append(str(id))
	return DeckRules.playable(ladder, out, owned(ladder))


func set_deck(cards: PackedStringArray, by_hand: bool = true) -> void:
	data["deck"] = Array(cards)
	if by_hand:
		data["deck_auto"] = false
	flush()


func deck_auto() -> bool:
	return bool(data.get("deck_auto", true))


## Fills in picks and a deck for saves from before the deck builder: each won level with a
## reward counts as having picked that reward.
func ensure_cards(ladder: LadderDef) -> void:
	var v: Variant = data.get("deck", [])
	if v is Array and not (v as Array).is_empty():
		return
	var p: Dictionary = picks()
	for i: int in ladder.level_count():
		if stars(i) > 0 and ladder.levels[i].reward != "" and not p.has(str(i)):
			p[str(i)] = ladder.levels[i].reward
	data["picks"] = p
	data["deck"] = Array(DeckRules.first_deck(ladder, p))
	flush()


## Records the card picked after the first win of a level, once per level. An untouched deck
## takes the new card in. Returns the card it replaced in the deck, if any.
func pick(ladder: LadderDef, level: int, id: String) -> String:
	if picked(level) != "" or not ladder.book.has_card(id):
		return ""
	var cards: PackedStringArray = deck(ladder)
	var p: Dictionary = picks()
	p[str(level)] = id
	data["picks"] = p
	data["offer_pending"] = -1
	var have: PackedStringArray = owned(ladder)
	var replaced: String = ""
	if deck_auto():
		replaced = DeckRules.auto_add(cards, have, id, ladder.book)
	elif DeckRules.can_add(cards, have, id):
		cards.append(id)
	data["deck"] = Array(cards)
	flush()
	return replaced


## A first win whose card is not picked yet, or -1.
func offer_pending() -> int:
	return int(data.get("offer_pending", -1))


func set_offer_pending(level: int) -> void:
	data["offer_pending"] = level
	flush()


# --- Shards and card levels ---


func shards() -> int:
	return int(data.get("shards", 0))


func add_shards(n: int) -> void:
	data["shards"] = maxi(0, shards() + n)
	flush()


func card_level(id: String) -> int:
	var all: Variant = data.get("card_levels", {})
	return clampi(int((all as Dictionary).get(id, 1)), 1, CardLevels.MAX) if all is Dictionary else 1


## Buys the next level of a card you own. False at the top level or when Shards are short.
func upgrade_card(ladder: LadderDef, id: String) -> bool:
	var now: int = card_level(id)
	var price: int = CardLevels.cost(now + 1)
	if now >= CardLevels.MAX or shards() < price or not owned(ladder).has(id):
		return false
	var all: Dictionary = data.get("card_levels", {})
	all[id] = now + 1
	data["card_levels"] = all
	data["shards"] = shards() - price
	flush()
	return true


## The deck as the duel plays it, each card at its level.
func duel_deck(ladder: LadderDef) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for id: String in deck(ladder):
		out.append(CardLevels.tag(id, card_level(id)))
	return out


# --- Echo Powers ---


func rivals_beaten() -> int:
	var n: int = 0
	var all: Dictionary = data.get("stars", {})
	for v: Variant in all.values():
		if int(v) > 0:
			n += 1
	return n


func power_level(kind: int) -> int:
	var all: Variant = data.get("power_levels", {})
	return clampi(int((all as Dictionary).get(str(kind), 1)), 1, EchoPower.MAX) if all is Dictionary else 1


## The power to bring into duels, or EchoPower.NONE. The first power to open is picked for you.
func power_pick() -> int:
	var p: int = int(data.get("power_pick", -1))
	if p >= 0 and EchoPower.is_open(p, rivals_beaten()):
		return p
	return EchoPower.AMPLIFY if EchoPower.is_open(EchoPower.AMPLIFY, rivals_beaten()) else EchoPower.NONE


func set_power_pick(kind: int) -> void:
	if EchoPower.is_open(kind, rivals_beaten()):
		set_value("power_pick", kind)


func upgrade_power(kind: int) -> bool:
	var now: int = power_level(kind)
	var price: int = EchoPower.cost(now + 1)
	if now >= EchoPower.MAX or shards() < price or not EchoPower.is_open(kind, rivals_beaten()):
		return false
	var all: Dictionary = data.get("power_levels", {})
	all[str(kind)] = now + 1
	data["power_levels"] = all
	data["shards"] = shards() - price
	flush()
	return true


# --- Gauntlet and daily duel ---


## The run in progress, or an empty dictionary. Keys: seed, rivals, step, hp, deck.
func gauntlet() -> Dictionary:
	var g: Variant = data.get("gauntlet", {})
	return (g as Dictionary).duplicate(true) if g is Dictionary else {}


func set_gauntlet(run: Dictionary) -> void:
	data["gauntlet"] = run
	flush()


func gauntlet_best() -> int:
	return int(data.get("gauntlet_best", 0))


## Ends a run with this many wins, pays its Shards and keeps the best. Returns the Shards paid.
func end_gauntlet(wins: int, count: int = Gauntlet.LENGTH) -> int:
	var n: int = Gauntlet.pay(wins, count)
	data["gauntlet"] = {}
	data["gauntlet_best"] = maxi(gauntlet_best(), wins)
	data["shards"] = shards() + n
	flush()
	return n


func daily_pick(day: int, newest: int) -> int:
	if int(data.get("daily_pick_day", -1)) != day:
		data["daily_pick_day"] = day
		data["daily_pick"] = DailyDuel.pick(day, newest)
		flush()
	return int(data.get("daily_pick", 0))


func daily_won_today(day: int) -> bool:
	return int(data.get("daily_won", -1)) == day


func daily_streak(day: int) -> int:
	return DailyDuel.streak_now(int(data.get("daily_won", -1)), int(data.get("daily_streak", 0)), day)


## Records a daily duel win and pays its Shards once a day. Returns the Shards paid.
func win_daily(day: int) -> int:
	if daily_won_today(day):
		return 0
	var streak: int = DailyDuel.streak_after(int(data.get("daily_won", -1)), int(data.get("daily_streak", 0)), day)
	data["daily_won"] = day
	data["daily_streak"] = streak
	var n: int = DailyDuel.pay(streak)
	data["shards"] = shards() + n
	flush()
	return n
