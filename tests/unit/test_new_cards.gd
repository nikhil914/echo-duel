extends GutTest
## The twelve cards from chapters 5 to 10 and their special rules.

var book: CardBook


func before_all() -> void:
	book = load("res://data/cards.tres")


func _duel() -> Duel:
	var d: Duel = Duel.new()
	var deck: PackedStringArray = PackedStringArray(["jab", "jab", "jab", "jab"])
	d.setup(book, PackedStringArray(["A", "B"]), PackedInt32Array([40, 40]), [deck, deck.duplicate()] as Array[PackedStringArray], 4, 20, 1)
	return d


func _event(events: Array[Dictionary], side: int, card: String, echo: bool = false) -> Dictionary:
	for e: Dictionary in events:
		if int(e["side"]) == side and e["card"] == card and e["echo"] == echo and not e.has("resound") and not e.has("feedback"):
			return e
	return {}


func test_twelve_new_cards_exist() -> void:
	for id: String in ["crescendo", "thrum", "muffle", "undertow", "feedback", "cadence", "overtone", "refrain", "resound", "fortissimo", "canon", "coda"]:
		assert_true(book.has_card(id), id)


func test_crescendo_grows_with_the_track() -> void:
	var d: Duel = _duel()
	d.sides[0].echoes = PackedStringArray(["jab", "slash"])
	var events: Array[Dictionary] = d.resolve(PackedStringArray(["crescendo", "jab"]))
	assert_eq(int(_event(events, 0, "crescendo")["power"]), 2 + 2)
	d.sides[0].echoes = PackedStringArray(["crescendo", "jab", "slash"])
	events = d.resolve(PackedStringArray(["jab", "jab"]))
	assert_eq(int(_event(events, 0, "crescendo", true)["power"]), 1 + 2, "an echo counts the others")


func test_overtone_counts_kinds() -> void:
	var d: Duel = _duel()
	d.sides[0].hp = 20
	d.sides[0].echoes = PackedStringArray(["jab", "slash", "brace"])
	var events: Array[Dictionary] = d.resolve(PackedStringArray(["overtone", "jab"]))
	assert_eq(int(_event(events, 0, "overtone")["power"]), 1 + 2, "strike and guard")


func test_muffle_cancels_the_oldest_echo() -> void:
	var d: Duel = _duel()
	d.sides[1].echoes = PackedStringArray(["jab", "slash", "slow_fuse"])
	var events: Array[Dictionary] = d.resolve(PackedStringArray(["muffle", "jab"]))
	assert_true(_event(events, 1, "slow_fuse", true)["cancelled"])
	assert_false(_event(events, 1, "jab", true)["cancelled"])


func test_hush_still_cancels_the_newest() -> void:
	var d: Duel = _duel()
	d.sides[1].echoes = PackedStringArray(["jab", "slash", "slow_fuse"])
	var events: Array[Dictionary] = d.resolve(PackedStringArray(["hush", "jab"]))
	assert_true(_event(events, 1, "jab", true)["cancelled"])
	assert_false(_event(events, 1, "slow_fuse", true)["cancelled"])


func test_feedback_hits_back_for_half_what_was_blocked() -> void:
	var d: Duel = _duel()
	var hp: int = d.sides[1].hp
	var events: Array[Dictionary] = d.resolve(PackedStringArray(["feedback", "slash"]))
	var back: Dictionary = {}
	for e: Dictionary in events:
		if e.has("feedback"):
			back = e
	assert_false(back.is_empty())
	assert_eq(int(back["amount"]), 3 / 2, "blocked 3 of the slash")
	assert_eq(d.sides[1].hp, hp - 1)


func test_feedback_with_nothing_blocked_does_nothing() -> void:
	var d: Duel = _duel()
	var events: Array[Dictionary] = d.resolve(PackedStringArray(["feedback", "brace"]))
	for e: Dictionary in events:
		assert_false(e.has("feedback"))


func test_resound_fires_the_newest_echo_again() -> void:
	var d: Duel = _duel()
	d.sides[0].echoes = PackedStringArray(["slash", "jab"])
	var hp: int = d.sides[1].hp
	var events: Array[Dictionary] = d.resolve(PackedStringArray(["resound", "brace"]))
	var again: int = 0
	for e: Dictionary in events:
		if e.has("resound"):
			again += 1
			assert_eq(e["card"], "slash")
	assert_eq(again, 1)
	assert_lt(d.sides[1].hp, hp)


func test_simple_new_cards_follow_their_kind() -> void:
	var d: Duel = _duel()
	d.sides[1].guard = 0
	var events: Array[Dictionary] = d.resolve(PackedStringArray(["fortissimo", "jab"]))
	var e: Dictionary = _event(events, 0, "fortissimo")
	assert_eq(int(e["recoil"]), 2)
	assert_eq(d.sides[0].hp, 40 - 3 - 2, "takes the jab and the recoil")
