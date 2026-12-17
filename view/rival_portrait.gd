class_name RivalPortrait
extends Control
## Rival bust drawn from simple shapes, tinted with the rival's colour. Each ladder
## slot gets its own headgear or mask so rivals read apart at a glance. It breathes
## and blinks while idle, flinches on hit() and slumps grey once defeated.

const LOOKS: int = 8
const BLINK_EVERY: Vector2 = Vector2(2.4, 5.0)
const BREATH_HZ: float = 0.35

var color: Color = Color.WHITE
var variant: int = 0
## 0..1, set by hit(): shakes the bust and flushes it red.
var hurt: float = 0.0:
	set(v):
		hurt = v
		queue_redraw()

## Idle motion; off for small ladder thumbnails and with reduce motion.
var alive: bool = true:
	set(v):
		alive = v
		set_process(v)
var defeated: bool = false:
	set(v):
		defeated = v
		queue_redraw()
var dimmed: bool = false:
	set(v):
		dimmed = v
		queue_redraw()

var _c: Vector2
var _k: float
var _jolt: Vector2 = Vector2.ZERO
var _frame: StyleBoxFlat = Ui.box(Color.BLACK, 34)
var _time: float = 0.0
var _blink: float = 0.0
var _next_blink: float = 1.5


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(170, 170)
	clip_contents = true
	_frame.set_border_width_all(4)


func setup(tint: Color, index: int) -> void:
	color = tint
	variant = posmod(index, LOOKS)
	queue_redraw()


func _process(delta: float) -> void:
	if Ui.reduce_motion() or defeated:
		if _blink != 0.0 or _time != 0.0:
			_blink = 0.0
			_time = 0.0
			queue_redraw()
		return
	_time += delta
	_next_blink -= delta
	if _next_blink <= 0.0:
		_blink = 1.0
		_next_blink = randf_range(BLINK_EVERY.x, BLINK_EVERY.y)
	_blink = maxf(0.0, _blink - delta * 8.0)
	queue_redraw()


func hit() -> void:
	var t: Tween = create_tween()
	t.tween_property(self, "hurt", 1.0, 0.05)
	t.tween_property(self, "hurt", 0.0, 0.35)


func _draw() -> void:
	var half: float = minf(size.x, size.y) * 0.5
	_k = half
	_jolt = Vector2(sin(hurt * 40.0), cos(hurt * 31.0)) * hurt * 0.06
	_jolt.y += sin(_time * TAU * BREATH_HZ) * 0.018 + (0.12 if defeated else 0.0)
	_c = size * 0.5
	var base: Color = color
	if defeated or dimmed:
		var grey: float = base.get_luminance()
		base = base.lerp(Color(grey, grey, grey), 0.75 if defeated else 0.85).darkened(0.25 if defeated else 0.45)
	var skin: Color = base.lerp(Ui.BAD, hurt * 0.6)
	var dark: Color = base.darkened(0.55)
	_frame.bg_color = base.darkened(0.72)
	_frame.border_color = Color(base, 0.7)
	draw_style_box(_frame, Rect2(Vector2.ZERO, size))
	match variant:
		0: _apprentice(skin, dark)
		1: _knight(skin, dark)
		2: _blades(skin, dark)
		3: _sage(skin, dark)
		4: _veiled(skin, dark)
		5: _iron(skin, dark)
		6: _cinders(skin, dark)
		_: _keeper(skin, dark)


func _t(p: Vector2) -> Vector2:
	return _c + (p + _jolt) * _k


func _poly(points: PackedVector2Array, col: Color) -> void:
	var px: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in points:
		px.append(_t(p))
	draw_colored_polygon(px, col)
	px.append(px[0])
	draw_polyline(px, col, 1.5, true)


