extends SceneTree
## Plays a seeded duel and saves frames from one round's replay, so effects can be
## reviewed without a phone. Run with a display (xvfb-run works):
## godot --path . --rendering-driver opengl3 --resolution 540x960 -s tools/fx_frames.gd -- OUT_DIR [level] [rounds] [seed]
## Plays `rounds` rounds at once, then records the next one every FRAME_EVERY seconds.
## Uses its own save file, so your progress is left alone.

const FRAME_EVERY: float = 0.1
const FRAMES: int = 40

var out: String = "user://fx"
var level: int = 2
var rounds: int = 3
var seed_value: int = 11
var view: Node
var step: int = 0
var clock: float = 0.0
var shot: int = 0


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	if args.size() > 1:
		level = int(args[1])
	if args.size() > 2:
		rounds = int(args[2])
	if args.size() > 3:
		seed_value = int(args[3])
	DirAccess.make_dir_recursive_absolute(out)


func _process(delta: float) -> bool:
	step += 1
	if step == 1:
		var save: Node = root.get_node("Save")
		save.set("path", "user://fx_frames_save.json")
		save.call("load_data")
		save.call("set_value", "tutorial_done", true)
		var bg: ColorRect = ColorRect.new()
		bg.color = Color("#13141d")
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		root.add_child(bg)
		view = (load("res://view/duel_view.gd") as GDScript).new()
		view.call("setup", load("res://data/ladder.tres"), level, seed_value)
		var margin: MarginContainer = MarginContainer.new()
		margin.set_anchors_preset(Control.PRESET_FULL_RECT)
		for side: String in ["left", "right", "top", "bottom"]:
			margin.add_theme_constant_override("margin_" + side, 40)
		margin.add_child(view)
		root.add_child(margin)
		return false
	if step < 4:
		return false
	if rounds > 0:
		if not bool(view.call("is_busy")):
			view.call("select_card", 0)
			view.call("commit")
			view.call("skip_animation")
			rounds -= 1
		return false
	if shot == 0 and clock == 0.0:
		view.call("select_card", 0)
		view.call("commit")
	clock += delta
	if clock >= shot * FRAME_EVERY:
		root.get_texture().get_image().save_png("%s/fx_%02d.png" % [out, shot])
		shot += 1
	if shot >= FRAMES:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://fx_frames_save.json"))
		return true
	return false
