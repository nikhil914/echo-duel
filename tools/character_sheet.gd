extends SceneTree
## Renders every character look in every pose to one PNG, for reviewing art changes.
## Run with a display (xvfb-run works):
## godot --path . --rendering-driver opengl3 --resolution 1080x1920 -s tools/character_sheet.gd -- OUT.png
## The sheet itself is a scene script loaded once autoloads are up, as in screenshots.gd.

var out: String = "user://characters.png"
var sheet: Node
var frame: int = 0


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]


func _process(_delta: float) -> bool:
	frame += 1
	if frame == 1:
		sheet = (load("res://tools/character_sheet_view.gd") as GDScript).new()
		root.add_child(sheet)
	elif frame == 3:
		sheet.call("pose_all")
	elif frame > 3 and bool(sheet.call("ready_to_shoot")):
		root.get_texture().get_image().save_png(out)
		return true
	return false
