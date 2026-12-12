class_name RingLayer
extends Control
## Rings that grow and fade, the duel's visual "echo". With ambient on it keeps a few
## slow ones drifting behind the board; pulse() adds quick ones on top of a card.

const AMBIENT_EVERY: float = 1.7
const SEGMENTS: int = 56

var ambient: bool = false:
	set(v):
		ambient = v
		set_process(true)
var tint: Color = Color("#7a5af0")

var _rings: Array[Dictionary] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _spawn_in: float = 0.2


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.seed = 4242


## Adds count rings at the point, each starting a little after the previous one.
func pulse(at: Vector2, color: Color, radius: float = 150.0, life: float = 0.55, count: int = 2, width: float = 6.0) -> void:
	for i: int in count:
		_rings.append({
			"pos": at, "vel": Vector2.ZERO, "age": -0.12 * i, "life": life,
			"r0": radius * 0.25, "r1": radius, "color": color, "width": width, "alpha": 0.9,
		})
	set_process(true)


func clear() -> void:
	_rings.clear()
	queue_redraw()


func _process(delta: float) -> void:
	if ambient:
		_spawn_in -= delta
		if _spawn_in <= 0.0 and size.x > 0.0:
			_spawn_in = AMBIENT_EVERY
			_spawn_ambient()
	for r: Dictionary in _rings:
		r["age"] = float(r["age"]) + delta
		r["pos"] = (r["pos"] as Vector2) + (r["vel"] as Vector2) * delta
	_rings = _rings.filter(func(r: Dictionary) -> bool: return float(r["age"]) < float(r["life"]))
	queue_redraw()
	if not ambient and _rings.is_empty():
		set_process(false)


func _spawn_ambient() -> void:
	var at: Vector2 = Vector2(_rng.randf_range(0.1, 0.9) * size.x, _rng.randf_range(0.1, 0.9) * size.y)
	var drift: Vector2 = Vector2.from_angle(_rng.randf() * TAU) * 14.0
	var big: float = _rng.randf_range(260.0, 460.0)
	for i: int in 3:
		_rings.append({
			"pos": at, "vel": drift, "age": -0.9 * i, "life": 6.5,
			"r0": 20.0, "r1": big, "color": tint, "width": 4.0, "alpha": 0.16,
		})


func _draw() -> void:
	for r: Dictionary in _rings:
		var age: float = float(r["age"])
		if age < 0.0:
			continue
		var t: float = age / float(r["life"])
		var radius: float = lerpf(float(r["r0"]), float(r["r1"]), 1.0 - pow(1.0 - t, 2.0))
		var col: Color = r["color"]
		col.a = float(r["alpha"]) * (1.0 - t)
		draw_arc(r["pos"], radius, 0.0, TAU, SEGMENTS, col, float(r["width"]) * (1.0 - t * 0.5), true)
