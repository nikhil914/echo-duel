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
		func() -> void: _unlock_to(24),
		func() -> void: main.open_map(),
		30,
		func() -> void: _shot("14_chapter_map"),
		func() -> void: main._turn_chapter(-1),
		30,
		func() -> void: _shot("15_chapter_two"),
		func() -> void: main.show_intro(24),
		func() -> void: _shot("16_twist_intro"),
		func() -> void: main.start_game(24),
		30,
		func() -> void: _shot("17_twist_duel"),
		func() -> void: main.show_intro(99),
		func() -> void: _shot("18_final_rival"),
		func() -> void: _unlock_to(41),
		func() -> void: main.start_game(41),
		30,
		func() -> void: _shot("19_wide_hand"),
		func() -> void: main.show_avatar(main.show_title, true),
		30,
		func() -> void: _shot("20_your_look"),
		func() -> void: main.show_intro(45),
		30,
		func() -> void: _shot("21_reward_choice"),
		func() -> void: main.start_game(41),
		30,
		func() -> void: _game().set("_first_win", true),
		func() -> void: main._on_finished(true, 3, ""),
		60,
		func() -> void: _shot("22_pick_a_card"),
		func() -> void: main._close_overlay(),
		func() -> void: _pick_some(),
		func() -> void: main.show_deck(main.show_title),
		30,
		func() -> void: _shot("23_your_deck"),
		func() -> void: _level_some(),
		func() -> void: main.show_deck(main.show_title),
		30,
		func() -> void: _shot("24_card_levels"),
		func() -> void: main.start_game(60),
		30,
		func() -> void: _shot("25_levelled_hand"),
		func() -> void: root.get_node("Save").call("add_shards", 250),
		func() -> void: main.show_deck(main.show_title),
		30,
		func() -> void: _shot("26_echo_power_pick"),
		func() -> void: main.start_game(60),
		30,
		func() -> void: _game().duel.meter[0] = 20,
		func() -> void: _game()._update_power(),
		10,
		func() -> void: _shot("27_echo_power_ready"),
		func() -> void: _game().use_power(),
		30,
		func() -> void: _shot("28_echo_power_used"),
		func() -> void: _unlock_to(44),
		func() -> void: main.show_intro(44),
		30,
		func() -> void: (main.find_children("*", "ScrollContainer", true, false)[0] as ScrollContainer).scroll_vertical = 2000,
		10,
		func() -> void: _shot("29_new_card_reward"),
		func() -> void: main.show_challenges(),
		30,
		func() -> void: _shot("30_challenges"),
		func() -> void: main._start_gauntlet(),
		30,
		func() -> void: main._on_finished(true, 3, ""),
		60,
		func() -> void: _shot("31_gauntlet_boon"),
		func() -> void: main._close_overlay(),
		func() -> void: main.show_challenges(),
		30,
		func() -> void: _shot("32_gauntlet_run"),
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


## Gives stars to every level before `level` so the map opens on its chapter.
func _unlock_to(level: int) -> void:
	var save: Node = root.get_node("Save")
	for i: int in level:
		save.call("set_stars", i, 1 + (i * 7) % 3)


## Picks the first offered card for a run of won levels, so the deck screen has a collection.
func _pick_some() -> void:
	var save: Node = root.get_node("Save")
	var ladder: LadderDef = main.get("ladder")
	for i: int in range(2, 30):
		save.call("pick", ladder, i, DeckRules.offer(ladder, i)[i % 3])


## Gives Shards and levels a few cards, for the card level screens.
func _level_some() -> void:
	var save: Node = root.get_node("Save")
	var ladder: LadderDef = main.get("ladder")
	save.call("add_shards", 900)
	for id: String in ["wildfire", "wildfire", "slash", "slash", "slow_fuse"]:
		save.call("upgrade_card", ladder, id)
	save.call("add_shards", -save.call("shards") + 75)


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
