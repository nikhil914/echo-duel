extends SceneTree
## Renders the main screens to PNG for store listings and pull requests. Run with a
## display (xvfb-run works):
## godot --path . --rendering-driver opengl3 --resolution 540x960 -s tools/screenshots.gd -- OUT_DIR
## Uses its own save file, so your progress is left alone.

var out: String = "user://shots"
var main: Node
var step: int = 0
var wait: int = 0
var steps: Array = []


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	steps = [
		_open,
		func() -> void: _shot("01_title"),
		func() -> void: main.show_levels(),
		30,
		func() -> void: _shot("02_rivals"),
		func() -> void: main.show_intro(2),
		func() -> void: _shot("03_rival_intro"),
		func() -> void: main.start_game(2),
		func() -> void: _shot("04_duel_coach"),
		func() -> void: _game().select_card(0),
		func() -> void: _shot("05_duel_pick"),
		func() -> void: _game().commit(),
		func() -> void: _game().skip_animation(),
		func() -> void: _game().select_card(1),
		func() -> void: _game().commit(),
		func() -> void: _game().skip_animation(),
		func() -> void: _game().select_card(2),
		func() -> void: _game().commit(),
		func() -> void: _game().skip_animation(),
		func() -> void: _game().select_card(0),
		func() -> void: _game().commit(),
		70,
		func() -> void: _shot("06_duel_replay"),
		func() -> void: _game().skip_animation(),
		func() -> void: _shot("07_duel_forecast"),
		func() -> void: main.show_pause(),
		40,
		func() -> void: _shot("08_pause"),
		func() -> void: main.show_help(),
		40,
		func() -> void: _shot("09_help"),
		func() -> void: main._close_overlay(),
		func() -> void: main._on_finished(true, 2, ""),
		60,
		func() -> void: _shot("10_victory"),
		func() -> void: main._close_overlay(),
		func() -> void: main._on_finished(false, 0, "Vesper won with 12 HP left."),
		60,
		func() -> void: _shot("11_defeat"),
		func() -> void: main.show_settings(),
		func() -> void: _shot("12_settings"),
		func() -> void: main.show_how_to(),
		func() -> void: _shot("13_how_to"),
	]


# Autoloads are ready only once the first frame runs, so the save is swapped here.
func _open() -> void:
	var save: Node = root.get_node("Save")
	save.set("path", "user://screenshots_save.json")
	save.call("load_data")
	save.call("set_stars", 0, 3)
	save.call("set_stars", 1, 2)
	var scene: PackedScene = load("res://main.tscn")
	main = scene.instantiate()
	root.add_child(main)


func _game() -> Node:
	return main.get("_game")


func _shot(name: String) -> void:
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])


func _process(_delta: float) -> bool:
	if wait > 0:
		wait -= 1
		return false
	if step >= steps.size():
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://screenshots_save.json"))
		return true
	var s: Variant = steps[step]
	step += 1
	if s is int:
		wait = s
	else:
		(s as Callable).call()
		wait = 20
	return false
