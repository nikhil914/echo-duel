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
