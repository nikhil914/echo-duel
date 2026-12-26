extends GutTest
## Duel rules checked against a fixed card set so data balance changes do not move
## the numbers here.

const K := CardDef.Kind

## id, kind, play, echo, recoil
const CARDS: Array = [
	["hit", K.STRIKE, 3, 2, 0],
	["big", K.STRIKE, 5, 1, 0],
	["late", K.STRIKE, 0, 4, 0],
	["burn", K.STRIKE, 7, 3, 1],
	["pin", K.PIERCE, 2, 2, 0],
	["sap", K.DRAIN, 2, 2, 0],
	["wall", K.GUARD, 5, 2, 0],
	["crack", K.BREAK, 4, 2, 0],
	["pump", K.CHARGE, 2, 1, 0],
	["heal", K.MEND, 4, 1, 0],
	["hush", K.HUSH, 1, 1, 0],
	["hush2", K.HUSH, 2, 0, 0],
	["idle", K.MEND, 0, 0, 0],
]

const DECK: Array = ["hit", "big", "late", "pin", "sap", "wall", "crack", "pump", "heal", "idle"]

var book: CardBook


func before_each() -> void:
	book = CardBook.new()
	for row: Array in CARDS:
		var c: CardDef = CardDef.new()
		c.id = row[0]
		c.title = row[0]
		c.kind = row[1]
		c.play_power = row[2]
		c.echo_power = row[3]
		c.recoil = row[4]
		book.cards.append(c)


func _duel(hp_a: int = 30, hp_b: int = 30, rounds: int = 20, seed_value: int = 7, deck: Array = DECK) -> Duel:
	var d: Duel = Duel.new()
	var decks: Array[PackedStringArray] = [PackedStringArray(deck), PackedStringArray(deck)]
	d.setup(book, PackedStringArray(["A", "B"]), PackedInt32Array([hp_a, hp_b]), decks, 4, rounds, seed_value)
	return d


## A duel at full 30 max HP where side 0 has already lost some health.
func _hurt(hp_a: int) -> Duel:
	var d: Duel = _duel()
	d.sides[0].hp = hp_a
	return d


func _resolve(d: Duel, a: String, b: String) -> Array[Dictionary]:
	return d.resolve(PackedStringArray([a, b]))


## Puts the given cards in each hand and plays the first of each.
func _play(d: Duel, a: String, b: String) -> Array[Dictionary]:
	d.sides[0].hand = PackedStringArray([a])
	d.sides[1].hand = PackedStringArray([b])
	return d.play_round(0, 0)


func _find(events: Array[Dictionary], side: int, card: String, echo: bool) -> Dictionary:
	for e: Dictionary in events:
		if e["side"] == side and e["card"] == card and e["echo"] == echo:
			return e
	return {}


# --- single cards ---------------------------------------------------------------


func test_strike_hits_at_play_power() -> void:
	var d: Duel = _duel()
	var events: Array[Dictionary] = _resolve(d, "hit", "idle")
	assert_eq(d.sides[1].hp, 27)
	assert_eq(_find(events, 0, "hit", false)["amount"], 3)


func test_echo_fires_at_echo_power() -> void:
	var d: Duel = _duel()
	d.sides[0].echoes = PackedStringArray(["hit"])
	var events: Array[Dictionary] = _resolve(d, "idle", "idle")
	assert_eq(d.sides[1].hp, 28)
	var e: Dictionary = _find(events, 0, "hit", true)
	assert_eq(e["power"], 2)
	assert_eq(e["amount"], 2)


func test_zero_power_play_deals_nothing_even_with_charge() -> void:
	var d: Duel = _duel()
	d.sides[0].echoes = PackedStringArray(["pump"])
	_resolve(d, "late", "idle")
	assert_eq(d.sides[1].hp, 30)
	d.sides[0].echoes = PackedStringArray(["late"])
	d.sides[0].charge = 0
	_resolve(d, "idle", "idle")
	assert_eq(d.sides[1].hp, 26)


func test_every_echo_on_track_fires() -> void:
	var d: Duel = _duel()
	d.sides[0].echoes = PackedStringArray(["hit", "big", "late"])
	_resolve(d, "hit", "idle")
	assert_eq(d.sides[1].hp, 30 - 2 - 1 - 4 - 3)


