extends GutTest

const MakeData := preload("res://tools/make_data.gd")
const T := LevelDef.Twist
## Chapter (0-based) where each twist first shows up, in Twist order.
const FIRST_CHAPTER: Array[int] = [1, 2, 3, 4, 5, 6]

var ladder: LadderDef


func before_each() -> void:
	ladder = load("res://data/ladder.tres")


func test_hundred_levels_in_ten_chapters() -> void:
	assert_eq(ladder.level_count(), 100)
	assert_eq(ladder.chapter_count(), 10)
	for c: int in ladder.chapter_count():
		var r: Vector2i = ladder.chapter_range(c)
		assert_eq(r.y - r.x, LadderDef.CHAPTER_SIZE, "chapter %d size" % c)
		for i: int in range(r.x, r.y):
			assert_eq(ladder.chapter_of(i), c)
			assert_eq(ladder.levels[i].chapter, c, "level %d chapter" % i)
			assert_eq(ladder.levels[i].boss, i == r.y - 1, "level %d boss" % i)


func test_first_levels_are_the_original_rivals() -> void:
	for i: int in ladder.rivals.size():
		var lv: LevelDef = ladder.levels[i]
		assert_eq(lv.rival, ladder.rivals[i], "level %d rival" % i)
		assert_eq(lv.reward, ladder.rivals[i].reward)
		assert_eq(lv.player_hp, ladder.player_hp)
		assert_eq(lv.hand_size, ladder.hand_size)
		assert_eq(lv.max_rounds, ladder.max_rounds)
		assert_true(lv.twists().is_empty(), "level %d twists" % i)
		assert_eq(lv.rival.look, i)
	for i: int in ladder.rivals.size() + 1:
		assert_eq(ladder.player_deck_for(i), ladder.deck_for_level(i), "deck %d" % i)


func test_every_level_is_well_formed() -> void:
	var ids: Dictionary = {}
	for i: int in ladder.level_count():
		var lv: LevelDef = ladder.levels[i]
		var d: DuelistDef = lv.rival
		assert_false(ids.has(d.id), "duplicate rival id " + d.id)
		ids[d.id] = true
		assert_ne(d.title, "", "level %d title" % i)
		assert_ne(d.epithet, "", "level %d epithet" % i)
		assert_between(d.hp, 18, 60, "level %d hp" % i)
		assert_between(d.skill, 0.3, 1.0, "level %d skill" % i)
		assert_between(d.look, 0, RivalPortrait.LOOKS - 1, "level %d look" % i)
		assert_between(lv.hand_size, 3, 5, "level %d hand" % i)
		assert_between(lv.max_rounds, 10, 20, "level %d rounds" % i)
		assert_between(lv.player_hp, 20, 30, "level %d player hp" % i)
		assert_gt(d.deck.size(), lv.hand_size, "level %d deck size" % i)
		for id: String in d.deck:
			assert_true(ladder.book.has_card(id), "level %d card %s" % [i, id])
		for track: PackedStringArray in [lv.rival_opening, lv.player_opening]:
			assert_lte(track.size(), Duel.ECHO_DEPTH, "level %d opening" % i)
			for id: String in track:
				assert_true(ladder.book.has_card(id), "level %d opening %s" % [i, id])
		if lv.reward != "":
			assert_true(ladder.book.has_card(lv.reward), "level %d reward" % i)


func test_head_start_never_opens_with_heavy_attacks() -> void:
	for lv: LevelDef in ladder.levels:
		var dealt: int = 0
		for id: String in lv.rival_opening:
			var card: CardDef = ladder.book.get_card(id)
			if card.is_attack():
				dealt += card.echo_power
		assert_lte(dealt, 4, lv.rival.id + " opening damage")


func test_twists_arrive_one_chapter_at_a_time() -> void:
	for i: int in ladder.level_count():
		var lv: LevelDef = ladder.levels[i]
		var tw: Array[int] = lv.twists()
		for t: int in tw:
			assert_gte(lv.chapter, FIRST_CHAPTER[t], "level %d uses %s early" % [i, T.keys()[t]])
		assert_false(tw.has(T.NARROW_HAND) and tw.has(T.WIDE_HAND), "level %d hands" % i)
		assert_false(tw.has(T.HEAD_START) and tw.has(T.WORN), "level %d head start on worn" % i)
		assert_lte(tw.size(), 2, "level %d twist count" % i)
	for c: int in range(1, FIRST_CHAPTER.size() + 1):
		assert_eq(TwistInfo.new_in_chapter(ladder, c), FIRST_CHAPTER.find(c), "chapter %d new twist" % c)
	assert_eq(TwistInfo.new_in_chapter(ladder, 0), -1)
	var last: LevelDef = ladder.levels[ladder.level_count() - 1]
	assert_eq(last.twists(), [T.HEAD_START, T.KINDLED] as Array[int], "final rival twists")


