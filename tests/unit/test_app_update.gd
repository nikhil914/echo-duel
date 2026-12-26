extends GutTest

const NOW: int = 1_800_000_000
const DAY: int = 24 * 60 * 60
const TEST_PATH: String = "user://test_update_save.json"


class FakePlugin:
	extends RefCounted
	signal update_state(state: int, version: int, immediate: bool)
	signal update_declined(version: int, immediate: bool)
	var calls: Array[String] = []

	func check() -> void:
		calls.append("check")

	func start() -> void:
		calls.append("start")

	func install() -> void:
		calls.append("install")


var plugin: FakePlugin
var main: Control
var _path: String
var _data: Dictionary


func before_each() -> void:
	_path = Save.path
	_data = Save.data
	Save.path = TEST_PATH
	Save.data = Save.DEFAULTS.duplicate(true)
	plugin = FakePlugin.new()
	main = (load("res://main.tscn") as PackedScene).instantiate()
	add_child_autofree(main)
	main.use_updater(PlayUpdater.new(plugin))
	plugin.calls.clear()


func after_each() -> void:
	await _settle()
	Save.path = _path
	Save.data = _data
	if FileAccess.file_exists(TEST_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))


func _send(state: AppUpdater.State, version: int = 10900, immediate: bool = false) -> void:
	plugin.update_state.emit(state, version, immediate)


## Screens grab focus deferred, so let that land before the next one replaces them.
func _settle() -> void:
	await wait_process_frames(1)


func _sheet_open() -> bool:
	return main._overlay != null


func _press(text: String) -> void:
	await _settle()
	for b: Node in main._overlay.find_children("*", "Button", true, false):
		if (b as Button).text == text:
			(b as Button).pressed.emit()
			return
	fail_test("no button %s" % text)


func test_later_lasts_three_days() -> void:
	var later: Dictionary = UpdateLater.make(10900, NOW)
	assert_true(UpdateLater.hides(later, 10900, NOW))
	assert_true(UpdateLater.hides(later, 10900, NOW + 3 * DAY - 1))
	assert_false(UpdateLater.hides(later, 10900, NOW + 3 * DAY))


func test_newer_version_ends_later() -> void:
	var later: Dictionary = UpdateLater.make(10900, NOW)
	assert_false(UpdateLater.hides(later, 10901, NOW))
	assert_false(UpdateLater.hides(later, 11000, NOW), "1.10.0 is newer than 1.9.0")
	assert_true(UpdateLater.hides(later, 10899, NOW))


func test_nothing_is_hidden_before_later_or_with_the_clock_set_back() -> void:
	assert_false(UpdateLater.hides({}, 10900, NOW))
	assert_false(UpdateLater.hides(UpdateLater.make(10900, NOW), 10900, NOW - DAY))


func test_later_survives_the_save_file() -> void:
	Save.set_value("update_later", UpdateLater.make(10900, NOW))
	Save.load_data()
	assert_true(UpdateLater.hides(Save.get_value("update_later"), 10900, NOW + DAY))
	assert_eq(Save.migrate({"update_later": 5})["update_later"], {})


func test_builds_without_the_plugin_do_nothing() -> void:
	var updater: AppUpdater = main._make_updater()
	assert_false(updater is PlayUpdater)
	updater.check()
	updater.start()
	updater.install()
	assert_eq(updater.state, AppUpdater.State.NONE)


func test_checks_on_start_and_on_resume() -> void:
	main.use_updater(PlayUpdater.new(plugin))
	assert_eq(plugin.calls, ["check"] as Array[String])
	main.notification(NOTIFICATION_APPLICATION_RESUMED)
	assert_eq(plugin.calls, ["check", "check"] as Array[String])


func test_update_starts_the_download() -> void:
	_send(AppUpdater.State.AVAILABLE)
	assert_true(_sheet_open())
	await _press(Strings.UPDATE)
	assert_eq(plugin.calls, ["start"] as Array[String])
	assert_false(_sheet_open())
	_send(AppUpdater.State.DOWNLOADING)
	assert_false(_sheet_open())


func test_later_hides_this_version_only() -> void:
	_send(AppUpdater.State.AVAILABLE)
	await _press(Strings.UPDATE_LATER)
	_send(AppUpdater.State.AVAILABLE)
	assert_false(_sheet_open())
	_send(AppUpdater.State.AVAILABLE, 10901)
	assert_true(_sheet_open())


func test_back_and_play_cancel_count_as_later() -> void:
	_send(AppUpdater.State.AVAILABLE)
	await _settle()
	main.go_back()
	assert_eq(int(Save.get_value("update_later")["version"]), 10900)
	assert_false(_sheet_open())
	_send(AppUpdater.State.AVAILABLE, 10901)
	await _press(Strings.UPDATE)
	_send(AppUpdater.State.NONE, 10901)
	plugin.update_declined.emit(10901, false)
	_send(AppUpdater.State.AVAILABLE, 10901)
	assert_false(_sheet_open())


func test_prompt_waits_for_the_title_screen() -> void:
	await _settle()
	main.start_game(0)
	await _settle()
	_send(AppUpdater.State.AVAILABLE)
	assert_false(_sheet_open())
	main.show_levels()
	assert_false(_sheet_open())
	await _settle()
	main.show_title()
	assert_true(_sheet_open())


func test_prompt_never_replaces_another_sheet() -> void:
	main.go_back()
	var quit_sheet: Control = main._overlay
	_send(AppUpdater.State.AVAILABLE)
	assert_eq(main._overlay, quit_sheet)


func test_restart_prompt_comes_back_on_resume() -> void:
	_send(AppUpdater.State.READY_TO_INSTALL)
	await _press(Strings.UPDATE_LATER)
	main.show_title()
	assert_false(_sheet_open())
	main.notification(NOTIFICATION_APPLICATION_RESUMED)
	_send(AppUpdater.State.READY_TO_INSTALL)
	assert_true(_sheet_open())
	await _press(Strings.UPDATE_RESTART)
	assert_eq(plugin.calls, ["check", "install"] as Array[String])


func test_failed_update_can_be_tried_again() -> void:
	_send(AppUpdater.State.FAILED)
	assert_true(_sheet_open())
	await _press(Strings.TRY_AGAIN)
	assert_eq(plugin.calls, ["start"] as Array[String])


func test_immediate_update_opens_play_directly_until_cancelled() -> void:
	_send(AppUpdater.State.AVAILABLE, 10900, true)
	assert_false(_sheet_open())
	assert_eq(plugin.calls, ["start"] as Array[String])
	_send(AppUpdater.State.AVAILABLE, 10900, true)
	assert_eq(plugin.calls.size(), 2, "a stalled update resumes")
	_send(AppUpdater.State.NONE)
	plugin.update_declined.emit(10900, true)
	_send(AppUpdater.State.AVAILABLE, 10900, true)
	assert_eq(plugin.calls.size(), 2)


func test_failed_immediate_update_is_not_reopened_by_itself() -> void:
	_send(AppUpdater.State.FAILED, 10900, true)
	await _press(Strings.UPDATE_LATER)
	_send(AppUpdater.State.AVAILABLE, 10900, true)
	assert_eq(plugin.calls, [] as Array[String])
