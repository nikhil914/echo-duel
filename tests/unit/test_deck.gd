extends GutTest
## The deck builder: picks after first wins, the collection and the 10 to 12 card deck.

const TEST_PATH: String = "user://test_deck_save.json"

var ladder: LadderDef
var save: Node


func before_all() -> void:
	ladder = load("res://data/ladder.tres")


func before_each() -> void:
	_remove()
	save = (load("res://kit/save.gd") as GDScript).new()
	save.path = TEST_PATH
	save.load_data()


func after_each() -> void:
	save.free()
	_remove()


func _remove() -> void:
	if FileAccess.file_exists(TEST_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))


func test_offer_is_three_cards_with_the_levels_own_reward_first() -> void:
	for level: int in ladder.level_count():
		var offer: PackedStringArray = DeckRules.offer(ladder, level)
		assert_eq(offer.size(), DeckRules.OFFER, "level %d" % level)
		var lv: LevelDef = ladder.levels[level]
		if lv.reward != "":
			assert_eq(offer[0], lv.reward)
		for id: String in offer:
			assert_true(ladder.book.has_card(id))
			assert_eq(DeckRules.count(offer, id), 1, "no repeats")
		assert_eq(DeckRules.offer(ladder, level), offer, "same offer every time")


func test_offers_only_hold_cards_seen_by_then() -> void:
	var pool: PackedStringArray = DeckRules.pool(ladder, 0)
	for id: String in DeckRules.offer(ladder, 0):
		assert_true(pool.has(id))
	assert_lt(pool.size(), DeckRules.pool(ladder, ladder.level_count() - 1).size(), "later levels offer more")


func test_deck_limits() -> void:
	var owned: PackedStringArray = ladder.player_deck.duplicate()
	assert_true(DeckRules.is_valid(ladder.player_deck, owned))
	var small: PackedStringArray = ladder.player_deck.duplicate()
	small.remove_at(0)
	assert_false(DeckRules.is_valid(small, owned), "under 10")
	var unowned: PackedStringArray = ladder.player_deck.duplicate()
	unowned.append("storm")
	assert_false(DeckRules.is_valid(unowned, owned), "storm is not owned")
	owned.append("storm")
	assert_true(DeckRules.is_valid(unowned, owned))
	assert_false(DeckRules.can_remove(ladder.player_deck, "jab"), "already at 10")
	owned.append_array(PackedStringArray(["jab", "jab"]))
	var d: PackedStringArray = ladder.player_deck.duplicate()
	assert_true(DeckRules.can_add(d, owned, "jab"))
	d.append("jab")
	assert_false(DeckRules.can_add(d, owned, "jab"), "three copies at most")


func test_fresh_player_duels_with_the_starting_deck() -> void:
	assert_eq(save.deck(ladder), ladder.player_deck)
	assert_true(save.deck_auto())


func test_picks_fill_an_untouched_deck_then_replace_the_oldest_card() -> void:
	assert_eq(save.pick(ladder, 0, "storm"), "")
	assert_eq(save.pick(ladder, 1, "hush"), "")
	assert_eq(save.deck(ladder).size(), 12)
	var replaced: String = save.pick(ladder, 2, "leech")
	assert_eq(replaced, ladder.player_deck[0])
	var deck: PackedStringArray = save.deck(ladder)
	assert_eq(deck.size(), 12)
	assert_true(deck.has("leech"))
	assert_eq(save.owned(ladder).size(), ladder.player_deck.size() + 3)


func test_a_level_is_picked_once() -> void:
	save.pick(ladder, 0, "storm")
	save.pick(ladder, 0, "hush")
	assert_eq(save.picked(0), "storm")
	assert_eq(save.owned(ladder).size(), ladder.player_deck.size() + 1)


func test_a_hand_built_deck_is_kept() -> void:
	save.pick(ladder, 0, "storm")
	save.pick(ladder, 1, "hush")
	var mine: PackedStringArray = save.deck(ladder)
	mine.remove_at(mine.find("hush"))
	save.set_deck(mine)
	assert_false(save.deck_auto())
	save.pick(ladder, 2, "leech")
	var now: PackedStringArray = save.deck(ladder)
	assert_true(now.has("leech"), "room for one more")
	save.pick(ladder, 3, "surge")
	assert_false(save.deck(ladder).has("surge"), "a full hand-built deck is left alone")
	assert_true(save.owned(ladder).has("surge"))


func test_an_invalid_saved_deck_falls_back_to_the_starting_deck() -> void:
	save.data["deck"] = ["storm", "storm"]
	assert_eq(save.deck(ladder), ladder.player_deck)


func test_old_saves_get_their_rewards_and_a_deck() -> void:
	for i: int in 30:
		save.data["stars"][str(i)] = 2
	save.ensure_cards(ladder)
	var owned: PackedStringArray = save.owned(ladder)
	for i: int in 30:
		if ladder.levels[i].reward != "":
			assert_eq(save.picked(i), ladder.levels[i].reward)
	assert_true(DeckRules.is_valid(save.deck(ladder), owned))
	assert_eq(save.deck(ladder).size(), DeckRules.MAX_DECK)


func test_migration_from_v2_keeps_stars() -> void:
	var d: Dictionary = save.migrate({"version": 2, "stars": {"0": 3}, "picks": "x"})
	assert_eq(d["version"], save.VERSION)
	assert_eq(d["picks"], {})
	assert_eq(d["stars"], {"0": 3})


func test_duel_uses_the_chosen_deck() -> void:
	var mine: PackedStringArray = ladder.player_deck.duplicate()
	mine.append("storm")
	var duel: Duel = ladder.new_duel(5, "You", 7, mine)
	var side: Side = duel.sides[0]
	var all: PackedStringArray = side.hand + side.draw_pile + side.discard
	assert_eq(all.size(), mine.size())
	assert_true(all.has("storm"))


func test_a_new_card_replaces_one_of_its_own_kind() -> void:
	var deck: PackedStringArray = ladder.player_deck.duplicate()
	deck.append_array(PackedStringArray(["storm", "hush"]))
	var owned: PackedStringArray = deck.duplicate()
	owned.append("bastion")
	var out: String = DeckRules.auto_add(deck, owned, "bastion", ladder.book)
	assert_eq(ladder.book.get_card(out).kind, CardDef.Kind.GUARD, "a guard makes way for a guard")
	assert_true(deck.has("bastion"))


func test_reference_decks_keep_attacks() -> void:
	for level: int in range(0, ladder.level_count(), 9):
		var attacks: int = 0
		for id: String in ladder.reference_deck(level):
			if ladder.book.get_card(id).is_attack():
				attacks += 1
		assert_gte(attacks, 5, "level %d" % level)
