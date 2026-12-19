extends GutTest
## Shards, card levels and the levelled decks the ladder is tuned with.

const TEST_PATH: String = "user://test_levels_save.json"

var ladder: LadderDef
var save: Node


func before_all() -> void:
	ladder = load("res://data/ladder.tres")


func before_each() -> void:
	if FileAccess.file_exists(TEST_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	save = (load("res://kit/save.gd") as GDScript).new()
	save.path = TEST_PATH
	save.load_data()


func after_each() -> void:
	save.free()
	if FileAccess.file_exists(TEST_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))


func test_each_level_adds_one_power() -> void:
	for base: CardDef in ladder.book.cards:
		var two: CardDef = CardLevels.levelled(base, 2)
		var three: CardDef = CardLevels.levelled(base, 3)
		assert_eq(two.play_power + two.echo_power, base.play_power + base.echo_power + 1, base.id)
		assert_eq(three.play_power + three.echo_power, base.play_power + base.echo_power + 2, base.id)
		assert_eq(three.level, 3)
		assert_eq(CardLevels.levelled(base, 9).level, CardLevels.MAX)


func test_zero_power_cards_take_the_point_elsewhere() -> void:
	var c: CardDef = CardDef.new()
	c.id = "test"
	c.play_power = 0
	c.echo_power = 4
	var two: CardDef = CardLevels.levelled(c, 2)
	assert_eq(two.play_power, 0, "a card that does nothing now still does nothing now")
	assert_eq(two.echo_power, 5)


func test_book_hands_out_levelled_copies() -> void:
	var base: CardDef = ladder.book.get_card("jab")
	var two: CardDef = ladder.book.get_card("jab@2")
	assert_not_null(two)
	assert_eq(two.id, "jab@2")
	assert_eq(two.title, base.title)
	assert_eq(two.level, 2)
	assert_eq(base.level, 1, "the base card is untouched")
	assert_eq(ladder.book.get_card("jab@2"), two, "cached")
	assert_null(ladder.book.get_card("nope@2"))
	assert_eq(CardLevels.tag("jab", 1), "jab")
	assert_eq(CardLevels.base_id("jab@3"), "jab")


func test_shard_pay() -> void:
	assert_eq(CardLevels.pay(true, true, 3, false), 60)
	assert_eq(CardLevels.pay(true, true, 1, true), 140)
	assert_eq(CardLevels.pay(true, false, 3, true), 10)
	assert_eq(CardLevels.pay(false, true, 0, true), 5)


func test_upgrading_costs_shards_and_needs_the_card() -> void:
	save.add_shards(200)
	assert_false(save.upgrade_card(ladder, "storm"), "not owned")
	assert_true(save.upgrade_card(ladder, "jab"))
	assert_eq(save.shards(), 140)
	assert_eq(save.card_level("jab"), 2)
	assert_false(save.upgrade_card(ladder, "jab"), "level 3 costs 150")
	save.add_shards(10)
	assert_true(save.upgrade_card(ladder, "jab"))
	assert_eq(save.card_level("jab"), 3)
	assert_false(save.upgrade_card(ladder, "jab"), "top level")
	var deck: PackedStringArray = save.duel_deck(ladder)
	assert_true(deck.has("jab@3"))
	assert_false(deck.has("jab"))


func test_reference_deck_is_a_valid_deck_at_the_expected_level() -> void:
	for level: int in range(0, ladder.level_count(), 11):
		var deck: PackedStringArray = ladder.reference_deck(level)
		var base: PackedStringArray = PackedStringArray()
		for id: String in deck:
			base.append(CardLevels.base_id(id))
			assert_not_null(ladder.book.get_card(id))
		assert_between(base.size(), DeckRules.MIN_DECK, DeckRules.MAX_DECK)
		var lvl: int = CardLevels.expected(level)
		for id: String in deck:
			assert_eq(ladder.book.get_card(id).level, lvl)


func test_rivals_level_their_cards_with_the_ladder() -> void:
	assert_eq(ladder.rival_deck(0), ladder.levels[0].rival.deck)
	var late: PackedStringArray = ladder.rival_deck(ladder.level_count() - 1)
	for id: String in late:
		assert_eq(ladder.book.get_card(id).level, CardLevels.expected(ladder.level_count() - 1))


func test_save_v4_migration() -> void:
	var d: Dictionary = save.migrate({"version": 3, "shards": "x", "card_levels": 5})
	assert_eq(d["shards"], 0)
	assert_eq(d["card_levels"], {})
