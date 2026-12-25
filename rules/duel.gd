class_name Duel
extends RefCounted
## Two sides pick a card each round at the same time. The round then fires, phase by
## phase, every card on each side's echo track plus the card just played. The played
## card then joins the front of the track and the oldest echo falls off.

const ECHO_DEPTH: int = 3
const ONGOING: int = -1
const DRAW: int = 2

var book: CardBook
var sides: Array[Side] = []
var hand_size: int = 4
var max_rounds: int = 20
var round: int = 0
var winner: int = ONGOING
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _drained: PackedInt32Array = PackedInt32Array([0, 0])

## Echo Power per side: which one, its level, the meter, and whether it was used. Amplify and
## Freeze count down the rounds they still last.
var power: PackedInt32Array = PackedInt32Array([EchoPower.NONE, EchoPower.NONE])
var power_level: PackedInt32Array = PackedInt32Array([1, 1])
var meter: PackedInt32Array = PackedInt32Array([0, 0])
var power_used: Array[bool] = [false, false]
var amplified: PackedInt32Array = PackedInt32Array([0, 0])
var frozen: PackedInt32Array = PackedInt32Array([0, 0])


func setup(card_book: CardBook, names: PackedStringArray, health: PackedInt32Array, decks: Array[PackedStringArray], hand: int, rounds: int, seed_value: int) -> void:
	book = card_book
	hand_size = hand
	max_rounds = rounds
	rng.seed = seed_value
	sides.clear()
	for i: int in 2:
		var s: Side = Side.new()
		s.setup(names[i], health[i], decks[i], rng)
		s.draw_to(hand_size, rng)
		sides.append(s)


func set_power(side: int, kind: int, level: int) -> void:
	power[side] = kind
	power_level[side] = clampi(level, 1, EchoPower.MAX)
	meter[side] = 0
	power_used[side] = false


func power_ready(side: int) -> bool:
	return power[side] != EchoPower.NONE and not power_used[side] and meter[side] >= EchoPower.need(power_level[side]) and not is_over()


## Uses a side's Echo Power before the round is played. False if it is not ready.
func use_power(side: int) -> bool:
	if not power_ready(side):
		return false
	var me: Side = sides[side]
	match power[side]:
		EchoPower.AMPLIFY:
			amplified[side] = 1
		EchoPower.FREEZE:
			frozen[1 - side] = EchoPower.FREEZE_ROUNDS[1 if power_level[side] >= EchoPower.MAX else 0]
		EchoPower.REWIND:
			if me.echoes.is_empty():
				return false
			var id: String = me.echoes[0]
			me.echoes.remove_at(0)
			var at: int = me.discard.rfind(id)
			if at >= 0:
				me.discard.remove_at(at)
			me.hand.append(id)
			if power_level[side] >= EchoPower.MAX:
				me.hp = mini(me.max_hp, me.hp + EchoPower.REWIND_HEAL)
	power_used[side] = true
	return true


func is_over() -> bool:
	return winner != ONGOING


## Plays hand cards by index for both sides and returns the round's events in order.
func play_round(index_a: int, index_b: int) -> Array[Dictionary]:
	var played: PackedStringArray = PackedStringArray([sides[0].take_from_hand(index_a), sides[1].take_from_hand(index_b)])
	var events: Array[Dictionary] = resolve(played)
	for i: int in 2:
		if power[i] != EchoPower.NONE and not power_used[i]:
			for e: Dictionary in events:
				if int(e["side"]) == i and e["echo"] and not e["cancelled"]:
					meter[i] += 1
		amplified[i] = maxi(0, amplified[i] - 1)
		frozen[i] = maxi(0, frozen[i] - 1)
	for i: int in 2:
		sides[i].push_echo(played[i], ECHO_DEPTH)
		sides[i].guard = 0
		sides[i].charge = 0
	round += 1
	_check_winner()
	if not is_over():
		for s: Side in sides:
			s.draw_to(hand_size, rng)
	return events


