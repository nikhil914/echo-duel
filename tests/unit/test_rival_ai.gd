extends GutTest

var book: CardBook
var ladder: LadderDef


func before_each() -> void:
	book = load("res://data/cards.tres")
	ladder = load("res://data/ladder.tres")


func _duel(deck_a: Array, deck_b: Array, seed_value: int = 7) -> Duel:
	var d: Duel = Duel.new()
	var decks: Array[PackedStringArray] = [PackedStringArray(deck_a), PackedStringArray(deck_b)]
	d.setup(book, PackedStringArray(["A", "B"]), PackedInt32Array([30, 30]), decks, 4, 20, seed_value)
	return d


func _rival(style: DuelistDef.Style, skill: float) -> DuelistDef:
	var r: DuelistDef = DuelistDef.new()
	r.style = style
	r.skill = skill
	return r


func _pick(d: Duel, rival: DuelistDef, seed_value: int) -> int:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	return RivalAi.choose(d, 1, rival, rng)


func test_returns_valid_index_through_whole_duels() -> void:
	for level: int in ladder.rivals.size():
		var rival: DuelistDef = ladder.rivals[level]
		var d: Duel = Duel.new()
		var decks: Array[PackedStringArray] = [ladder.deck_for_level(level), rival.deck]
		d.setup(book, PackedStringArray(["A", "B"]), PackedInt32Array([ladder.player_hp, rival.hp]), decks, ladder.hand_size, ladder.max_rounds, level + 1)
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = level
		while not d.is_over():
			var pick: int = RivalAi.choose(d, 1, rival, rng)
			assert_between(pick, 0, d.sides[1].hand.size() - 1)
			d.play_round(0, pick)


func test_same_seed_gives_same_choice() -> void:
	for seed_value: int in 10:
		var rival: DuelistDef = _rival(DuelistDef.Style.BRAWLER, 0.4)
		var d: Duel = Duel.new()
		var decks: Array[PackedStringArray] = [ladder.player_deck, ladder.rivals[3].deck]
		d.setup(book, PackedStringArray(["A", "B"]), PackedInt32Array([30, 30]), decks, 4, 20, seed_value)
		assert_eq(_pick(d, rival, seed_value), _pick(d, rival, seed_value))


func test_takes_obvious_lethal() -> void:
	var d: Duel = _duel(["jab", "jab", "jab", "jab", "jab"], ["jab"])
	d.sides[0].hp = 4
	d.sides[1].hand = PackedStringArray(["patch", "jab", "slash", "brace"])
	for style: DuelistDef.Style in [DuelistDef.Style.BRAWLER, DuelistDef.Style.WARDEN, DuelistDef.Style.PLANNER]:
		assert_eq(_pick(d, _rival(style, 1.0), 1), 2)


func test_blocks_obvious_big_hit() -> void:
	var d: Duel = _duel(["jab", "jab", "jab", "jab", "jab"], ["jab"])
	d.sides[1].hp = 6
	d.sides[0].echoes = PackedStringArray(["wildfire", "wildfire", "storm"])
	d.sides[1].hand = PackedStringArray(["jab", "patch", "bulwark", "slash"])
	for style: DuelistDef.Style in [DuelistDef.Style.BRAWLER, DuelistDef.Style.WARDEN, DuelistDef.Style.PLANNER]:
		assert_eq(_pick(d, _rival(style, 1.0), 1), 2)


func test_never_reads_the_player_hand() -> void:
	var deck: Array = ["jab", "slash", "slow_fuse", "brace", "brace", "focus", "patch", "needle"]
	for seed_value: int in 6:
		var a: Duel = _duel(deck, ladder.rivals[6].deck, seed_value)
		var b: Duel = a.copy()
		# Same cards in the player's deck, but hand and draw pile swapped.
		b.sides[0].hand = a.sides[0].draw_pile.slice(0, 4)
		b.sides[0].draw_pile = a.sides[0].hand + a.sides[0].draw_pile.slice(4)
		assert_ne(a.sides[0].hand, b.sides[0].hand)
		for style: DuelistDef.Style in [DuelistDef.Style.BRAWLER, DuelistDef.Style.WARDEN, DuelistDef.Style.PLANNER]:
			assert_eq(RivalAi.score_hand(a, 1, style), RivalAi.score_hand(b, 1, style))
			var rival: DuelistDef = _rival(style, 0.6)
			assert_eq(_pick(a, rival, seed_value), _pick(b, rival, seed_value))


func test_choice_is_fast() -> void:
	var rival: DuelistDef = ladder.rivals[ladder.rivals.size() - 1]
	var d: Duel = Duel.new()
	var decks: Array[PackedStringArray] = [ladder.deck_for_level(7), rival.deck]
	d.setup(book, PackedStringArray(["A", "B"]), PackedInt32Array([30, rival.hp]), decks, 4, 20, 3)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	var picks: int = 0
	var start: int = Time.get_ticks_usec()
	while not d.is_over():
		var pick: int = RivalAi.choose(d, 1, rival, rng)
		picks += 1
		d.play_round(0, pick)
	var avg_ms: float = float(Time.get_ticks_usec() - start) / 1000.0 / float(picks)
	assert_lt(avg_ms, 50.0)
