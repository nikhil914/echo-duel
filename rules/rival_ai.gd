class_name RivalAi
extends RefCounted
## Picks the rival's card each round. Only public information is used: health,
## echo tracks, its own hand and the foe's whole deck (draw pile, discard and hand
## counted together, so it never knows which of those cards the foe holds).

const IDLE: String = "__idle"
const WIN_SCORE: float = 100.0
const DRAW_SCORE: float = -20.0
const LOOKAHEAD_DISCOUNT: float = 0.8

## dmg, def, lookahead, worst case share, hush bonus
const WEIGHTS: Dictionary = {
	DuelistDef.Style.BRAWLER: [1.3, 0.85, 0.9, 0.0, 0.0],
	DuelistDef.Style.WARDEN: [0.9, 1.25, 1.0, 0.15, 0.1],
	DuelistDef.Style.PLANNER: [1.0, 1.0, 1.6, 0.1, 0.5],
}


static func choose(duel: Duel, side: int, rival: DuelistDef, rng: RandomNumberGenerator) -> int:
	var hand: PackedStringArray = duel.sides[side].hand
	if hand.size() <= 1:
		return 0
	var skill: float = clampf(rival.skill, 0.0, 1.0) if rival != null else 1.0
	if skill < 1.0 and rng.randf() < (1.0 - skill) * 0.45:
		return rng.randi_range(0, hand.size() - 1)
	var style: DuelistDef.Style = rival.style if rival != null else DuelistDef.Style.PLANNER
	var scores: PackedFloat32Array = score_hand(duel, side, style)
	var noise: float = (1.0 - skill) * 6.0
	var best: int = 0
	var best_score: float = -INF
	for i: int in hand.size():
		var s: float = scores[i]
		if noise > 0.0:
			s += rng.randfn(0.0, noise)
		if s > best_score:
			best_score = s
			best = i
	return best


## Score for every card in the side's hand, higher is better.
static func score_hand(duel: Duel, side: int, style: DuelistDef.Style) -> PackedFloat32Array:
	var w: Array = WEIGHTS[style]
	var foe_pool: Dictionary = _foe_pool(duel.sides[1 - side])
	var hand: PackedStringArray = duel.sides[side].hand
	var idle_book: CardBook = _idle_book(duel.book)
	var cache: Dictionary = {}
	var scores: PackedFloat32Array = PackedFloat32Array()
	for id: String in hand:
		if not cache.has(id):
			cache[id] = _score_card(duel, side, id, foe_pool, idle_book, w)
		scores.append(cache[id])
	return scores


## Foe card ids with their copy counts, sorted so the result never depends on order.
static func _foe_pool(foe: Side) -> Dictionary:
	var counts: Dictionary = {}
	for pile: PackedStringArray in [foe.draw_pile, foe.discard, foe.hand]:
		for id: String in pile:
			counts[id] = int(counts.get(id, 0)) + 1
	var keys: Array = counts.keys()
	keys.sort()
	var pool: Dictionary = {}
	for k: String in keys:
		pool[k] = counts[k]
	return pool


static func _score_card(duel: Duel, side: int, id: String, foe_pool: Dictionary, idle_book: CardBook, w: Array) -> float:
	var total: float = 0.0
	var weight_sum: float = 0.0
	var worst: float = INF
	for foe_id: String in foe_pool:
		var n: float = float(foe_pool[foe_id])
		var v: float = _round_value(duel, side, id, foe_id, w)
		total += v * n
		weight_sum += n
		worst = minf(worst, v)
	if weight_sum <= 0.0:
		return 0.0
	var now: float = lerpf(total / weight_sum, worst, float(w[3]))
	return now + float(w[2]) * _echo_value(duel, side, id, idle_book, w)


