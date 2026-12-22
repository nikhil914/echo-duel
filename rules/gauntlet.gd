class_name Gauntlet
extends RefCounted
## A run of rivals already beaten on the ladder, one after another, with health carried over:
## three rivals until the first clear, five from then on. A win gives some health back. After each win you take one of three boons: a new card for this run, a card level for
## this run, or health back. Nothing in a run changes your deck outside it.

const LENGTH: int = 5
const FIRST_LENGTH: int = 3
## Rivals beaten before the Gauntlet opens.
const OPEN_AFTER: int = 10
const HEAL: int = 8
## Health given back after every win, on top of the boon.
const REST: int = 14
## Shards for each rival beaten in a run, and a bonus for clearing it.
const PAY_PER_WIN: int = 15
const CLEAR_BONUS: int = 50

enum Boon { CARD, LEVEL, HEAL }


static func is_open(rivals_beaten: int) -> bool:
	return rivals_beaten >= OPEN_AFTER


## Rivals in the next run, from the most beaten in any run so far.
static func length(best: int) -> int:
	return LENGTH if best >= FIRST_LENGTH else FIRST_LENGTH


static func rest(hp: int, max_hp: int) -> int:
	return mini(max_hp, maxi(hp, 0) + REST)


## The run's rivals: different beaten levels, easiest first. beaten is how far the
## player has reached (rivals 0 to beaten - 1 count).
static func rivals(seed_value: int, beaten: int, count: int = LENGTH) -> PackedInt32Array:
	var pool: Array[int] = []
	for i: int in maxi(beaten, count):
		pool.append(i)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash("echo-gauntlet-%d" % seed_value)
	var out: Array[int] = []
	while out.size() < count and not pool.is_empty():
		out.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	out.sort()
	return PackedInt32Array(out)


## The three boons after a win: always one of each kind. Returns
## [{"boon": Boon.CARD, "id": card}, {"boon": Boon.LEVEL, "id": card}, {"boon": Boon.HEAL}].
static func boons(ladder: LadderDef, seed_value: int, step: int, deck: PackedStringArray, reached: int) -> Array[Dictionary]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash("echo-boon-%d-%d" % [seed_value, step])
	var pool: PackedStringArray = DeckRules.pool(ladder, maxi(reached - 1, 0))
	var card: String = pool[rng.randi_range(0, pool.size() - 1)]
	var levelable: PackedStringArray = PackedStringArray()
	for id: String in deck:
		var base: String = CardLevels.base_id(id)
		if ladder.book.get_card(id).level < CardLevels.MAX and not levelable.has(base):
			levelable.append(base)
	var out: Array[Dictionary] = [{"boon": Boon.CARD, "id": card}]
	if not levelable.is_empty():
		out.append({"boon": Boon.LEVEL, "id": levelable[rng.randi_range(0, levelable.size() - 1)]})
	out.append({"boon": Boon.HEAL})
	return out


## Applies a boon to a run deck and health. Returns the new health.
static func apply(ladder: LadderDef, boon: Dictionary, deck: PackedStringArray, hp: int, max_hp: int) -> int:
	match int(boon["boon"]):
		Boon.CARD:
			deck.append(str(boon["id"]))
		Boon.LEVEL:
			var base: String = str(boon["id"])
			for i: int in deck.size():
				if CardLevels.base_id(deck[i]) == base:
					var lvl: int = ladder.book.get_card(deck[i]).level
					deck[i] = CardLevels.tag(base, mini(lvl + 1, CardLevels.MAX))
		Boon.HEAL:
			return mini(max_hp, hp + HEAL)
	return hp


static func pay(wins: int, count: int = LENGTH) -> int:
	return PAY_PER_WIN * wins + (CLEAR_BONUS if wins >= count else 0)