## Fires the echo tracks and the two played cards. Does not touch hands or tracks.
func resolve(played: PackedStringArray) -> Array[Dictionary]:
	var actions: Array[Dictionary] = []
	for i: int in 2:
		for id: String in sides[i].echoes:
			var a: Dictionary = _action(i, id, true)
			if amplified[i] > 0:
				var card: CardDef = book.get_card(id)
				a["power"] = card.play_power + (EchoPower.AMPLIFY_BONUS if power_level[i] >= EchoPower.MAX else 0)
			actions.append(a)
		actions.append(_action(i, played[i], false))
	for a: Dictionary in actions:
		if a["echo"] and frozen[int(a["side"])] > 0:
			a["cancelled"] = true
			a["frozen"] = true
	_apply_hush(actions)
	_apply_resound(actions)
	var events: Array[Dictionary] = []
	for phase: int in [CardDef.Kind.HUSH, CardDef.Kind.GUARD, CardDef.Kind.BREAK, CardDef.Kind.CHARGE, CardDef.Kind.STRIKE, CardDef.Kind.MEND]:
		for a: Dictionary in actions:
			if _phase_of(a["kind"]) != phase:
				continue
			if not a["cancelled"]:
				_fire(a)
			events.append(a)
		if phase == CardDef.Kind.STRIKE:
			_apply_drain()
			events.append_array(_apply_feedback(actions))
	return events


## A Resound that fires makes its side's newest other echo fire once more this round.
func _apply_resound(actions: Array[Dictionary]) -> void:
	var extra: Array[Dictionary] = []
	for a: Dictionary in actions:
		if a["cancelled"] or book.get_card(a["card"]).effect != "resound":
			continue
		for b: Dictionary in actions:
			if b["side"] == a["side"] and b["echo"] and not b["cancelled"] and book.get_card(b["card"]).effect != "resound":
				var again: Dictionary = b.duplicate()
				again["echo"] = false
				again["resound"] = true
				extra.append(again)
				break
	actions.append_array(extra)


