extends GutTest
## The Gauntlet and the daily duel.

const TEST_PATH: String = "user://test_challenges_save.json"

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


func test_gauntlet_rivals_are_five_beaten_levels_easiest_first() -> void:
	for s: int in 20:
		var r: PackedInt32Array = Gauntlet.rivals(s, 30)
		assert_eq(r.size(), Gauntlet.LENGTH)
		for i: int in r.size():
			assert_between(r[i], 0, 29)
			if i > 0:
				assert_gt(r[i], r[i - 1], "different and in order")
	assert_eq(Gauntlet.rivals(7, 30), Gauntlet.rivals(7, 30))


func test_first_runs_are_shorter_until_one_is_cleared() -> void:
	assert_eq(Gauntlet.length(0), Gauntlet.FIRST_LENGTH)
	assert_eq(Gauntlet.length(2), Gauntlet.FIRST_LENGTH)
	assert_eq(Gauntlet.length(3), Gauntlet.LENGTH)
	assert_eq(Gauntlet.rivals(7, 10, Gauntlet.FIRST_LENGTH).size(), 3)
	assert_eq(Gauntlet.pay(3, 3), 95, "a short clear pays the bonus")
	assert_eq(Gauntlet.pay(3), 45)


func test_a_win_gives_health_back() -> void:
	assert_eq(Gauntlet.rest(5, 30), 5 + Gauntlet.REST)
	assert_eq(Gauntlet.rest(-3, 30), Gauntlet.REST, "won while down")
	assert_eq(Gauntlet.rest(29, 30), 30)


func test_gauntlet_opens_after_ten_rivals() -> void:
	assert_false(Gauntlet.is_open(9))
	assert_true(Gauntlet.is_open(10))


func test_boons_offer_one_of_each_kind() -> void:
	var deck: PackedStringArray = ladder.player_deck.duplicate()
	var boons: Array[Dictionary] = Gauntlet.boons(ladder, 3, 1, deck, 30)
	assert_eq(boons.size(), 3)
	assert_eq(int(boons[0]["boon"]), Gauntlet.Boon.CARD)
	assert_eq(int(boons[1]["boon"]), Gauntlet.Boon.LEVEL)
	assert_eq(int(boons[2]["boon"]), Gauntlet.Boon.HEAL)
	assert_true(ladder.book.has_card(str(boons[0]["id"])))


func test_boons_change_only_the_run() -> void:
	var deck: PackedStringArray = ladder.player_deck.duplicate()
	var hp: int = Gauntlet.apply(ladder, {"boon": Gauntlet.Boon.CARD, "id": "storm"}, deck, 12, 30)
	assert_eq(hp, 12)
	assert_true(deck.has("storm"))
	Gauntlet.apply(ladder, {"boon": Gauntlet.Boon.LEVEL, "id": "jab"}, deck, 12, 30)
	assert_false(deck.has("jab"))
	assert_eq(DeckRules.count(deck, "jab@2"), 2, "every copy levels up")
	assert_eq(Gauntlet.apply(ladder, {"boon": Gauntlet.Boon.HEAL}, deck, 25, 30), 30, "heal stops at full")
	assert_eq(save.deck(ladder), ladder.player_deck, "the saved deck is untouched")


func test_gauntlet_pay_and_best() -> void:
	assert_eq(Gauntlet.pay(2), 30)
	assert_eq(Gauntlet.pay(5), 125)
	save.set_gauntlet({"step": 3})
	assert_eq(save.end_gauntlet(3), 45)
	assert_eq(save.gauntlet(), {})
	assert_eq(save.gauntlet_best(), 3)
	save.end_gauntlet(1)
	assert_eq(save.gauntlet_best(), 3, "best is kept")
	assert_eq(save.shards(), 45 + 15)


func test_carried_health_starts_the_duel_lower() -> void:
	var view: DuelView = DuelView.new()
	view.setup(ladder, 4, 9)
	view.set_start_hp(11)
	assert_eq(view.duel.sides[0].hp, 11)
	assert_eq(view.duel.sides[0].max_hp, ladder.levels[4].player_hp)
	view.free()


func test_daily_duel_pick_and_pay() -> void:
	for day: int in range(20000, 20020):
		assert_between(DailyDuel.pick(day, 40), 25, 40)
	assert_eq(save.daily_pick(20000, 40), save.daily_pick(20000, 90), "fixed for the day")
	assert_eq(save.win_daily(100), 50)
	assert_eq(save.win_daily(100), 0, "once a day")
	assert_eq(save.win_daily(101), 60)
	assert_eq(save.daily_streak(101), 2)
	assert_eq(save.daily_streak(103), 0)
	assert_eq(DailyDuel.pay(9), 90)


func test_save_v6_migration() -> void:
	var d: Dictionary = save.migrate({"version": 5, "gauntlet": "x", "daily_won": "y"})
	assert_eq(d["gauntlet"], {})
	assert_eq(d["daily_won"], -1)
