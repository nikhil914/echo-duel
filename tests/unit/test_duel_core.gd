extends GutTest

var book: CardBook


func before_each() -> void:
	book = load("res://data/cards.tres")


func _duel(deck_a: Array, deck_b: Array, hp: int = 30) -> Duel:
	var d: Duel = Duel.new()
	var decks: Array[PackedStringArray] = [PackedStringArray(deck_a), PackedStringArray(deck_b)]
	d.setup(book, PackedStringArray(["A", "B"]), PackedInt32Array([hp, hp]), decks, 1, 20, 7)
	return d


func test_played_card_echoes_three_rounds_then_drops() -> void:
	var d: Duel = _duel(["jab", "patch", "patch", "patch", "patch"], ["brace", "brace", "brace", "brace", "brace"])
	d.sides[0].hand = PackedStringArray(["jab"])
	d.sides[1].hand = PackedStringArray(["focus"])
	d.play_round(0, 0)
	assert_eq(d.sides[0].echoes, PackedStringArray(["jab"]))
	assert_eq(d.sides[1].hp, 27)
	for i: int in 3:
		d.sides[0].hand = PackedStringArray(["patch"])
		d.sides[1].hand = PackedStringArray(["patch"])
		d.sides[1].hp = 30
		d.play_round(0, 0)
	assert_eq(d.sides[0].echoes.size(), 3)
	assert_false(d.sides[0].echoes.has("jab"))


func test_guard_blocks_before_strike() -> void:
	var d: Duel = _duel(["slash"], ["brace"])
	d.sides[0].hand = PackedStringArray(["slash"])
	d.sides[1].hand = PackedStringArray(["brace"])
	d.play_round(0, 0)
	assert_eq(d.sides[1].hp, 30)


func test_hush_cancels_newest_echo() -> void:
	var d: Duel = _duel(["jab"], ["hush"])
	d.sides[0].echoes = PackedStringArray(["slash", "jab"])
	var events: Array[Dictionary] = d.resolve(PackedStringArray(["patch", "hush"]))
	var cancelled: Array = events.filter(func(e: Dictionary) -> bool: return e["cancelled"])
	assert_eq(cancelled.size(), 1)
	assert_eq(cancelled[0]["card"], "slash")
	assert_eq(d.sides[1].hp, 28)
