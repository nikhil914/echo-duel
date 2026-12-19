extends GutTest
## Echo Powers: the meter, Amplify, Freeze, Rewind, and picking and levelling them.

const TEST_PATH: String = "user://test_power_save.json"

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


func _duel(kind: int, level: int = 1) -> Duel:
	var d: Duel = ladder.new_duel(3, "You", 11)
	d.set_power(0, kind, level)
	return d


func _play_rounds(d: Duel, n: int) -> void:
	for i: int in n:
		if d.is_over():
			return
		d.play_round(0, 0)


func _fill(d: Duel) -> void:
	d.meter[0] = EchoPower.need(d.power_level[0])


func test_meter_fills_with_fired_echoes() -> void:
	var d: Duel = _duel(EchoPower.AMPLIFY)
	assert_false(d.power_ready(0))
	d.play_round(0, 0)
	assert_eq(d.meter[0], 0, "no echoes on the first round")
	d.play_round(0, 0)
	assert_eq(d.meter[0], 1)
	d.play_round(0, 0)
	assert_eq(d.meter[0], 3)
	_fill(d)
	assert_true(d.power_ready(0))


func test_power_is_used_once() -> void:
	var d: Duel = _duel(EchoPower.AMPLIFY)
	_play_rounds(d, 2)
	_fill(d)
	assert_true(d.use_power(0))
	assert_false(d.power_ready(0))
	d.meter[0] = 99
	assert_false(d.use_power(0), "once per duel")


func test_no_power_never_fills() -> void:
	var d: Duel = ladder.new_duel(3, "You", 11)
	_play_rounds(d, 4)
	assert_eq(d.meter[0], 0)
	assert_false(d.power_ready(0))


func test_amplify_fires_echoes_at_play_power() -> void:
	var d: Duel = _duel(EchoPower.AMPLIFY)
	_play_rounds(d, 2)
	_fill(d)
	d.use_power(0)
	var events: Array[Dictionary] = d.play_round(0, 0)
	for e: Dictionary in events:
		if int(e["side"]) == 0 and e["echo"]:
			var card: CardDef = ladder.book.get_card(e["card"])
			assert_eq(int(e["power"]), card.play_power, card.id)
	var next: Array[Dictionary] = d.play_round(0, 0)
	for e: Dictionary in next:
		if int(e["side"]) == 0 and e["echo"]:
			assert_eq(int(e["power"]), ladder.book.get_card(e["card"]).echo_power, "one round only")


func test_amplify_top_level_adds_one() -> void:
	var d: Duel = _duel(EchoPower.AMPLIFY, EchoPower.MAX)
	_play_rounds(d, 2)
	_fill(d)
	d.use_power(0)
	for e: Dictionary in d.play_round(0, 0):
		if int(e["side"]) == 0 and e["echo"]:
			assert_eq(int(e["power"]), ladder.book.get_card(e["card"]).play_power + 1)


func test_freeze_stops_rival_echoes() -> void:
	var d: Duel = _duel(EchoPower.FREEZE)
	_play_rounds(d, 2)
	_fill(d)
	d.use_power(0)
	var seen: int = 0
	for e: Dictionary in d.play_round(0, 0):
		if int(e["side"]) == 1 and e["echo"]:
			assert_true(e["cancelled"])
			assert_true(e.get("frozen", false))
			seen += 1
	assert_gt(seen, 0)
	for e: Dictionary in d.play_round(0, 0):
		if int(e["side"]) == 1 and e["echo"]:
			assert_false(e.get("frozen", false), "level 1 lasts one round")


func test_freeze_top_level_lasts_two_rounds() -> void:
	var d: Duel = _duel(EchoPower.FREEZE, EchoPower.MAX)
	_play_rounds(d, 2)
	_fill(d)
	d.use_power(0)
	d.play_round(0, 0)
	var frozen: int = 0
	for e: Dictionary in d.play_round(0, 0):
		if int(e["side"]) == 1 and e["echo"] and e.get("frozen", false):
			frozen += 1
	assert_gt(frozen, 0)


func test_rewind_returns_the_last_card() -> void:
	var d: Duel = _duel(EchoPower.REWIND, EchoPower.MAX)
	_play_rounds(d, 2)
	_fill(d)
	var me: Side = d.sides[0]
	var last: String = me.echoes[0]
	var echoes: int = me.echoes.size()
	var hand: int = me.hand.size()
	me.hp -= 5
	var hp: int = me.hp
	assert_true(d.use_power(0))
	assert_eq(me.echoes.size(), echoes - 1)
	assert_eq(me.hand.size(), hand + 1)
	assert_eq(me.hand[me.hand.size() - 1], last)
	assert_eq(me.hp, hp + EchoPower.REWIND_HEAL)


func test_copy_keeps_power_state() -> void:
	var d: Duel = _duel(EchoPower.FREEZE)
	_play_rounds(d, 2)
	_fill(d)
	d.use_power(0)
	var c: Duel = d.copy()
	assert_eq(c.frozen, d.frozen)
	assert_eq(c.power_used, d.power_used)
	assert_eq(c.meter, d.meter)


func test_meter_shrinks_with_level() -> void:
	for lvl: int in range(2, EchoPower.MAX):
		assert_lt(EchoPower.need(lvl), EchoPower.need(lvl - 1))
	assert_eq(EchoPower.need(EchoPower.MAX), EchoPower.need(EchoPower.MAX - 1), "level 5 makes the power stronger instead")


func test_powers_open_with_wins_and_amplify_is_picked_first() -> void:
	assert_eq(save.power_pick(), EchoPower.NONE)
	for i: int in 5:
		save.set_stars(i, 2)
	assert_eq(save.power_pick(), EchoPower.AMPLIFY)
	save.set_power_pick(EchoPower.FREEZE)
	assert_eq(save.power_pick(), EchoPower.AMPLIFY, "Freeze is not open yet")
	for i: int in 20:
		save.set_stars(i, 2)
	save.set_power_pick(EchoPower.FREEZE)
	assert_eq(save.power_pick(), EchoPower.FREEZE)


func test_upgrading_a_power_costs_shards() -> void:
	for i: int in 5:
		save.set_stars(i, 2)
	save.add_shards(250)
	assert_true(save.upgrade_power(EchoPower.AMPLIFY))
	assert_eq(save.power_level(EchoPower.AMPLIFY), 2)
	assert_eq(save.shards(), 150)
	assert_false(save.upgrade_power(EchoPower.AMPLIFY), "level 3 costs 200")
	assert_false(save.upgrade_power(EchoPower.REWIND), "not open")
