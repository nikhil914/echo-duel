extends GutTest

var _keep: Dictionary


func before_each() -> void:
	_keep = Save.data.duplicate(true)
	Save.data["reduce_motion"] = false


func after_each() -> void:
	Save.data = _keep


func _layer() -> FxLayer:
	var l: FxLayer = FxLayer.new()
	l.size = Vector2(1080, 1920)
	add_child_autofree(l)
	return l


func test_break_shards_hush_rings_and_stamps_play_out() -> void:
	var l: FxLayer = _layer()
	l.shards(Vector2(500, 500), Color.WHITE, 12)
	l.implode(Vector2(300, 300), Color.WHITE)
	l.stamp(Vector2(300, 300), Color.WHITE)
	l.spiral(Vector2(400, 400), Color.WHITE, 10, 0.3)
	assert_true(l.busy())
	await wait_seconds(1.1)
	assert_false(l.busy(), "every effect fades on its own")


func test_aura_lasts_until_cleared_and_tracks_strength() -> void:
	var l: FxLayer = _layer()
	l.aura(0, Vector2(200, 200), 80.0, Color.CYAN, 2)
	l.aura(0, Vector2(200, 200), 80.0, Color.CYAN, 5)
	await wait_seconds(0.8)
	assert_true(l.has_aura(0))
	assert_false(l.has_aura(1))
	l.clear()
	assert_false(l.has_aura(0))


func test_a_broken_shield_throws_shards() -> void:
	var l: FxLayer = _layer()
	l.shield(1, Vector2(500, 300), 100.0, Color.BLUE, 3)
	l.shield_hit(1, 3, 0)
	assert_false(l.has_shield(1))
	assert_true(l.busy())


func test_reduce_motion_keeps_only_still_marks() -> void:
	Save.data["reduce_motion"] = true
	var l: FxLayer = _layer()
	l.shards(Vector2(500, 500), Color.WHITE, 12)
	l.implode(Vector2(300, 300), Color.WHITE)
	l.spiral(Vector2(400, 400), Color.WHITE, 10, 0.3)
	assert_false(l.busy(), "nothing that flies or shrinks")
	l.stamp(Vector2(300, 300), Color.WHITE)
	assert_true(l.busy(), "the hush stamp still shows")
