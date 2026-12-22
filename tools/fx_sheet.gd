extends SceneTree
## Saves one contact sheet for each card kind: a strip of frames from a replayed round
## where you play that kind with two echoes of it behind it, so every effect and echo
## ghost can be reviewed without a phone. Run with a display (xvfb-run works):
## godot --path . --rendering-driver opengl3 --resolution 540x960 -s tools/fx_sheet.gd -- OUT_DIR
## Uses its own save file, so your progress is left alone.

const KINDS: Array = [
	["hush", "hush"], ["guard", "brace"], ["break", "shatter"], ["charge", "focus"],
	["strike", "slash"], ["pierce", "needle"], ["drain", "leech"], ["mend", "patch"],
	["recoil", "coda"],
]
const LEVEL: int = 1
const TIMES: Array[float] = [0.55, 0.75, 0.95, 1.15, 1.35, 1.6, 1.9, 2.3]
const SCALE: float = 0.4

var out: String = "user://fx_sheet"
var kind: int = 0
var view: Node
var holder: Control
var step: int = 0
var warm: int = 0
var clock: float = -1.0
var shot: int = 0
var frames: Array[Image] = []


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)


func _process(delta: float) -> bool:
	step += 1
	if step == 1:
		var save: Node = root.get_node("Save")
		save.set("path", "user://fx_sheet_save.json")
		save.call("load_data")
		save.call("set_value", "tutorial_done", true)
		save.call("set_value", "battle_speed", 0)
		var bg: ColorRect = ColorRect.new()
		bg.color = Color("#13141d")
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		root.add_child(bg)
		_start()
		return false
	if step < 4:
		return false
	if warm < 2:
		if not bool(view.call("is_busy")):
			view.call("select_card", 0)
			view.call("commit")
			view.call("skip_animation")
			warm += 1
		return false
	if clock < 0.0:
		view.call("select_card", 0)
		view.call("commit")
		clock = 0.0
		return false
	clock += delta
	if shot < TIMES.size() and clock >= TIMES[shot]:
		var img: Image = root.get_texture().get_image()
		img.resize(int(img.get_width() * SCALE), int(img.get_height() * SCALE), Image.INTERPOLATE_BILINEAR)
		frames.append(img)
		shot += 1
	if shot < TIMES.size():
		return false
	_save_strip()
	kind += 1
	if kind >= KINDS.size():
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://fx_sheet_save.json"))
		return true
	_start()
	return false


func _start() -> void:
	if holder != null:
		holder.queue_free()
	var deck: PackedStringArray = PackedStringArray()
	for i: int in 8:
		deck.append(str(KINDS[kind][1]))
	view = (load("res://view/duel_view.gd") as GDScript).new()
	view.call("setup", load("res://data/ladder.tres"), LEVEL, 7, deck)
	holder = MarginContainer.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		holder.add_theme_constant_override("margin_" + side, 40)
	holder.add_child(view)
	root.add_child(holder)
	step = 1
	warm = 0
	clock = -1.0
	shot = 0
	frames.clear()


func _save_strip() -> void:
	var w: int = frames[0].get_width()
	var h: int = frames[0].get_height()
	var gap: int = 6
	var strip: Image = Image.create(w * frames.size() + gap * (frames.size() - 1), h, false, frames[0].get_format())
	strip.fill(Color("#000000"))
	for i: int in frames.size():
		strip.blit_rect(frames[i], Rect2i(0, 0, w, h), Vector2i(i * (w + gap), 0))
	strip.save_jpg("%s/%02d_%s.jpg" % [out, kind + 1, str(KINDS[kind][0])], 0.82)
