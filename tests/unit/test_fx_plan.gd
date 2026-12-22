extends GutTest

const K := CardDef.Kind


func _e(kind: int, amount: int, side: int = 0, cancelled: bool = false) -> Dictionary:
	return {"side": side, "card": "", "echo": false, "kind": kind, "power": amount, "amount": amount, "blocked": 0, "recoil": 0, "cancelled": cancelled}


func _busy_round(n: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i: int in n:
		out.append(_e(K.STRIKE, 9, i % 2))
	return out


func test_one_beat_per_event_in_order() -> void:
	var events: Array[Dictionary] = [_e(K.GUARD, 5), _e(K.STRIKE, 3, 1), _e(K.MEND, 2)]
	var beats: Array[Dictionary] = FxPlan.build(events, FxPlan.Speed.NORMAL)
	assert_eq(beats.size(), 3)
	for i: int in beats.size():
		assert_eq(beats[i]["event"], i)
		assert_lt(float(beats[i]["start"]), float(beats[i]["impact"]))
		if i > 0:
			assert_gt(float(beats[i]["start"]), float(beats[i - 1]["impact"]), "a beat starts after the last one lands")


func test_attacks_wind_up_longer_than_self_cards() -> void:
	var beats: Array[Dictionary] = FxPlan.build([_e(K.STRIKE, 3), _e(K.GUARD, 3)], FxPlan.Speed.NORMAL)
	var strike: float = float(beats[0]["impact"]) - float(beats[0]["start"])
	var guard: float = float(beats[1]["impact"]) - float(beats[1]["start"])
	assert_gt(strike, guard)


func test_hit_stop_grows_with_damage_and_is_capped() -> void:
	var small: float = FxPlan.hold_for(_e(K.STRIKE, 1), FxPlan.Speed.NORMAL)
	var big: float = FxPlan.hold_for(_e(K.STRIKE, 7), FxPlan.Speed.NORMAL)
	var huge: float = FxPlan.hold_for(_e(K.STRIKE, 40), FxPlan.Speed.NORMAL)
	assert_gt(big, small)
	assert_eq(huge, FxPlan.HOLD_MAX)
	assert_lt(FxPlan.hold_for(_e(K.PIERCE, 7), FxPlan.Speed.NORMAL), big, "pierce freezes for less")
	assert_lte(FxPlan.hold_for(_e(K.STRIKE, 40), FxPlan.Speed.FAST), FxPlan.HOLD_MAX_FAST)


func test_no_hit_stop_without_damage_or_for_self_cards() -> void:
	assert_eq(FxPlan.hold_for(_e(K.STRIKE, 0), FxPlan.Speed.NORMAL), 0.0)
	assert_eq(FxPlan.hold_for(_e(K.GUARD, 5), FxPlan.Speed.NORMAL), 0.0)
	assert_eq(FxPlan.hold_for(_e(K.MEND, 5), FxPlan.Speed.NORMAL), 0.0)
	assert_eq(FxPlan.hold_for(_e(K.STRIKE, 5, 0, true), FxPlan.Speed.NORMAL), 0.0)


func test_busy_rounds_stay_near_the_budget() -> void:
	for n: int in [1, 4, 8, 12]:
		var beats: Array[Dictionary] = FxPlan.build(_busy_round(n), FxPlan.Speed.NORMAL)
		var total: float = FxPlan.length(beats, FxPlan.Speed.NORMAL)
		assert_lt(total, FxPlan.BUDGET + 0.8, "%d events take %.2f s" % [n, total])


func test_fast_is_quicker_than_normal() -> void:
	var events: Array[Dictionary] = _busy_round(6)
	var normal: float = FxPlan.length(FxPlan.build(events, FxPlan.Speed.NORMAL), FxPlan.Speed.NORMAL)
	var fast: float = FxPlan.length(FxPlan.build(events, FxPlan.Speed.FAST), FxPlan.Speed.FAST)
	assert_lt(fast, normal * 0.7)


func test_instant_has_no_beats() -> void:
	assert_eq(FxPlan.build(_busy_round(5), FxPlan.Speed.INSTANT).size(), 0)
	assert_eq(FxPlan.length([], FxPlan.Speed.INSTANT), 0.0)


func test_still_mode_has_no_hit_stop() -> void:
	for b: Dictionary in FxPlan.build(_busy_round(5), FxPlan.Speed.NORMAL, true):
		assert_eq(b["hold"], 0.0)


func test_flash_gate_allows_three_a_second() -> void:
	var gate: FxPlan.FlashGate = FxPlan.FlashGate.new()
	assert_true(gate.allow(0.0))
	assert_true(gate.allow(0.1))
	assert_true(gate.allow(0.2))
	assert_false(gate.allow(0.3))
	assert_false(gate.allow(0.95))
	assert_true(gate.allow(1.05))


func test_flash_gate_never_passes_more_than_three_in_any_second() -> void:
	var gate: FxPlan.FlashGate = FxPlan.FlashGate.new()
	var passed: Array[float] = []
	var t: float = 0.0
	while t < 5.0:
		if gate.allow(t):
			passed.append(t)
		t += 0.05
	for i: int in passed.size():
		var count: int = 0
		for p: float in passed:
			if p >= passed[i] and p < passed[i] + 1.0:
				count += 1
		assert_lte(count, 3)


func test_real_rounds_from_a_duel_fit_the_budget() -> void:
	var ladder: LadderDef = load("res://data/ladder.tres")
	var duel: Duel = ladder.new_duel(99, "You", 5)
	var worst: float = 0.0
	while not duel.is_over():
		var events: Array[Dictionary] = duel.play_round(0, 0)
		worst = maxf(worst, FxPlan.length(FxPlan.build(events, FxPlan.Speed.NORMAL), FxPlan.Speed.NORMAL))
	assert_lt(worst, FxPlan.BUDGET + 0.8)


func _echo(kind: int, amount: int, side: int = 0) -> Dictionary:
	var e: Dictionary = _e(kind, amount, side)
	e["echo"] = true
	return e


func test_played_card_and_echo_of_one_kind_resonate() -> void:
	var events: Array[Dictionary] = [_echo(K.STRIKE, 2), _e(K.STRIKE, 4), _e(K.STRIKE, 3, 1)]
	var marks: Array[Dictionary] = FxPlan.accents(events)
	assert_false(marks[0]["resonant"], "the first of the pair carries nothing")
	assert_true(marks[1]["resonant"])
	assert_false(marks[2]["resonant"], "the other side does not join in")


func test_two_echoes_alone_do_not_resonate() -> void:
	var marks: Array[Dictionary] = FxPlan.accents([_echo(K.GUARD, 2), _echo(K.GUARD, 2)])
	assert_false(marks[1]["resonant"])


func test_a_cut_off_echo_does_not_resonate() -> void:
	var cut: Dictionary = _echo(K.STRIKE, 2)
	cut["cancelled"] = true
	var marks: Array[Dictionary] = FxPlan.accents([cut, _e(K.STRIKE, 4)])
	assert_false(marks[1]["resonant"])


func test_third_landed_attack_is_the_finale() -> void:
	var events: Array[Dictionary] = [_e(K.STRIKE, 2), _e(K.GUARD, 3), _e(K.PIERCE, 2, 1), _e(K.STRIKE, 0), _e(K.DRAIN, 3)]
	var marks: Array[Dictionary] = FxPlan.accents(events)
	assert_true(marks[4]["finale"])
	assert_eq(marks.filter(func(m: Dictionary) -> bool: return m["finale"]).size(), 1)
	var two: Array[Dictionary] = FxPlan.accents([_e(K.STRIKE, 2), _e(K.STRIKE, 2)])
	assert_false(two[1]["finale"], "two attacks are not enough")


func test_finale_freezes_longer_within_its_own_cap() -> void:
	var e: Dictionary = _e(K.STRIKE, 40)
	assert_gt(FxPlan.hold_for(e, FxPlan.Speed.NORMAL, true), FxPlan.hold_for(e, FxPlan.Speed.NORMAL))
	assert_almost_eq(FxPlan.hold_for(e, FxPlan.Speed.NORMAL, true), FxPlan.HOLD_MAX * FxPlan.FINALE_HOLD, 0.0001)
	assert_lte(FxPlan.hold_for(e, FxPlan.Speed.FAST, true), FxPlan.HOLD_MAX_FAST)


func test_ghosts_only_for_echoes_at_normal_speed() -> void:
	var events: Array[Dictionary] = [_echo(K.STRIKE, 2), _e(K.STRIKE, 3)]
	var normal: Array[Dictionary] = FxPlan.build(events, FxPlan.Speed.NORMAL)
	assert_true(normal[0]["ghost"])
	assert_false(normal[1]["ghost"])
	for b: Dictionary in FxPlan.build(events, FxPlan.Speed.FAST):
		assert_false(b["ghost"], "fast skips ghosts")
	for b: Dictionary in FxPlan.build(events, FxPlan.Speed.NORMAL, true):
		assert_false(b["ghost"], "reduce motion skips ghosts")
