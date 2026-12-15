extends GutTest

var book: CardBook


func before_each() -> void:
	book = load("res://data/cards.tres")


func _first_of(kind: int) -> CardDef:
	for c: CardDef in book.cards:
		if c.kind == kind:
			return c
	return null


func _event(side: int, card: CardDef, amount: int, echo: bool = false, blocked: int = 0, cancelled: bool = false) -> Dictionary:
	return {
		"side": side, "card": card.id, "echo": echo, "kind": card.kind, "power": amount,
		"amount": amount, "blocked": blocked, "recoil": 0, "cancelled": cancelled,
	}


func test_forecast_sums_echo_power_by_kind_in_order() -> void:
	var strike: CardDef = _first_of(CardDef.Kind.STRIKE)
	var guard: CardDef = _first_of(CardDef.Kind.GUARD)
	var out: Array[Array] = DuelSummary.echo_forecast(book, PackedStringArray([guard.id, strike.id, strike.id]))
	assert_eq(out.size(), 2)
	assert_eq(out[0], [CardDef.Kind.STRIKE, strike.echo_power * 2])
	assert_eq(out[1], [CardDef.Kind.GUARD, guard.echo_power])


func test_forecast_is_empty_without_echoes() -> void:
	assert_eq(DuelSummary.echo_forecast(book, PackedStringArray()).size(), 0)


func test_round_tally_counts_damage_heals_and_blocks() -> void:
	var strike: CardDef = _first_of(CardDef.Kind.STRIKE)
	var mend: CardDef = _first_of(CardDef.Kind.MEND)
	var events: Array[Dictionary] = [
		_event(0, strike, 4, false, 1),
		_event(1, strike, 6, true),
		_event(1, mend, 3),
		_event(0, strike, 9, true, 0, true),
	]
	var tally: Dictionary = DuelSummary.add_round({}, events)
	assert_eq(tally["dealt"], [4, 6])
	assert_eq(tally["healed"], [0, 3])
	assert_eq(tally["blocked"], [0, 1])
	assert_eq(int(tally["biggest"][0]["amount"]), 4)
	assert_eq(int(tally["biggest"][1]["amount"]), 6)
	assert_true(tally["biggest"][1]["echo"])


func test_tally_adds_up_across_rounds() -> void:
	var strike: CardDef = _first_of(CardDef.Kind.STRIKE)
	var a: Array[Dictionary] = [_event(0, strike, 2)]
	var b: Array[Dictionary] = [_event(0, strike, 5)]
	var tally: Dictionary = DuelSummary.add_round(DuelSummary.add_round({}, a), b)
	assert_eq(tally["dealt"][0], 7)
	assert_eq(int(tally["biggest"][0]["amount"]), 5)


func test_tip_points_at_rival_echo_hits() -> void:
	var strike: CardDef = _first_of(CardDef.Kind.STRIKE)
	var rival: DuelistDef = DuelistDef.new()
	var events: Array[Dictionary] = [_event(1, strike, 6, true)]
	assert_eq(DuelSummary.tip_for(DuelSummary.add_round({}, events), rival), 2)


func test_tip_for_warden_is_about_break() -> void:
	var strike: CardDef = _first_of(CardDef.Kind.STRIKE)
	var rival: DuelistDef = DuelistDef.new()
	rival.style = DuelistDef.Style.WARDEN
	var events: Array[Dictionary] = [_event(1, strike, 3)]
	assert_eq(DuelSummary.tip_for(DuelSummary.add_round({}, events), rival), 1)


func test_every_tip_index_exists() -> void:
	var rival: DuelistDef = DuelistDef.new()
	for style: int in [DuelistDef.Style.BRAWLER, DuelistDef.Style.WARDEN, DuelistDef.Style.PLANNER]:
		rival.style = style
		assert_lt(DuelSummary.tip_for({}, rival), Strings.TIPS.size())
