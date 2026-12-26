extends GutTest

var ladder: LadderDef


func before_each() -> void:
	ladder = load("res://data/ladder.tres")


func test_has_eight_rivals_and_starting_kit() -> void:
	assert_eq(ladder.rivals.size(), 8)
	assert_eq(ladder.player_hp, 30)
	assert_eq(ladder.player_deck.size(), 10)


func test_every_deck_card_exists() -> void:
	for id: String in ladder.player_deck:
		assert_true(ladder.book.has_card(id), "player card " + id)
	for r: DuelistDef in ladder.rivals:
		assert_gt(r.deck.size(), ladder.hand_size, r.id + " deck size")
		for id: String in r.deck:
			assert_true(ladder.book.has_card(id), r.id + " card " + id)


func test_rewards_exist() -> void:
	for i: int in ladder.rivals.size() - 1:
		var r: DuelistDef = ladder.rivals[i]
		assert_true(ladder.book.has_card(r.reward), r.id + " reward " + r.reward)


func test_rival_health_rises() -> void:
	for i: int in range(1, ladder.rivals.size()):
		assert_gt(ladder.rivals[i].hp, ladder.rivals[i - 1].hp, ladder.rivals[i].id)


func test_deck_for_level_grows_by_one() -> void:
	assert_eq(ladder.deck_for_level(0), ladder.player_deck)
	for level: int in range(1, ladder.rivals.size()):
		var deck: PackedStringArray = ladder.deck_for_level(level)
		assert_eq(deck.size(), ladder.player_deck.size() + level)
		assert_eq(deck[deck.size() - 1], ladder.rivals[level - 1].reward)


func test_stars_follow_health_left() -> void:
	assert_eq(ladder.stars_for(12, 30), 3)
	assert_eq(ladder.stars_for(11, 30), 2)
	assert_eq(ladder.stars_for(6, 30), 2)
	assert_eq(ladder.stars_for(5, 30), 1)
	assert_eq(ladder.stars_for(-2, 30), 1, "a win while down")
