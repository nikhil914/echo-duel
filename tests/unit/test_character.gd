extends GutTest

var _motion: bool


func before_each() -> void:
	_motion = Save.reduce_motion()
	Save.data["reduce_motion"] = false


func after_each() -> void:
	Save.data["reduce_motion"] = _motion


func _bust(l: CharacterLook) -> CharacterBust:
	var b: CharacterBust = CharacterBust.new()
	b.set_look(l)
	b.size = Vector2(200, 200)
	add_child_autofree(b)
	return b


func _signature(l: CharacterLook) -> String:
	return "%d/%d/%d/%d" % [l.gear, l.prop, l.eyes, l.body]


func test_rival_looks_are_all_different() -> void:
	var seen: Dictionary = {}
	for i: int in CharacterLook.RIVAL_LOOKS:
		seen[_signature(CharacterLook.rival(i, Color.WHITE))] = true
	assert_eq(seen.size(), CharacterLook.RIVAL_LOOKS)


func test_avatar_looks_are_all_different_and_named() -> void:
	var seen: Dictionary = {}
	for i: int in CharacterLook.AVATAR_COUNT:
		seen[_signature(CharacterLook.avatar(i, 0))] = true
	assert_eq(seen.size(), CharacterLook.AVATAR_COUNT)
	assert_eq(Strings.AVATAR_NAMES.size(), CharacterLook.AVATAR_COUNT)
	assert_eq(Strings.AVATAR_BLURBS.size(), CharacterLook.AVATAR_COUNT)
	assert_eq(Strings.COLOUR_NAMES.size(), CharacterLook.AVATAR_COLORS.size())


func test_avatar_index_wraps_and_takes_the_colour() -> void:
	var l: CharacterLook = CharacterLook.avatar(CharacterLook.AVATAR_COUNT + 1, 2)
	assert_eq(_signature(l), _signature(CharacterLook.avatar(1, 0)))
	assert_eq(l.color, CharacterLook.AVATAR_COLORS[2])


func test_saved_avatar_follows_settings() -> void:
	var keep: Array = [Save.get_value("avatar", 0), Save.get_value("avatar_color", 0)]
	Save.data["avatar"] = 3
	Save.data["avatar_color"] = 5
	var l: CharacterLook = CharacterLook.saved_avatar()
	assert_eq(_signature(l), _signature(CharacterLook.avatar(3, 5)))
	assert_eq(l.color, CharacterLook.AVATAR_COLORS[5])
	Save.data["avatar"] = keep[0]
	Save.data["avatar_color"] = keep[1]


func test_rival_portrait_keeps_its_look_index() -> void:
	var p: RivalPortrait = RivalPortrait.new()
	p.setup(Color.RED, RivalPortrait.LOOKS + 2)
	assert_eq(p.variant, 2)
	assert_eq(_signature(p.look), _signature(CharacterLook.rival(2, Color.RED)))
	p.free()


func test_poses_return_to_rest() -> void:
	var b: CharacterBust = _bust(CharacterLook.avatar(0, 0))
	for pose: Callable in [b.attack, b.hit.bind(1.0), b.block, b.cast, b.heal]:
		pose.call()
		await wait_seconds(0.8)
		assert_eq(b.shift, Vector2.ZERO)
		assert_eq(b.hand_l, Vector2.ZERO)
		assert_almost_eq(b.zoom, 1.0, 0.001)
		assert_eq(b.mood, CharacterBust.Mood.NORMAL)


func test_attack_lunges_toward_the_opponent() -> void:
	var b: CharacterBust = _bust(CharacterLook.avatar(0, 0))
	b.toward = Vector2(0, -1)
	b.attack()
	var lowest: float = 0.0
	for i: int in 30:
		await wait_frames(1)
		lowest = minf(lowest, b.shift.y)
	assert_lt(lowest, 0.0, "the player bust lunges up the screen")


func test_lose_holds_defeated_and_win_clears_it() -> void:
	var b: CharacterBust = _bust(CharacterLook.rival(0, Color.WHITE))
	b.lose()
	await wait_seconds(0.7)
	assert_true(b.defeated)
	b.win()
	assert_false(b.defeated)
	assert_eq(b.mood, CharacterBust.Mood.HAPPY)


func test_reduce_motion_keeps_the_bust_still() -> void:
	Save.data["reduce_motion"] = true
	var b: CharacterBust = _bust(CharacterLook.rival(5, Color.WHITE))
	b.attack()
	b.block()
	b.hit(1.0)
	await wait_seconds(0.1)
	assert_eq(b.shift, Vector2.ZERO)
	assert_eq(b.hand_r, Vector2.ZERO)
	assert_eq(b.mood, CharacterBust.Mood.HURT, "the face still reacts")


func test_reset_pose_clears_everything() -> void:
	var b: CharacterBust = _bust(CharacterLook.avatar(4, 1))
	b.win()
	await wait_seconds(0.1)
	b.reset_pose()
	assert_eq(b.shift, Vector2.ZERO)
	assert_eq(b.glow, 0.0)
	assert_eq(b.mood, CharacterBust.Mood.NORMAL)


func test_every_look_draws_in_every_mood() -> void:
	var looks: Array[CharacterLook] = []
	for i: int in CharacterLook.RIVAL_LOOKS:
		looks.append(CharacterLook.rival(i, Color.WHITE))
	for i: int in CharacterLook.AVATAR_COUNT:
		looks.append(CharacterLook.avatar(i, i))
	for l: CharacterLook in looks:
		var b: CharacterBust = _bust(l)
		for m: int in CharacterBust.Mood.size():
			b.mood = m
			b.queue_redraw()
		await wait_frames(1)
	pass_test("every look drew in every mood")


func test_duel_view_shows_your_avatar() -> void:
	var keep: int = int(Save.get_value("avatar", 0))
	Save.data["avatar"] = 2
	var ladder: LadderDef = load("res://data/ladder.tres")
	var view: DuelView = DuelView.new()
	view.setup(ladder, 0, 7)
	add_child_autofree(view)
	await wait_frames(1)
	assert_eq(_signature(view.bust(0).look), _signature(CharacterLook.avatar(2, int(Save.get_value("avatar_color", 0)))))
	assert_true(view.bust(1) is RivalPortrait)
	assert_eq(view.bust(0).toward, Vector2(0, -1))
	Save.data["avatar"] = keep


func test_impact_freezes_then_flinches() -> void:
	var b: CharacterBust = _bust(CharacterLook.rival(1, Color.WHITE))
	b.impact(1.0, 0.12, true)
	assert_gt(b.flash, 0.0)
	assert_eq(b.mood, CharacterBust.Mood.HURT)
	await wait_seconds(0.8)
	assert_eq(b.flash, 0.0)
	assert_eq(b.shift, Vector2.ZERO)


func test_impact_skips_the_flash_when_not_allowed() -> void:
	var b: CharacterBust = _bust(CharacterLook.rival(1, Color.WHITE))
	b.impact(1.0, 0.1, false)
	assert_eq(b.flash, 0.0)