# --- phase order ----------------------------------------------------------------


func test_events_follow_phase_order() -> void:
	var d: Duel = _duel()
	d.sides[0].echoes = PackedStringArray(["heal", "hit", "pump"])
	d.sides[1].echoes = PackedStringArray(["crack", "wall", "hush"])
	var events: Array[Dictionary] = _resolve(d, "sap", "pin")
	var order: Array = []
	for e: Dictionary in events:
		order.append(e["kind"])
	assert_eq(order, [K.HUSH, K.GUARD, K.BREAK, K.CHARGE, K.STRIKE, K.DRAIN, K.PIERCE, K.MEND])
	assert_eq(events.size(), 8)


func test_guard_is_up_before_attacks_from_either_side() -> void:
	var d: Duel = _duel()
	var events: Array[Dictionary] = _resolve(d, "hit", "wall")
	assert_eq(d.sides[1].hp, 30)
	assert_eq(_find(events, 0, "hit", false)["blocked"], 3)
	assert_eq(d.sides[1].guard, 2)


func test_guard_is_used_up_across_attacks() -> void:
	var d: Duel = _duel()
	d.sides[0].echoes = PackedStringArray(["hit", "hit"])
	var events: Array[Dictionary] = _resolve(d, "idle", "wall")
	var first: Dictionary = events.filter(func(e: Dictionary) -> bool: return e["card"] == "hit")[0]
	var second: Dictionary = events.filter(func(e: Dictionary) -> bool: return e["card"] == "hit")[1]
	assert_eq(first["blocked"], 2)
	assert_eq(first["amount"], 0)
	assert_eq(second["blocked"], 2)
	assert_eq(second["amount"], 0)
	assert_eq(d.sides[1].guard, 1)
	assert_eq(d.sides[1].hp, 30)
	_resolve(d, "idle", "idle")
	assert_eq(d.sides[1].hp, 27)


func test_echoed_guard_stacks_with_played_guard() -> void:
	var d: Duel = _duel()
	d.sides[1].echoes = PackedStringArray(["wall"])
	_resolve(d, "idle", "wall")
	assert_eq(d.sides[1].guard, 7)


func test_break_strips_guard_before_attacks() -> void:
	var d: Duel = _duel()
	d.sides[0].echoes = PackedStringArray(["big"])
	var events: Array[Dictionary] = _resolve(d, "crack", "wall")
	assert_eq(_find(events, 0, "crack", false)["amount"], 4)
	var hit: Dictionary = _find(events, 0, "big", true)
	assert_eq(hit["blocked"], 1)
	assert_eq(hit["amount"], 0)
	assert_eq(d.sides[1].guard, 0)


func test_break_with_attack_gets_through() -> void:
	var d: Duel = _duel()
	d.sides[0].echoes = PackedStringArray(["crack"])
	_resolve(d, "hit", "wall")
	assert_eq(d.sides[1].hp, 30)
	d.sides[1].guard = 0
	d.sides[0].echoes = PackedStringArray(["crack"])
	d.sides[1].echoes = PackedStringArray()
	_resolve(d, "big", "wall")
	assert_eq(d.sides[1].hp, 28)


func test_break_removes_no_more_than_guard() -> void:
	var d: Duel = _duel()
	d.sides[1].echoes = PackedStringArray(["wall"])
	var events: Array[Dictionary] = _resolve(d, "crack", "idle")
	assert_eq(_find(events, 0, "crack", false)["amount"], 2)
	assert_eq(d.sides[1].guard, 0)
	d.sides[1].echoes = PackedStringArray()
	events = _resolve(d, "crack", "idle")
	assert_eq(_find(events, 0, "crack", false)["amount"], 0)


func test_break_does_not_touch_own_guard() -> void:
	var d: Duel = _duel()
	d.sides[0].echoes = PackedStringArray(["wall"])
	_resolve(d, "crack", "idle")
	assert_eq(d.sides[0].guard, 2)


# --- charge ---------------------------------------------------------------------


