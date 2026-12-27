class_name CardArt
extends Control
## Icon for a card kind: the painted image, or a drawn one where the image is too busy to
## read. Drawn shapes are written in a unit square (-1..1, y down) and mapped to pixels by
## hand so antialiased edges stay crisp at any size.

## Below this size the painted Hush blurs into a smudge, so it is drawn instead.
const HUSH_MIN: float = 70.0

var kind: int = CardDef.Kind.STRIKE:
	set(v):
		kind = v
		queue_redraw()
var disc: bool = true:
	set(v):
		disc = v
		queue_redraw()

var _c: Vector2
var _k: float
var _rot: float


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## True when a kind uses its painted image at this size.
static func is_painted(card_kind: int, side: float) -> bool:
	return GameArt.CARDS.has(card_kind) and (card_kind != CardDef.Kind.HUSH or side >= HUSH_MIN)


func _draw() -> void:
	var side: float = minf(size.x, size.y)
	if is_painted(kind, side):
		draw_texture_rect(GameArt.CARDS[kind], Rect2((size - Vector2(side, side)) * 0.5, Vector2(side, side)), false)
		return
	var col: Color = KindStyle.color(kind)
	var half: float = minf(size.x, size.y) * 0.5
	_c = size * 0.5
	if disc:
		draw_circle(_c, half, Color(col, 0.16), true, -1.0, true)
		draw_circle(_c, half - 1.5, Color(col, 0.45), false, 3.0, true)
	_k = half * (0.62 if disc else 0.9)
	_rot = 0.0
	match kind:
		CardDef.Kind.STRIKE:
			_sword(col)
		CardDef.Kind.PIERCE:
			_arrow(col)
		CardDef.Kind.DRAIN:
			_drop(col)
		CardDef.Kind.GUARD:
			_shield(col)
		CardDef.Kind.BREAK:
			_cracked_shield(col)
		CardDef.Kind.CHARGE:
			_bolt(col)
		CardDef.Kind.MEND:
			_cross(col)
		CardDef.Kind.HUSH:
			_hush(col)


func _t(p: Vector2) -> Vector2:
	return _c + p.rotated(_rot) * _k


func _poly(points: PackedVector2Array, col: Color, offset: Vector2 = Vector2.ZERO) -> void:
	var px: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in points:
		px.append(_t(p + offset))
	draw_colored_polygon(px, col)
	px.append(px[0])
	draw_polyline(px, col, maxf(1.0, _k * 0.03), true)


func _line(points: PackedVector2Array, col: Color, width: float) -> void:
	var px: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in points:
		px.append(_t(p))
	draw_polyline(px, col, width * _k, true)
	draw_circle(px[0], width * _k * 0.5, col, true, -1.0, true)
	draw_circle(px[px.size() - 1], width * _k * 0.5, col, true, -1.0, true)


func _dot(p: Vector2, r: float, col: Color) -> void:
	draw_circle(_t(p), r * _k, col, true, -1.0, true)


func _rect(a: Vector2, b: Vector2) -> PackedVector2Array:
	return PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)])


func _sword(col: Color) -> void:
	_rot = PI / 4.0
	var dark: Color = col.darkened(0.35)
	_poly(PackedVector2Array([Vector2(-0.14, 0.25), Vector2(-0.14, -0.68), Vector2(0, -1.0), Vector2(0.14, -0.68), Vector2(0.14, 0.25)]), col.lightened(0.15))
	_line(PackedVector2Array([Vector2(0, -0.72), Vector2(0, 0.15)]), dark, 0.05)
	_poly(_rect(Vector2(-0.44, 0.24), Vector2(0.44, 0.38)), col)
	_poly(_rect(Vector2(-0.08, 0.38), Vector2(0.08, 0.76)), dark)
	_dot(Vector2(0, 0.84), 0.13, col)


func _arrow(col: Color) -> void:
	_rot = PI / 4.0
	_line(PackedVector2Array([Vector2(0, 0.78), Vector2(0, -0.5)]), col, 0.12)
	_poly(PackedVector2Array([Vector2(-0.3, -0.42), Vector2(0, -1.0), Vector2(0.3, -0.42)]), col.lightened(0.15))
	var dark: Color = col.darkened(0.3)
	_poly(PackedVector2Array([Vector2(-0.05, 0.5), Vector2(-0.32, 0.72), Vector2(-0.32, 1.0), Vector2(-0.05, 0.78)]), dark)
	_poly(PackedVector2Array([Vector2(0.05, 0.5), Vector2(0.05, 0.78), Vector2(0.32, 1.0), Vector2(0.32, 0.72)]), dark)