static func _round_value(duel: Duel, side: int, id: String, foe_id: String, w: Array) -> float:
	var d: Duel = duel.copy()
	var played: PackedStringArray = PackedStringArray(["", ""])
	played[side] = id
	played[1 - side] = foe_id
	var events: Array[Dictionary] = d.resolve(played)
	var v: float = _state_value(duel, d, side, w, true)
	if float(w[4]) > 0.0:
		for e: Dictionary in events:
			if e["cancelled"] and int(e["side"]) != side:
				v += float(w[4]) * float(e["power"])
	return v


## Value of the card's echoes over the next rounds, measured against an empty slot.
static func _echo_value(duel: Duel, side: int, id: String, idle_book: CardBook, w: Array) -> float:
	var me: Side = duel.sides[side]
	var foe: Side = duel.sides[1 - side]
	var base: Duel = duel.copy()
	base.book = idle_book
	var value: float = 0.0
	var factor: float = 1.0
	for k: int in range(1, Duel.ECHO_DEPTH + 1):
		factor *= LOOKAHEAD_DISCOUNT
		var theirs: PackedStringArray = _track(foe.echoes, IDLE, k)
		var with_card: float = _echo_round(duel, base, side, _track(me.echoes, id, k), theirs, w)
		var without: float = _echo_round(duel, base, side, _track(me.echoes, IDLE, k), theirs, w)
		value += factor * (with_card - without)
	return value


## Echo track k rounds from now if `id` is played now and only idle cards follow.
static func _track(echoes: PackedStringArray, id: String, k: int) -> PackedStringArray:
	var t: PackedStringArray = PackedStringArray()
	for i: int in k - 1:
		t.append(IDLE)
	t.append(id)
	for e: String in echoes:
		if t.size() >= Duel.ECHO_DEPTH:
			break
		t.append(e)
	return t


static func _echo_round(start: Duel, base: Duel, side: int, mine: PackedStringArray, theirs: PackedStringArray, w: Array) -> float:
	var d: Duel = base.copy()
	d.sides[side].echoes = mine
	d.sides[1 - side].echoes = theirs
	d.resolve(PackedStringArray([IDLE, IDLE]))
	return _state_value(start, d, side, w, false)


static func _state_value(before: Duel, after: Duel, side: int, w: Array, terminal: bool) -> float:
	var me0: Side = before.sides[side]
	var foe0: Side = before.sides[1 - side]
	var me1: Side = after.sides[side]
	var foe1: Side = after.sides[1 - side]
	var dealt: float = float(foe0.hp - foe1.hp)
	var taken: float = float(me0.hp - me1.hp)
	# Losing health hurts more the less of it is left.
	var danger: float = 1.0 + 0.6 * (1.0 - clampf(float(me0.hp) / float(maxi(1, me0.max_hp)), 0.0, 1.0))
	var v: float = float(w[0]) * dealt - float(w[1]) * danger * taken
	if not terminal:
		return v
	var me_down: bool = me1.hp <= 0
	var foe_down: bool = foe1.hp <= 0
	if me_down and foe_down and me1.hp == foe1.hp:
		return v + DRAW_SCORE
	if me_down and foe_down:
		return v + (WIN_SCORE if me1.hp > foe1.hp else -WIN_SCORE * float(w[1]))
	if foe_down:
		return v + WIN_SCORE
	if me_down:
		return v - WIN_SCORE * float(w[1])
	if before.round + 1 >= before.max_rounds:
		var mine: float = float(me1.hp) / float(maxi(1, me1.max_hp))
		var theirs: float = float(foe1.hp) / float(maxi(1, foe1.max_hp))
		v += WIN_SCORE * 0.5 * signf(mine - theirs)
	return v


## The duel's book plus a powerless card that fills unknown future slots.
static func _idle_book(book: CardBook) -> CardBook:
	var b: CardBook = CardBook.new()
	b.cards = book.cards.duplicate()
	var idle: CardDef = CardDef.new()
	idle.id = IDLE
	idle.kind = CardDef.Kind.GUARD
	b.cards.append(idle)
	return b