func test_charge_adds_to_every_attack_including_echoes() -> void:
	var d: Duel = _duel()
	d.sides[0].echoes = PackedStringArray(["hit", "big"])
	var events: Array[Dictionary] = _resolve(d, "pump", "idle")
	assert_eq(_find(events, 0, "hit", true)["amount"], 4)
	assert_eq(_find(events, 0, "big", true)["amount"], 3)
	assert_eq(d.sides[1].hp, 23)


func test_echoed_charge_adds_to_played_attack() -> void:
	var d: Duel = _duel()
	d.sides[0].echoes = PackedStringArray(["pump", "pump"])
	_resolve(d, "big", "idle")
	assert_eq(d.sides[0].charge, 2)
	assert_eq(d.sides[1].hp, 23)


func test_charge_applies_to_pierce_and_drain() -> void:
	var d: Duel = _hurt(20)
	d.sides[0].echoes = PackedStringArray(["pin"])
	_resolve(d, "pump", "wall")
	assert_eq(d.sides[1].hp, 26)
	d = _hurt(20)
	d.sides[0].echoes = PackedStringArray(["sap"])
	_resolve(d, "pump", "idle")
	assert_eq(d.sides[1].hp, 26)
	assert_eq(d.sides[0].hp, 24)


func test_charge_only_helps_its_owner() -> void:
	var d: Duel = _duel()
	_resolve(d, "pump", "hit")
	assert_eq(d.sides[0].hp, 27)


# --- pierce, drain, mend, recoil -----------------------------------------------


func test_pierce_ignores_and_keeps_guard() -> void:
	var d: Duel = _duel()
	var events: Array[Dictionary] = _resolve(d, "pin", "wall")
	assert_eq(d.sides[1].hp, 28)
	assert_eq(d.sides[1].guard, 5)
	assert_eq(_find(events, 0, "pin", false)["blocked"], 0)


func test_drain_heals_only_what_lands() -> void:
	var d: Duel = _hurt(20)
	d.sides[0].echoes = PackedStringArray(["sap"])
	# The rival's echoed guard of 2 soaks the echoed drain, the played drain lands in full.
	d.sides[1].echoes = PackedStringArray(["wall"])
	var events: Array[Dictionary] = _resolve(d, "sap", "idle")
	assert_eq(_find(events, 0, "sap", true)["amount"], 0)
	assert_eq(_find(events, 0, "sap", false)["amount"], 2)
	assert_eq(d.sides[1].hp, 28)
	assert_eq(d.sides[0].hp, 22)


func test_drain_partly_blocked_heals_the_rest() -> void:
	var d: Duel = _hurt(20)
	d.sides[1].guard = 1
	_resolve(d, "sap", "idle")
	assert_eq(d.sides[1].hp, 29)
	assert_eq(d.sides[0].hp, 21)


func test_drain_heal_caps_at_max_hp() -> void:
	var d: Duel = _hurt(29)
	_resolve(d, "sap", "idle")
	assert_eq(d.sides[1].hp, 28)
	assert_eq(d.sides[0].hp, 30)


func test_mend_heals_and_caps_at_max() -> void:
	var d: Duel = _hurt(28)
	var events: Array[Dictionary] = _resolve(d, "heal", "idle")
	assert_eq(d.sides[0].hp, 30)
	assert_eq(_find(events, 0, "heal", false)["amount"], 2)
	events = _resolve(d, "heal", "idle")
	assert_eq(d.sides[0].hp, 30)
	assert_eq(_find(events, 0, "heal", false)["amount"], 0)


func test_mend_comes_after_attacks() -> void:
	var d: Duel = _duel()
	_resolve(d, "heal", "hit")
	assert_eq(d.sides[0].hp, 30)


func test_echoed_mend_heals_at_echo_power() -> void:
	var d: Duel = _hurt(20)
	d.sides[0].echoes = PackedStringArray(["heal"])
	_resolve(d, "heal", "idle")
	assert_eq(d.sides[0].hp, 25)