func _oval(centre: Vector2, radii: Vector2, col: Color, from: float = 0.0, to: float = TAU) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	var steps: int = 28
	for i: int in steps + 1:
		var a: float = lerpf(from, to, float(i) / float(steps))
		pts.append(centre + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	if to - from < TAU:
		pts.append(centre)
	else:
		pts.remove_at(pts.size() - 1)
	_poly(pts, col)


func _line(a: Vector2, b: Vector2, col: Color, width: float) -> void:
	draw_line(_t(a), _t(b), col, width * _k, true)


func _shoulders(col: Color, wide: float = 0.72) -> void:
	_oval(Vector2(0, 0.98), Vector2(wide, 0.5), col, PI, TAU)


func _eyes(col: Color, y: float = -0.08, gap: float = 0.17, r: float = 0.06) -> void:
	var squash: float = 1.1 * (1.0 - _blink * 0.85) * (0.35 if defeated else 1.0)
	_oval(Vector2(-gap, y), Vector2(r, r * squash), col)
	_oval(Vector2(gap, y), Vector2(r, r * squash), col)


func _apprentice(skin: Color, dark: Color) -> void:
	_shoulders(dark.lightened(0.2))
	_poly(PackedVector2Array([Vector2(0, -0.86), Vector2(0.5, 0.25), Vector2(-0.5, 0.25)]), dark.lightened(0.1))
	_oval(Vector2(0, -0.02), Vector2(0.32, 0.36), skin)
	_eyes(Ui.BG, -0.04, 0.13, 0.075)
	_eyes(Color.WHITE, -0.07, 0.11, 0.025)
	_oval(Vector2(0, 0.17), Vector2(0.08, 0.05), dark, 0.0, PI)


func _knight(skin: Color, dark: Color) -> void:
	_shoulders(dark.lightened(0.15), 0.8)
	_poly(PackedVector2Array([Vector2(0.05, -0.5), Vector2(0.18, -0.92), Vector2(0.3, -0.85), Vector2(0.22, -0.45)]), Ui.BAD.lerp(skin, 0.4))
	_oval(Vector2(0, -0.08), Vector2(0.38, 0.44), skin.darkened(0.1))
	_poly(PackedVector2Array([Vector2(-0.38, -0.1), Vector2(0.38, -0.1), Vector2(0.38, 0.05), Vector2(-0.38, 0.05)]), Ui.BG)
	_line(Vector2(0, 0.08), Vector2(0, 0.32), dark, 0.05)
	_eyes(skin.lightened(0.5), -0.025, 0.16, 0.035)


func _blades(skin: Color, dark: Color) -> void:
	for s: float in [-1.0, 1.0]:
		_line(Vector2(-0.62 * s, 0.55), Vector2(0.62 * s, -0.78), Ui.MUTED.lerp(skin, 0.3), 0.07)
		_line(Vector2(-0.46 * s, 0.33), Vector2(-0.3 * s, 0.45), dark, 0.07)
	_shoulders(dark.lightened(0.15))
	_oval(Vector2(0, -0.02), Vector2(0.3, 0.37), skin)
	_poly(PackedVector2Array([Vector2(-0.34, -0.16), Vector2(0.34, -0.16), Vector2(0.3, 0.02), Vector2(-0.3, 0.02)]), dark)
	_line(Vector2(-0.2, -0.07), Vector2(-0.08, -0.05), Color.WHITE, 0.035)
	_line(Vector2(0.2, -0.07), Vector2(0.08, -0.05), Color.WHITE, 0.035)
	_oval(Vector2(0.3, -0.06), Vector2(0.16, 0.05), dark)


func _sage(skin: Color, dark: Color) -> void:
	_shoulders(dark.lightened(0.25), 0.66)
	_oval(Vector2(0, -0.48), Vector2(0.14, 0.12), dark.lightened(0.2))
	_oval(Vector2(0, -0.02), Vector2(0.34, 0.38), skin)
	_oval(Vector2(0, 0.3), Vector2(0.24, 0.22), skin.lightened(0.35), 0.0, PI)
	for s: float in [-1.0, 1.0]:
		var c: Vector2 = Vector2(0.14 * s, -0.05)
		_line(c + Vector2(-0.07, 0), c + Vector2(0, 0.035), dark, 0.03)
		_line(c + Vector2(0, 0.035), c + Vector2(0.07, 0), dark, 0.03)
	_line(Vector2(-0.07, 0.16), Vector2(0.07, 0.16), dark, 0.025)


func _veiled(skin: Color, dark: Color) -> void:
	_shoulders(dark)
	_oval(Vector2(0, -0.05), Vector2(0.46, 0.55), dark.lightened(0.12))
	_oval(Vector2(0, -0.02), Vector2(0.3, 0.36), skin)
	_poly(PackedVector2Array([Vector2(-0.33, 0.02), Vector2(0.33, 0.02), Vector2(0.24, 0.42), Vector2(0, 0.5), Vector2(-0.24, 0.42)]), dark.lightened(0.3))
	_eyes(Ui.BG, -0.1, 0.13, 0.05)
	_eyes(skin.lightened(0.6), -0.11, 0.12, 0.018)


func _iron(skin: Color, dark: Color) -> void:
	_shoulders(dark.lightened(0.2), 0.9)
	_poly(PackedVector2Array([Vector2(-0.42, -0.5), Vector2(0.42, -0.5), Vector2(0.38, 0.4), Vector2(-0.38, 0.4)]), skin.darkened(0.15))
	_poly(PackedVector2Array([Vector2(-0.42, -0.5), Vector2(0.42, -0.5), Vector2(0.42, -0.36), Vector2(-0.42, -0.36)]), skin.lightened(0.15))
	_poly(PackedVector2Array([Vector2(-0.3, -0.18), Vector2(0.3, -0.18), Vector2(0.3, -0.06), Vector2(-0.3, -0.06)]), Ui.BG)
	for x: float in [-0.16, 0.0, 0.16]:
		_line(Vector2(x, 0.04), Vector2(x, 0.3), dark, 0.035)
	_eyes(Ui.BAD.lerp(Ui.GOLD, 0.5), -0.12, 0.15, 0.03)


func _cinders(skin: Color, dark: Color) -> void:
	_shoulders(dark.lightened(0.1))
	var flame: Color = Ui.GOLD.lerp(skin, 0.4)
	for i: int in 5:
		var x: float = lerpf(-0.3, 0.3, float(i) / 4.0)
		var tall: float = 0.72 if i == 2 else (0.62 if i % 2 == 1 else 0.52)
		_poly(PackedVector2Array([Vector2(x - 0.09, -0.3), Vector2(x, -tall), Vector2(x + 0.09, -0.3)]), flame)
	_oval(Vector2(0, -0.02), Vector2(0.31, 0.37), skin)
	_poly(PackedVector2Array([Vector2(-0.33, -0.36), Vector2(0.33, -0.36), Vector2(0.33, -0.26), Vector2(-0.33, -0.26)]), Ui.GOLD)
	_line(Vector2(-0.2, -0.04), Vector2(-0.07, -0.08), Ui.BG, 0.05)
	_line(Vector2(0.2, -0.04), Vector2(0.07, -0.08), Ui.BG, 0.05)
	_oval(Vector2(0, 0.17), Vector2(0.07, 0.03), dark)


func _keeper(skin: Color, dark: Color) -> void:
	for i: int in 3:
		draw_arc(_t(Vector2(0, -0.08)), _k * (0.5 + 0.12 * i), 0.0, TAU, 48, Color(skin, 0.5 - 0.14 * i), 3.0, true)
	_shoulders(dark.lightened(0.15), 0.62)
	_oval(Vector2(0, -0.06), Vector2(0.32, 0.38), skin.darkened(0.15))
	_poly(PackedVector2Array([Vector2(-0.24, -0.06), Vector2(0.24, -0.06), Vector2(0.24, -0.0), Vector2(-0.24, 0.0)]), Color.WHITE)
	_oval(Vector2(0, -0.03), Vector2(0.06, 0.06), Ui.BG)