func test_rewards_come_from_bosses_and_new_card_levels() -> void:
	for i: int in range(ladder.rivals.size(), ladder.level_count()):
		var lv: LevelDef = ladder.levels[i]
		if lv.reward != "":
			var mid: bool = lv.chapter >= MakeData.NEW_CARDS_FROM and i % LadderDef.CHAPTER_SIZE == MakeData.NEW_CARD_SLOT
			assert_true(lv.boss or mid, "level %d reward off a boss" % i)
	var last: PackedStringArray = ladder.player_deck_for(ladder.level_count() - 1)
	assert_eq(last.size(), ladder.player_deck.size() + 7 + MakeData.BOSS_REWARDS.size() + MakeData.NEW_CARDS.size() * 2 - 1)


func test_every_new_card_is_a_reward_and_in_some_rival_deck() -> void:
	for pair: Array in MakeData.NEW_CARDS:
		for id: String in pair:
			assert_true(ladder.book.has_card(id), id)
			var given: bool = false
			for lv: LevelDef in ladder.levels:
				if lv.reward == id:
					given = true
			assert_true(given, "%s is a reward" % id)
	var used: Dictionary = {}
	for lv: LevelDef in ladder.levels:
		for id: String in lv.rival.deck:
			used[id] = true
	for pair: Array in MakeData.NEW_CARDS.slice(0, MakeData.NEW_CARDS.size() - 1):
		assert_true(used.has(pair[0]) or used.has(pair[1]), "a rival plays %s or %s" % pair)


func test_every_generated_level_is_tuned() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MakeData.HP_FILE))
	assert_true(parsed is Dictionary)
	for i: int in range(ladder.rivals.size(), ladder.level_count()):
		var t: Dictionary = parsed.get(str(i), {})
		assert_false(t.is_empty(), "level %d tuned" % i)
		assert_eq(ladder.levels[i].rival.hp, int(t.get("hp", -1)), "level %d hp matches tuning" % i)


func test_saved_data_matches_the_generator() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MakeData.HP_FILE))
	var fresh: LadderDef = MakeData.build_ladder(ladder.book, parsed)
	assert_eq(fresh.level_count(), ladder.level_count())
	for i: int in ladder.level_count():
		var a: LevelDef = fresh.levels[i]
		var b: LevelDef = ladder.levels[i]
		assert_eq(a.rival.id, b.rival.id)
		assert_eq(a.rival.deck, b.rival.deck, "level %d deck" % i)
		assert_eq(a.rival.hp, b.rival.hp)
		assert_almost_eq(a.rival.skill, b.rival.skill, 0.0001)
		assert_eq(a.twists(), b.twists(), "level %d twists" % i)
		assert_eq(a.rival_opening, b.rival_opening)
		assert_eq(a.player_opening, b.player_opening)


func test_new_duel_applies_the_level_setup() -> void:
	for i: int in ladder.level_count():
		var lv: LevelDef = ladder.levels[i]
		var d: Duel = ladder.new_duel(i, "You", i + 1)
		assert_eq(d.sides[0].max_hp, lv.player_hp)
		assert_eq(d.sides[1].max_hp, lv.rival.hp)
		assert_eq(d.sides[0].hand.size(), lv.hand_size)
		assert_eq(d.sides[1].hand.size(), lv.hand_size)
		assert_eq(d.max_rounds, lv.max_rounds)
		assert_eq(d.sides[0].echoes, lv.player_opening)
		assert_eq(d.sides[1].echoes, lv.rival_opening)
		assert_eq(d.sides[1].name, lv.rival.title)


func test_opening_echoes_fire_in_the_first_round() -> void:
	for i: int in ladder.level_count():
		var lv: LevelDef = ladder.levels[i]
		if lv.rival_opening.is_empty():
			continue
		var d: Duel = ladder.new_duel(i, "You", 5)
		var events: Array[Dictionary] = d.play_round(0, 0)
		var echoed: int = 0
		for e: Dictionary in events:
			if int(e["side"]) == 1 and e["echo"]:
				echoed += 1
		assert_eq(echoed, lv.rival_opening.size(), "level %d head start fires" % i)
		return
	fail_test("no head start level")
