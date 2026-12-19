extends GutTest

const TEST_PATH: String = "user://test_save.json"

var save: Node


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


func _write(text: String) -> void:
	var f: FileAccess = FileAccess.open(TEST_PATH, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func test_fresh_save_has_defaults() -> void:
	assert_eq(save.data["version"], save.VERSION)
	assert_true(save.sound_on())
	assert_true(save.haptics_on())
	assert_false(save.reduce_motion())
	assert_false(save.fast_replay())
	assert_false(save.get_value("tutorial_done"))
	assert_eq(save.total_stars(), 0)
	assert_eq(save.get_value("avatar"), 0)
	assert_eq(save.get_value("avatar_color"), 0)
	assert_false(save.get_value("avatar_chosen"))
	assert_eq(save.battle_speed(), 0)
	assert_true(save.screen_shake())


func test_fast_replays_carry_over_as_fast_speed() -> void:
	_write('{"version": 2, "stars": {}, "fast_replay": true}')
	save.load_data()
	assert_eq(save.battle_speed(), 1)


func test_saved_speed_wins_over_old_switch() -> void:
	_write('{"version": 2, "stars": {}, "fast_replay": true, "battle_speed": 2}')
	save.load_data()
	assert_eq(save.battle_speed(), 2)


func test_reduce_motion_turns_shake_off() -> void:
	save.set_value("reduce_motion", true)
	assert_false(save.screen_shake())


func test_values_survive_a_reload() -> void:
	save.set_value("reduce_motion", true)
	save.set_stars(2, 3)
	save.load_data()
	assert_true(save.reduce_motion())
	assert_eq(save.stars(2), 3)


func test_v1_save_with_stars_skips_tips() -> void:
	_write('{"version": 1, "stars": {"0": 2}, "sound": false}')
	save.load_data()
	assert_eq(save.data["version"], save.VERSION)
	assert_eq(save.stars(0), 2)
	assert_false(save.sound_on())
	assert_true(save.get_value("tutorial_done"))
	assert_false(save.fast_replay())


func test_v1_save_without_stars_keeps_tips() -> void:
	_write('{"version": 1, "stars": {}}')
	save.load_data()
	assert_false(save.get_value("tutorial_done"))


func test_broken_file_falls_back_to_defaults() -> void:
	_write("not json {")
	save.load_data()
	assert_eq(save.total_stars(), 0)
	assert_true(save.sound_on())


func test_bad_stars_value_is_reset() -> void:
	_write('{"version": 1, "stars": [3, 3]}')
	save.load_data()
	assert_eq(save.total_stars(), 0)


func test_stars_only_go_up() -> void:
	save.set_stars(0, 2)
	save.set_stars(0, 1)
	assert_eq(save.stars(0), 2)
	save.set_stars(0, 3)
	assert_eq(save.stars(0), 3)


func test_unlock_and_next_level() -> void:
	assert_true(save.is_unlocked(0))
	assert_false(save.is_unlocked(1))
	assert_eq(save.next_level(3), 0)
	save.set_stars(0, 1)
	assert_true(save.is_unlocked(1))
	assert_eq(save.next_level(3), 1)
	save.set_stars(1, 1)
	save.set_stars(2, 1)
	assert_eq(save.next_level(3), -1)


func test_old_save_carries_over_into_the_longer_campaign() -> void:
	_write('{"version": 2, "stars": {"0": 3, "1": 2, "2": 1, "3": 3, "4": 1, "5": 2, "6": 1, "7": 2}, "tutorial_done": true}')
	save.load_data()
	assert_eq(save.total_stars(), 15)
	assert_true(save.is_unlocked(8))
	assert_false(save.is_unlocked(9))
	assert_eq(save.next_level(100), 8)