func test_recoil_hits_owner_on_play_and_echo() -> void:
	var d: Duel = _duel()
	var events: Array[Dictionary] = _resolve(d, "burn", "idle")
	assert_eq(d.sides[0].hp, 29)
	assert_eq(d.sides[1].hp, 23)
	assert_eq(_find(events, 0, "burn", false)["recoil"], 1)
	d.sides[0].echoes = PackedStringArray(["burn", "burn"])
	_resolve(d, "idle", "idle")
	assert_eq(d.sides[0].hp, 27)
	assert_eq(d.sides[1].hp, 17)


func test_recoil_lands_even_when_fully_blocked() -> void:
	var d: Duel = _duel()
	d.sides[1].guard = 20
	_resolve(d, "burn", "idle")
	assert_eq(d.sides[1].hp, 30)
	assert_eq(d.sides[0].hp, 29)


func test_recoil_ignores_owner_guard() -> void:
	var d: Duel = _duel()
	_resolve(d, "burn", "idle")
	d.sides[0].hp = 30
	d.sides[0].echoes = PackedStringArray(["wall"])
	_resolve(d, "burn", "idle")
	assert_eq(d.sides[0].hp, 29)


# --- hush -----------------------------------------------------------------------


func test_hush_cancels_newest_rival_echo() -> void:
	var d: Duel = _duel()
	d.sides[0].echoes = PackedStringArray(["big", "hit", "late"])
	var events: Array[Dictionary] = _resolve(d, "idle", "hush")
	assert_true(_find(events, 0, "big", true)["cancelled"])
	assert_false(_find(events, 0, "hit", true)["cancelled"])
	assert_false(_find(events, 0, "late", true)["cancelled"])
	assert_eq(_find(events, 1, "hush", false)["amount"], 1)
	assert_eq(d.sides[1].hp, 24)


func test_cancelled_echo_has_no_effect() -> void:
	var d: Duel = _duel()
	d.sides[0].echoes = PackedStringArray(["burn"])
	var events: Array[Dictionary] = _resolve(d, "idle", "hush")
	var e: Dictionary = _find(events, 0, "burn", true)
	assert_true(e["cancelled"])
	assert_eq(e["amount"], 0)
	assert_eq(e["recoil"], 0)
	assert_eq(d.sides[0].hp, 30)
	assert_eq(d.sides[1].hp, 30)


func test_cancelled_guard_and_charge_do_nothing() -> void:
	var d: Duel = _duel()
	d.sides[1].echoes = PackedStringArray(["wall"])
	_resolve(d, "hush", "idle")
	assert_eq(d.sides[1].guard, 0)
	d.sides[0].echoes = PackedStringArray(["pump"])
	d.sides[1].echoes = PackedStringArray()
	_resolve(d, "hit", "hush")
	assert_eq(d.sides[0].charge, 0)


func test_hush_skips_rival_hush_echoes() -> void:
	var d: Duel = _duel()
	d.sides[0].echoes = PackedStringArray(["hush", "hit"])
	var events: Array[Dictionary] = _resolve(d, "idle", "hush")
	assert_false(_find(events, 0, "hush", true)["cancelled"])
	assert_true(_find(events, 0, "hit", true)["cancelled"])


func test_hush_never_cancels_own_echoes() -> void:
	var d: Duel = _duel()
	d.sides[1].echoes = PackedStringArray(["hit"])
	var events: Array[Dictionary] = _resolve(d, "idle", "hush")
	assert_false(_find(events, 1, "hit", true)["cancelled"])
	assert_eq(_find(events, 1, "hush", false)["amount"], 0)
	assert_eq(d.sides[0].hp, 28)


func test_hush_never_cancels_played_cards() -> void:
	var d: Duel = _duel()
	var events: Array[Dictionary] = _resolve(d, "big", "hush")
	assert_false(_find(events, 0, "big", false)["cancelled"])
	assert_eq(d.sides[1].hp, 25)
	d.sides[0].echoes = PackedStringArray(["hit"])
	events = _resolve(d, "big", "hush2")
	assert_true(_find(events, 0, "hit", true)["cancelled"])
	assert_false(_find(events, 0, "big", false)["cancelled"])
	assert_eq(_find(events, 1, "hush2", false)["amount"], 1)


