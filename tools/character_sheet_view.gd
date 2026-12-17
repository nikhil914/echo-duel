extends ColorRect
## Grid of busts for tools/character_sheet.gd: rival looks, then avatar looks, one
## column per pose. Each pose is caught near its peak.

const CELL: float = 136.0
const POSES: Array[String] = ["rest", "attack", "hit", "block", "cast", "heal", "win", "lose"]
## Seconds after the pose starts at which the sheet is taken.
const PEAK: float = 0.17

var busts: Array[CharacterBust] = []
var _clock: float = -1.0


func _ready() -> void:
	color = Ui.BG
	size = Vector2(1080, 1920)
	var looks: Array[CharacterLook] = []
	for i: int in CharacterLook.RIVAL_LOOKS:
		looks.append(CharacterLook.rival(i, Color.from_hsv(float(i) / 8.0, 0.45, 0.97)))
	for i: int in CharacterLook.AVATAR_COUNT:
		looks.append(CharacterLook.avatar(i, i))
	for r: int in looks.size():
		for c: int in POSES.size():
			var b: CharacterBust = CharacterBust.new()
			b.set_look(looks[r].copy())
			b.alive = false
			b.position = Vector2(c * CELL + 6.0, r * CELL + 6.0)
			b.custom_minimum_size = Vector2(CELL - 12.0, CELL - 12.0)
			b.size = b.custom_minimum_size
			add_child(b)
			b.set_deferred("size", b.custom_minimum_size)
			busts.append(b)


func pose_all() -> void:
	for i: int in busts.size():
		var b: CharacterBust = busts[i]
		match POSES[i % POSES.size()]:
			"attack": b.attack()
			"hit": b.hit(1.0)
			"block": b.block()
			"cast": b.cast(Ui.ACCENT)
			"heal": b.heal()
			"win": b.win()
			"lose": b.lose()
	_clock = 0.0


func _process(delta: float) -> void:
	if _clock >= 0.0:
		_clock += delta


func ready_to_shoot() -> bool:
	return _clock >= PEAK