func _drop(col: Color) -> void:
	var centre: Vector2 = Vector2(0, 0.25)
	var r: float = 0.6
	var pts: PackedVector2Array = PackedVector2Array([Vector2(0, -0.98)])
	# Arc between the two tangent points seen from the tip, round the bottom.
	var spread: float = PI / 2.0 - asin(r / (centre.y + 0.98))
	var a0: float = -PI / 2.0 + spread
	var a1: float = 1.5 * PI - spread
	for i: int in 25:
		var a: float = lerpf(a0, a1, float(i) / 24.0)
		pts.append(centre + Vector2(cos(a), sin(a)) * r)
	_poly(pts, col)
	_poly(PackedVector2Array([Vector2(-0.2, 0.02), Vector2(0.2, 0.02), Vector2(0, 0.52)]), Ui.BG)
	_dot(Vector2(-0.3, 0.3), 0.1, Color(1, 1, 1, 0.4))


func _shield_points(scale: float = 1.0) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array([Vector2(-0.75, -0.8), Vector2(0.75, -0.8), Vector2(0.75, -0.1)])
	for i: int in range(1, 10):
		var t: float = float(i) / 10.0
		pts.append(_bezier(Vector2(0.75, -0.1), Vector2(0.72, 0.55), Vector2(0, 0.95), t))
	pts.append(Vector2(0, 0.95))
	for i: int in range(1, 10):
		var t: float = float(i) / 10.0
		pts.append(_bezier(Vector2(0, 0.95), Vector2(-0.72, 0.55), Vector2(-0.75, -0.1), t))
	pts.append(Vector2(-0.75, -0.1))
	if scale != 1.0:
		for i: int in pts.size():
			pts[i] = pts[i] * scale
	return pts


func _bezier(a: Vector2, b: Vector2, c: Vector2, t: float) -> Vector2:
	return a.lerp(b, t).lerp(b.lerp(c, t), t)


func _shield(col: Color) -> void:
	_poly(_shield_points(), col)
	_poly(_shield_points(0.66), col.darkened(0.3), Vector2(0, -0.02))
	_line(PackedVector2Array([Vector2(-0.28, -0.2), Vector2(0, 0.08), Vector2(0.28, -0.2)]), col.lightened(0.3), 0.12)


func _cracked_shield(col: Color) -> void:
	var outline: PackedVector2Array = _shield_points()
	var crack: PackedVector2Array = PackedVector2Array([Vector2(0.05, -0.8), Vector2(-0.12, -0.42), Vector2(0.14, -0.08), Vector2(-0.1, 0.36), Vector2(0, 0.95)])
	# outline index 12 is the bottom tip (3 corners + 9 curve points).
	var bottom: int = 12
	var left: PackedVector2Array = PackedVector2Array([Vector2(-0.75, -0.8)])
	left.append_array(crack)
	for i: int in range(bottom + 1, outline.size()):
		left.append(outline[i])
	var right: PackedVector2Array = PackedVector2Array([Vector2(0.05, -0.8), Vector2(0.75, -0.8)])
	for i: int in range(2, bottom):
		right.append(outline[i])
	for i: int in range(crack.size() - 1, 0, -1):
		right.append(crack[i])
	_poly(left, col.darkened(0.1), Vector2(-0.1, 0.05))
	_poly(right, col, Vector2(0.1, -0.04))
	_poly(PackedVector2Array([Vector2(0.02, -0.98), Vector2(0.14, -0.9), Vector2(0.0, -0.86)]), col.lightened(0.2))
	_poly(PackedVector2Array([Vector2(-0.08, 1.0), Vector2(0.06, 1.04), Vector2(0.0, 1.12)]), col.lightened(0.2))


func _bolt(col: Color) -> void:
	_poly(PackedVector2Array([Vector2(0.18, -1.0), Vector2(-0.55, 0.12), Vector2(-0.04, 0.12), Vector2(-0.2, 1.0), Vector2(0.56, -0.16), Vector2(0.06, -0.16)]), col)


func _cross(col: Color) -> void:
	var w: float = 0.24
	var e: float = 0.72
	_poly(PackedVector2Array([
		Vector2(-w, -e), Vector2(w, -e), Vector2(w, -w), Vector2(e, -w), Vector2(e, w), Vector2(w, w),
		Vector2(w, e), Vector2(-w, e), Vector2(-w, w), Vector2(-e, w), Vector2(-e, -w), Vector2(-w, -w),
	]), col)
	var leaf: PackedVector2Array = PackedVector2Array()
	for i: int in 16:
		var a: float = TAU * float(i) / 16.0
		leaf.append(Vector2(cos(a) * 0.28, sin(a) * 0.12).rotated(-0.7) + Vector2(0.66, -0.68))
	_poly(leaf, col.lightened(0.3))


func _hush(col: Color) -> void:
	var wave: PackedVector2Array = PackedVector2Array()
	for i: int in 25:
		var x: float = lerpf(-0.85, 0.85, float(i) / 24.0)
		wave.append(Vector2(x, sin(x * TAU * 0.9) * 0.28))
	_line(wave, col, 0.15)
	_line(PackedVector2Array([Vector2(-0.68, 0.72), Vector2(0.68, -0.72)]), Ui.BG, 0.3)
	_line(PackedVector2Array([Vector2(-0.68, 0.72), Vector2(0.68, -0.72)]), col.lightened(0.25), 0.14)