func test_hush_of_two_cancels_two_newest() -> void:
	var d: Duel = _duel()
	d.sides[0].echoes = PackedStringArray(["big", "hush", "hit", "late"])
	var events: Array[Dictionary] = _resolve(d, "idle", "hush2")
	assert_true(_find(events, 0, "big", true)["cancelled"])
	assert_true(_find(events, 0, "hit", true)["cancelled"])
	assert_false(_find(events, 0, "late", true)["cancelled"])
	assert_eq(_find(events, 1, "hush2", false)["amount"], 2)


func test_two_hushes_cancel_different_echoes() -> void:
	var d: Duel = _duel()
	d.sides[0].echoes = PackedStringArray(["big", "hit", "late"])
	d.sides[1].echoes = PackedStringArray(["hush"])
	var events: Array[Dictionary] = _resolve(d, "idle", "hush")
	assert_true(_find(events, 0, "big", true)["cancelled"])
	assert_true(_find(events, 0, "hit", true)["cancelled"])
	assert_false(_find(events, 0, "late", true)["cancelled"])
	assert_eq(d.sides[1].hp, 26)


func test_both_sides_hush_each_other() -> void:
	var d: Duel = _duel()
	d.sides[0].echoes = PackedStringArray(["hit"])
	d.sides[1].echoes = PackedStringArray(["big"])
	_resolve(d, "hush", "hush")
	assert_eq(d.sides[0].hp, 30)
	assert_eq(d.sides[1].hp, 30)


func test_echoed_hush_uses_echo_power() -> void:
	var d: Duel = _duel()
	d.sides[0].echoes = PackedStringArray(["hit", "big"])
	d.sides[1].echoes = PackedStringArray(["hush2"])
	var events: Array[Dictionary] = _resolve(d, "idle", "idle")
	assert_false(_find(events, 0, "hit", true)["cancelled"])
	assert_eq(_find(events, 1, "hush2", true)["amount"], 0)


# --- rounds, echo track, resets -------------------------------------------------


func test_echo_track_keeps_three_newest_first() -> void:
	var d: Duel = _duel()
	_play(d, "hit", "idle")
	_play(d, "big", "idle")
	_play(d, "late", "idle")
	assert_eq(d.sides[0].echoes, PackedStringArray(["late", "big", "hit"]))
	_play(d, "pin", "idle")
	assert_eq(d.sides[0].echoes, PackedStringArray(["pin", "late", "big"]))
	assert_eq(d.sides[1].echoes.size(), Duel.ECHO_DEPTH)


func test_card_fires_four_times_then_stops() -> void:
	var d: Duel = _duel()
	var dealt: Array = []
	for card: String in ["hit", "idle", "idle", "idle", "idle"]:
		var events: Array[Dictionary] = _play(d, card, "idle")
		var total: int = 0
		for e: Dictionary in events:
			if e["card"] == "hit":
				total += int(e["amount"])
		dealt.append(total)
	assert_eq(dealt, [3, 2, 2, 2, 0])


func test_round_echoes_fire_before_played_card_joins_track() -> void:
	var d: Duel = _duel()
	var events: Array[Dictionary] = _play(d, "hit", "idle")
	assert_eq(events.filter(func(e: Dictionary) -> bool: return e["echo"]).size(), 0)
	assert_eq(d.sides[0].echoes, PackedStringArray(["hit"]))


func test_guard_and_charge_reset_each_round() -> void:
	var d: Duel = _duel()
	_play(d, "pump", "wall")
	assert_eq(d.sides[0].charge, 0)
	assert_eq(d.sides[1].guard, 0)
	var events: Array[Dictionary] = _play(d, "hit", "idle")
	# Only the echoed guard (2) and echoed charge (1) count this round.
	var hit: Dictionary = _find(events, 0, "hit", false)
	assert_eq(hit["blocked"], 2)
	assert_eq(hit["amount"], 2)
	assert_eq(d.sides[1].hp, 28)


func test_unused_guard_does_not_carry_over() -> void:
	var d: Duel = _duel()
	_play(d, "idle", "wall")
	d.sides[1].echoes = PackedStringArray()
	_play(d, "hit", "idle")
	assert_eq(d.sides[1].hp, 27)