## A Feedback that fired hits back after the attacks for half the damage its side blocked,
## once per side however many Feedbacks fired.
func _apply_feedback(actions: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var done: Array[bool] = [false, false]
	for a: Dictionary in actions:
		if a["cancelled"] or book.get_card(a["card"]).effect != "feedback":
			continue
		var side: int = int(a["side"])
		if done[side]:
			continue
		done[side] = true
		var blocked: int = 0
		for b: Dictionary in actions:
			if int(b["side"]) != side and not b["cancelled"]:
				blocked += int(b["blocked"])
		var hit: int = blocked / 2
		if hit <= 0:
			continue
		sides[1 - side].hp -= hit
		out.append({
			"side": side,
			"card": a["card"],
			"echo": false,
			"kind": CardDef.Kind.PIERCE,
			"power": hit,
			"amount": hit,
			"blocked": 0,
			"recoil": 0,
			"cancelled": false,
			"feedback": true,
		})
	return out


func copy() -> Duel:
	var d: Duel = Duel.new()
	d.book = book
	d.hand_size = hand_size
	d.max_rounds = max_rounds
	d.round = round
	d.winner = winner
	d.rng.seed = rng.seed
	d.rng.state = rng.state
	for s: Side in sides:
		d.sides.append(s.copy())
	d.power = power.duplicate()
	d.power_level = power_level.duplicate()
	d.meter = meter.duplicate()
	d.power_used = power_used.duplicate()
	d.amplified = amplified.duplicate()
	d.frozen = frozen.duplicate()
	return d


func _action(side: int, id: String, echo: bool) -> Dictionary:
	var card: CardDef = book.get_card(id)
	var p: int = card.power(echo)
	match card.effect:
		"crescendo":
			p += _others(side, echo).size()
		"overtone":
			var kinds: Dictionary = {}
			for other: String in _others(side, echo):
				kinds[book.get_card(other).kind] = true
			p += kinds.size()
	return {
		"side": side,
		"card": id,
		"echo": echo,
		"kind": card.kind,
		"power": p,
		"amount": 0,
		"blocked": 0,
		"recoil": 0,
		"cancelled": false,
	}


## The other cards on a side's track when one of its cards fires: the whole track for the
## card just played, the rest of it for an echo.
func _others(side: int, echo: bool) -> PackedStringArray:
	var track: PackedStringArray = sides[side].echoes
	return track.slice(1) if echo and not track.is_empty() else track


## Each hush cancels that many of the rival's newest echoes that are not hushes. A Muffle
## starts from the rival's oldest echo instead.
func _apply_hush(actions: Array[Dictionary]) -> void:
	for a: Dictionary in actions:
		if a["kind"] != CardDef.Kind.HUSH:
			continue
		var left: int = int(a["power"])
		var order: Array[Dictionary] = actions.duplicate()
		if book.get_card(a["card"]).effect == "muffle":
			order.reverse()
		for b: Dictionary in order:
			if left <= 0:
				break
			if b["side"] == a["side"] or not b["echo"] or b["cancelled"] or b["kind"] == CardDef.Kind.HUSH:
				continue
			b["cancelled"] = true
			left -= 1
		a["amount"] = int(a["power"]) - left


func _phase_of(kind: int) -> int:
	if kind == CardDef.Kind.PIERCE or kind == CardDef.Kind.DRAIN:
		return CardDef.Kind.STRIKE
	return kind


func _fire(a: Dictionary) -> void:
	var me: Side = sides[a["side"]]
	var foe: Side = sides[1 - int(a["side"])]
	var p: int = int(a["power"])
	var card: CardDef = book.get_card(a["card"])
	match int(a["kind"]):
		CardDef.Kind.GUARD:
			me.guard += p
			a["amount"] = p
		CardDef.Kind.BREAK:
			var removed: int = mini(p, foe.guard)
			foe.guard -= removed
			a["amount"] = removed
		CardDef.Kind.CHARGE:
			me.charge += p
			a["amount"] = p
		CardDef.Kind.STRIKE, CardDef.Kind.DRAIN:
			var dmg: int = p + me.charge if p > 0 else 0
			var blocked: int = mini(dmg, foe.guard)
			foe.guard -= blocked
			var dealt: int = dmg - blocked
			foe.hp -= dealt
			a["amount"] = dealt
			a["blocked"] = blocked
			if a["kind"] == CardDef.Kind.DRAIN:
				_drained[a["side"]] += dealt
		CardDef.Kind.PIERCE:
			var hit: int = p + me.charge if p > 0 else 0
			foe.hp -= hit
			a["amount"] = hit
		CardDef.Kind.MEND:
			var healed: int = 0 if me.is_down() else clampi(me.max_hp - me.hp, 0, p)
			me.hp += healed
			a["amount"] = healed
	if card.recoil > 0 and card.is_attack():
		me.hp -= card.recoil
		a["recoil"] = card.recoil


## Drain heals land after every attack of the round, so seat order cannot change them.
func _apply_drain() -> void:
	for i: int in 2:
		sides[i].hp = mini(sides[i].max_hp, sides[i].hp + _drained[i])
		_drained[i] = 0


## Who wins when both sides fall in the same round: the one less far below zero.
static func closer_down(hp_a: int, hp_b: int) -> int:
	if hp_a == hp_b:
		return DRAW
	return 0 if hp_a > hp_b else 1


func _check_winner() -> void:
	var down_a: bool = sides[0].is_down()
	var down_b: bool = sides[1].is_down()
	if down_a and down_b:
		winner = closer_down(sides[0].hp, sides[1].hp)
	elif down_a:
		winner = 1
	elif down_b:
		winner = 0
	elif round >= max_rounds:
		var share_a: float = float(sides[0].hp) / float(sides[0].max_hp)
		var share_b: float = float(sides[1].hp) / float(sides[1].max_hp)
		if is_equal_approx(share_a, share_b):
			winner = DRAW
		else:
			winner = 0 if share_a > share_b else 1
