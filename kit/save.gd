extends Node
## Versioned JSON save in user://save.json. Keys are free-form per game; DEFAULTS
## lists the ones every build knows about.

signal changed

const PATH: String = "user://save.json"
const VERSION: int = 2
const DEFAULTS: Dictionary = {
	"stars": {},
	"sound": true,
	"haptics": true,
	"reduce_motion": false,
	"fast_replay": false,
	"battle_speed": 0,
	"screen_shake": true,
	"tutorial_done": false,
	"avatar": 0,
	"avatar_color": 0,
	"avatar_chosen": false,
}

var path: String = PATH
var data: Dictionary = {}


func _ready() -> void:
	load_data()


func load_data() -> void:
	data = DEFAULTS.duplicate(true)
	data["version"] = VERSION
	if not FileAccess.file_exists(path):
		return
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		return
	if json.data is Dictionary:
		data.merge(migrate(json.data), true)
	data["version"] = VERSION


## Brings an older save up to VERSION. Version 1 had no tutorial flag; anyone who
## already has a star has played a duel, so they skip the first-duel tips.
static func migrate(old: Dictionary) -> Dictionary:
	var d: Dictionary = old.duplicate(true)
	var from: int = int(d.get("version", 1))
	if from < 2:
		var stars_map: Variant = d.get("stars", {})
		if stars_map is Dictionary and not (stars_map as Dictionary).is_empty():
			d["tutorial_done"] = true
	# "Fast replays" became the Fast battle speed.
	if not d.has("battle_speed") and bool(d.get("fast_replay", false)):
		d["battle_speed"] = 1
	if not d.get("stars", {}) is Dictionary:
		d["stars"] = {}
	d["version"] = VERSION
	return d


func flush() -> void:
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_warning("Save: cannot write %s" % path)
		return
	f.store_string(JSON.stringify(data))
	f.close()
	changed.emit()


func get_value(key: String, fallback: Variant = null) -> Variant:
	return data.get(key, DEFAULTS.get(key, fallback) if fallback == null else fallback)


func set_value(key: String, value: Variant) -> void:
	data[key] = value
	flush()


func stars(level: int) -> int:
	var all: Dictionary = data.get("stars", {})
	return int(all.get(str(level), 0))


func set_stars(level: int, value: int) -> void:
	var all: Dictionary = data.get("stars", {})
	if value > stars(level):
		all[str(level)] = value
		data["stars"] = all
		flush()


func total_stars() -> int:
	var total: int = 0
	var all: Dictionary = data.get("stars", {})
	for v: Variant in all.values():
		total += int(v)
	return total


func is_unlocked(level: int) -> bool:
	return level == 0 or stars(level - 1) > 0


## First level not yet beaten, or -1 when every level has at least one star.
func next_level(count: int) -> int:
	for i: int in count:
		if stars(i) == 0:
			return i
	return -1


func sound_on() -> bool:
	return bool(data.get("sound", true))


func haptics_on() -> bool:
	return bool(data.get("haptics", true))


func reduce_motion() -> bool:
	return bool(data.get("reduce_motion", false))


func fast_replay() -> bool:
	return bool(data.get("fast_replay", false))


## 0 Normal, 1 Fast, 2 Instant (FxPlan.Speed).
func battle_speed() -> int:
	return int(data.get("battle_speed", 0))


func screen_shake() -> bool:
	return bool(data.get("screen_shake", true)) and not reduce_motion()
