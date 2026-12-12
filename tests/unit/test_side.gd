extends GutTest

const DECK: Array = ["a", "b", "c", "d", "e", "f", "g", "h", "i", "j"]


func _rng(seed_value: int = 5) -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _side(seed_value: int = 5, deck: Array = DECK) -> Side:
	var s: Side = Side.new()
	s.setup("P", 30, PackedStringArray(deck), _rng(seed_value))
	return s


func _sorted(arr: PackedStringArray) -> Array:
	var out: Array = Array(arr)
	out.sort()
	return out


func test_setup_sets_health_and_name() -> void:
	var s: Side = _side()
	assert_eq(s.name, "P")
	assert_eq(s.hp, 30)
	assert_eq(s.max_hp, 30)
	assert_eq(s.guard, 0)
	assert_eq(s.charge, 0)
	assert_true(s.hand.is_empty())
	assert_true(s.echoes.is_empty())
	assert_true(s.discard.is_empty())


func test_setup_shuffles_a_copy_of_the_deck() -> void:
	var deck: PackedStringArray = PackedStringArray(DECK)
	var s: Side = Side.new()
	s.setup("P", 30, deck, _rng())
	assert_eq(_sorted(s.draw_pile), DECK)
	assert_eq(deck, PackedStringArray(DECK))


func test_shuffle_changes_order_for_some_seed() -> void:
	var differs: bool = false
	for seed_value: int in range(1, 6):
		if _side(seed_value).draw_pile != PackedStringArray(DECK):
			differs = true
	assert_true(differs)


func test_same_seed_same_order() -> void:
	assert_eq(_side(42).draw_pile, _side(42).draw_pile)


func test_draw_to_fills_hand_from_top_of_pile() -> void:
	var s: Side = _side()
	var pile: PackedStringArray = s.draw_pile.duplicate()
	s.draw_to(4, _rng())
	assert_eq(s.hand.size(), 4)
	assert_eq(s.draw_pile.size(), 6)
	assert_eq(s.hand[0], pile[pile.size() - 1])
	assert_eq(s.hand[3], pile[pile.size() - 4])


func test_draw_to_does_nothing_when_hand_is_full() -> void:
	var s: Side = _side()
	s.draw_to(4, _rng())
	var hand: PackedStringArray = s.hand.duplicate()
	s.draw_to(4, _rng())
	s.draw_to(2, _rng())
	assert_eq(s.hand, hand)
	assert_eq(s.draw_pile.size(), 6)


func test_take_from_hand_moves_card_to_discard() -> void:
	var s: Side = _side()
	s.hand = PackedStringArray(["x", "y", "z"])
	assert_eq(s.take_from_hand(1), "y")
	assert_eq(s.hand, PackedStringArray(["x", "z"]))
	assert_eq(s.discard, PackedStringArray(["y"]))


func test_draw_reshuffles_discard_when_pile_runs_out() -> void:
	var s: Side = _side()
	s.draw_pile = PackedStringArray(["p"])
	s.discard = PackedStringArray(["q", "r", "t"])
	s.hand = PackedStringArray()
	s.draw_to(3, _rng())
	assert_eq(s.hand[0], "p")
	assert_eq(s.hand.size(), 3)
	assert_true(s.discard.is_empty())
	assert_eq(s.draw_pile.size(), 1)
	var all: PackedStringArray = s.hand.duplicate()
	all.append_array(s.draw_pile)
	assert_eq(_sorted(all), ["p", "q", "r", "t"])


func test_draw_stops_when_pile_and_discard_are_empty() -> void:
	var s: Side = _side(5, ["a", "b"])
	s.draw_to(4, _rng())
	assert_eq(s.hand.size(), 2)
	assert_true(s.draw_pile.is_empty())


func test_cards_are_conserved_over_many_cycles() -> void:
	var s: Side = _side()
	var rng: RandomNumberGenerator = _rng(9)
	s.draw_to(4, rng)
	for i: int in 40:
		s.take_from_hand(i % 4)
		s.draw_to(4, rng)
		assert_eq(s.hand.size(), 4)
		var all: PackedStringArray = s.hand.duplicate()
		all.append_array(s.draw_pile)
		all.append_array(s.discard)
		assert_eq(_sorted(all), DECK)


func test_push_echo_puts_newest_first_and_caps_depth() -> void:
	var s: Side = _side()
	s.push_echo("a", 3)
	s.push_echo("b", 3)
	assert_eq(s.echoes, PackedStringArray(["b", "a"]))
	s.push_echo("c", 3)
	s.push_echo("d", 3)
	assert_eq(s.echoes, PackedStringArray(["d", "c", "b"]))
	s.push_echo("e", 1)
	assert_eq(s.echoes, PackedStringArray(["e"]))


func test_push_echo_does_not_touch_discard() -> void:
	var s: Side = _side()
	s.hand = PackedStringArray(["x"])
	var id: String = s.take_from_hand(0)
	s.push_echo(id, 3)
	assert_eq(s.discard, PackedStringArray(["x"]))
	assert_eq(s.echoes, PackedStringArray(["x"]))


func test_is_down_at_zero_or_below() -> void:
	var s: Side = _side()
	s.hp = 1
	assert_false(s.is_down())
	s.hp = 0
	assert_true(s.is_down())
	s.hp = -4
	assert_true(s.is_down())


func test_copy_matches_and_is_independent() -> void:
	var s: Side = _side()
	s.draw_to(4, _rng())
	s.take_from_hand(0)
	s.push_echo("a", 3)
	s.guard = 3
	s.charge = 2
	s.hp = 17
	var c: Side = s.copy()
	for field: String in ["name", "hp", "max_hp", "guard", "charge", "echoes", "hand", "draw_pile", "discard"]:
		assert_eq(c.get(field), s.get(field), field)
	c.hp = 1
	c.guard = 0
	c.echoes.append("z")
	c.hand.clear()
	c.draw_pile.clear()
	c.discard.append("z")
	assert_eq(s.hp, 17)
	assert_eq(s.guard, 3)
	assert_eq(s.echoes, PackedStringArray(["a"]))
	assert_eq(s.hand.size(), 3)
	assert_eq(s.draw_pile.size(), 6)
	assert_eq(s.discard.size(), 1)


func test_copy_draws_the_same_with_the_same_rng() -> void:
	var s: Side = _side()
	s.draw_pile = PackedStringArray()
	s.discard = PackedStringArray(DECK)
	var c: Side = s.copy()
	s.draw_to(4, _rng(77))
	c.draw_to(4, _rng(77))
	assert_eq(c.hand, s.hand)
	assert_eq(c.draw_pile, s.draw_pile)