func test_round_counter_and_hand_refill() -> void:
	var d: Duel = _duel()
	assert_eq(d.sides[0].hand.size(), 4)
	d.play_round(0, 3)
	assert_eq(d.round, 1)
	for s: Side in d.sides:
		assert_eq(s.hand.size(), 4)
		assert_eq(s.discard.size(), 1)
		assert_eq(s.hand.size() + s.draw_pile.size() + s.discard.size(), DECK.size())


func test_deck_cycles_through_discard() -> void:
	var d: Duel = _duel(1000, 1000, 50)
	for i: int in 30:
		assert_false(d.is_over())
		d.play_round(0, 0)
		for s: Side in d.sides:
			assert_eq(s.hand.size(), 4)
			assert_eq(s.hand.size() + s.draw_pile.size() + s.discard.size(), DECK.size())


func test_played_card_moves_to_discard() -> void:
	var d: Duel = _duel()
	var id: String = d.sides[0].hand[2]
	d.play_round(2, 0)
	assert_true(d.sides[0].discard.has(id))
	assert_eq(d.sides[0].echoes[0], id)


# --- winner ---------------------------------------------------------------------


func test_knockout_wins() -> void:
	var d: Duel = _duel(30, 3)
	_play(d, "hit", "idle")
	assert_true(d.is_over())
	assert_eq(d.winner, 0)
	d = _duel(5, 30)
	_play(d, "idle", "big")
	assert_eq(d.winner, 1)


func test_simultaneous_knockout_is_draw() -> void:
	var d: Duel = _duel(3, 3)
	_play(d, "hit", "hit")
	assert_true(d.sides[0].is_down())
	assert_true(d.sides[1].is_down())
	assert_eq(d.winner, Duel.DRAW)


func test_double_knockout_goes_to_the_one_less_below_zero() -> void:
	var d: Duel = _duel(3, 1)
	_play(d, "hit", "hit")
	assert_true(d.sides[0].is_down() and d.sides[1].is_down())
	assert_eq(d.winner, 0)
	d = _duel(1, 3)
	_play(d, "hit", "hit")
	assert_eq(d.winner, 1)


func test_recoil_knockout_on_winning_blow_is_draw() -> void:
	var d: Duel = _duel(1, 7)
	_play(d, "burn", "idle")
	assert_eq(d.winner, Duel.DRAW)


func test_drain_can_save_from_knockout() -> void:
	var d: Duel = _duel()
	d.sides[0].hp = 2
	_play(d, "sap", "hit")
	assert_eq(d.sides[0].hp, 1)
	assert_false(d.is_over())


func test_no_refill_after_knockout() -> void:
	var d: Duel = _duel(30, 3)
	d.sides[0].hand = PackedStringArray(["hit", "idle", "idle", "idle"])
	d.sides[1].hand = PackedStringArray(["idle", "idle", "idle", "idle"])
	d.play_round(0, 0)
	assert_true(d.is_over())
	assert_eq(d.sides[0].hand.size(), 3)


func test_not_over_before_max_rounds() -> void:
	var d: Duel = _duel(30, 30, 3)
	_play(d, "idle", "idle")
	_play(d, "idle", "idle")
	assert_false(d.is_over())
	assert_eq(d.winner, Duel.ONGOING)
	_play(d, "idle", "idle")
	assert_true(d.is_over())


func test_max_rounds_goes_to_higher_hp_share() -> void:
	var d: Duel = _duel(40, 30, 1)
	d.sides[0].hp = 20
	d.sides[1].hp = 18
	_play(d, "idle", "idle")
	assert_eq(d.winner, 1)
	d = _duel(40, 30, 1)
	d.sides[0].hp = 30
	d.sides[1].hp = 18
	_play(d, "idle", "idle")
	assert_eq(d.winner, 0)


func test_max_rounds_equal_share_is_draw() -> void:
	var d: Duel = _duel(40, 30, 1)
	d.sides[0].hp = 20
	d.sides[1].hp = 15
	_play(d, "idle", "idle")
	assert_eq(d.winner, Duel.DRAW)


func test_knockout_beats_max_rounds_share() -> void:
	var d: Duel = _duel(30, 3, 1)
	d.sides[0].hp = 1
	_play(d, "hit", "idle")
	assert_eq(d.winner, 0)


