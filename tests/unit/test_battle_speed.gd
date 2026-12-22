extends GutTest

var _keep: Dictionary


func before_each() -> void:
	_keep = Save.data.duplicate(true)
	Save.data["tutorial_done"] = true


func after_each() -> void:
	Save.data = _keep


func _view() -> DuelView:
	var view: DuelView = DuelView.new()
	view.setup(load("res://data/ladder.tres"), 0, 3)
	view.size = Vector2(1080, 1920)
	add_child_autofree(view)
	return view


func test_instant_ends_the_round_at_once() -> void:
	Save.data["battle_speed"] = FxPlan.Speed.INSTANT
	var view: DuelView = _view()
	await wait_frames(1)
	view.select_card(0)
	view.commit()
	assert_false(view.is_busy(), "no replay to wait for")
	assert_eq(view.duel.round, 1)


func test_normal_replays_then_settles() -> void:
	Save.data["battle_speed"] = FxPlan.Speed.NORMAL
	var view: DuelView = _view()
	await wait_frames(1)
	view.select_card(0)
	view.commit()
	assert_true(view.is_busy())
	view.skip_animation()
	assert_false(view.is_busy())
	assert_eq(view.bust(0).shift, Vector2.ZERO)
	assert_eq(view.bust(1).flash, 0.0)


func test_fast_round_finishes_on_its_own() -> void:
	Save.data["battle_speed"] = FxPlan.Speed.FAST
	var view: DuelView = _view()
	await wait_frames(1)
	view.select_card(0)
	view.commit()
	await wait_seconds(4.0)
	assert_false(view.is_busy())


func _play_until_echoes(view: DuelView) -> void:
	for k: int in 3:
		view.select_card(0)
		view.commit()
		view.skip_animation()


func test_normal_echoes_send_out_ghosts_that_are_cleaned_up() -> void:
	Save.data["battle_speed"] = FxPlan.Speed.NORMAL
	var view: DuelView = _view()
	await wait_frames(1)
	_play_until_echoes(view)
	if view.duel.is_over():
		pass_test("duel ended early")
		return
	view.select_card(0)
	view.commit()
	await wait_seconds(1.2)
	var ghosts: int = 0
	for c: Node in view.find_children("*", "CharacterBust", true, false):
		if c != view.bust(0) and c != view.bust(1) and not c.is_queued_for_deletion():
			ghosts += 1
	assert_gt(ghosts, 0, "echoes are acted out by ghosts")
	view.skip_animation()
	await wait_frames(2)
	for c: Node in view.find_children("*", "CharacterBust", true, false):
		assert_true(c == view.bust(0) or c == view.bust(1), "no ghost is left behind")


func test_fast_has_no_ghosts() -> void:
	Save.data["battle_speed"] = FxPlan.Speed.FAST
	var view: DuelView = _view()
	await wait_frames(1)
	_play_until_echoes(view)
	if view.duel.is_over():
		pass_test("duel ended early")
		return
	view.select_card(0)
	view.commit()
	await wait_seconds(0.6)
	assert_eq(view.find_children("*", "CharacterBust", true, false).size(), 2)


func test_picking_a_card_cuts_the_intro_short() -> void:
	Save.data["battle_speed"] = FxPlan.Speed.NORMAL
	var view: DuelView = _view()
	await wait_frames(2)
	assert_ne(view.bust(1).shift, Vector2.ZERO, "the rival is sliding in")
	view.select_card(0)
	view.commit()
	view.skip_animation()
	assert_eq(view.bust(1).shift, Vector2.ZERO)