# --- copy and determinism -------------------------------------------------------


func _snapshot(d: Duel) -> Array:
	var out: Array = [d.round, d.winner]
	for s: Side in d.sides:
		out.append_array([s.hp, s.guard, s.charge, s.echoes, s.hand, s.draw_pile, s.discard])
	return out


func test_copy_is_independent() -> void:
	var d: Duel = _duel()
	d.play_round(0, 0)
	var before: Array = _snapshot(d)
	var c: Duel = d.copy()
	assert_eq(_snapshot(c), before)
	assert_ne(c.sides[0], d.sides[0])
	assert_eq(c.book, d.book)
	c.sides[0].hp = 1
	c.sides[1].echoes.append("big")
	c.sides[0].draw_pile.clear()
	c.play_round(0, 0)
	c.rng.randi()
	assert_eq(_snapshot(d), before)
	assert_ne(c.rng.state, d.rng.state)


func test_copy_plays_on_identically() -> void:
	var d: Duel = _duel(60, 60, 40)
	d.play_round(1, 2)
	var c: Duel = d.copy()
	for i: int in 12:
		var ev_a: Array[Dictionary] = d.play_round(i % 4, (i + 1) % 4)
		var ev_b: Array[Dictionary] = c.play_round(i % 4, (i + 1) % 4)
		assert_eq(ev_a, ev_b)
		assert_eq(_snapshot(c), _snapshot(d))
		if d.is_over():
			break


func test_same_seed_same_duel() -> void:
	var a: Duel = _duel(60, 60, 40, 1234)
	var b: Duel = _duel(60, 60, 40, 1234)
	assert_eq(_snapshot(a), _snapshot(b))
	for i: int in 20:
		if a.is_over():
			break
		assert_eq(a.play_round(i % 4, 3 - i % 4), b.play_round(i % 4, 3 - i % 4))
		assert_eq(_snapshot(a), _snapshot(b))


func test_different_seeds_deal_differently() -> void:
	var first: Array = _snapshot(_duel(30, 30, 20, 1))
	var differs: bool = false
	for s: int in range(2, 10):
		if _snapshot(_duel(30, 30, 20, s)) != first:
			differs = true
	assert_true(differs)


func test_resolve_leaves_hands_and_tracks_alone() -> void:
	var d: Duel = _duel()
	var hand: PackedStringArray = d.sides[0].hand.duplicate()
	d.sides[0].echoes = PackedStringArray(["hit"])
	_resolve(d, "big", "idle")
	assert_eq(d.sides[0].hand, hand)
	assert_eq(d.sides[0].echoes, PackedStringArray(["hit"]))
	assert_eq(d.round, 0)


# --- fairness -------------------------------------------------------------------


## Plays the same pair of cards with the sides swapped and returns both end states.
func _mirror(card_a: String, card_b: String, hp_a: int, hp_b: int) -> Array:
	var d: Duel = _duel()
	d.sides[0].hp = hp_a
	d.sides[1].hp = hp_b
	_resolve(d, card_a, card_b)
	var m: Duel = _duel()
	m.sides[0].hp = hp_b
	m.sides[1].hp = hp_a
	_resolve(m, card_b, card_a)
	return [[d.sides[0].hp, d.sides[1].hp], [m.sides[1].hp, m.sides[0].hp]]


func test_mirrored_rounds_give_mirrored_results() -> void:
	for pair: Array in [["hit", "wall"], ["burn", "pin"], ["pump", "crack"], ["heal", "big"], ["hush", "sap"]]:
		var r: Array = _mirror(pair[0], pair[1], 20, 25)
		assert_eq(r[0], r[1], "%s vs %s" % pair)


func test_drain_near_max_hp_is_side_independent() -> void:
	var r: Array = _mirror("sap", "hit", 29, 30)
	assert_eq(r[0], r[1])


func test_mend_cannot_undo_a_knockout() -> void:
	var d: Duel = _duel()
	d.sides[0].hp = 2
	_play(d, "heal", "hit")
	assert_true(d.sides[0].is_down())
	assert_eq(d.winner, 1)
