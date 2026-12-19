class_name FxLayer
extends Control
## Short-lived battle effects drawn in one pass: shots that fly between the duelists,
## impact bursts, guard shields, healing motes and drain orbs. Positions are in this
## control's own pixels. Reduce motion keeps only what carries meaning (shields and a
## still impact mark), and drops anything that flies or drifts.

const SHIELD_SIDES: int = 6
const MAX_MOTES: int = 48

var _shots: Array[Dictionary] = []
var _bursts: Array[Dictionary] = []
var _motes: Array[Dictionary] = []
var _orbs: Array[Dictionary] = []
## By side: {"at", "radius", "color", "strength", "flash", "cracks"} or empty.
var _shields: Array[Dictionary] = [{}, {}]
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _time: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.seed = 9137
	set_process(false)


## A shot from `from` to `to` that lands after `time` seconds. Style follows the kind.
func shot(from: Vector2, to: Vector2, kind: int, color: Color, time: float, echo: bool = false) -> void:
	if Ui.reduce_motion() or time <= 0.0:
		return
	_shots.append({"from": from, "to": to, "kind": kind, "color": color, "age": 0.0, "life": time, "echo": echo})
	set_process(true)


## A flash of light and a ring where a hit lands; bigger for bigger hits.
func burst(at: Vector2, color: Color, strength: float) -> void:
	var s: float = clampf(strength, 0.0, 1.0)
	_bursts.append({"at": at, "color": color, "age": 0.0, "life": 0.32 if not Ui.reduce_motion() else 0.5, "size": 70.0 + 90.0 * s, "spikes": 6 + int(s * 6.0)})
	set_process(true)


## Raises or grows the guard shield in front of a side.
func shield(side: int, at: Vector2, radius: float, color: Color, strength: int) -> void:
	var sh: Dictionary = _shields[side]
	if sh.is_empty():
		sh = {"at": at, "radius": radius, "color": color, "strength": 0, "flash": 0.0, "cracks": [], "grow": 0.0}
		_shields[side] = sh
	sh["strength"] = int(sh["strength"]) + strength
	sh["flash"] = 0.6
	sh["grow"] = 0.0 if not Ui.reduce_motion() else 1.0
	set_process(true)


## The shield takes a blow: it flashes and cracks; at zero left it breaks apart.
func shield_hit(side: int, blocked: int, left: int) -> void:
	var sh: Dictionary = _shields[side]
	if sh.is_empty():
		return
	sh["flash"] = 1.0
	var cracks: Array = sh["cracks"]
	for i: int in mini(blocked, 4):
		cracks.append(_rng.randf() * TAU)
	sh["strength"] = left
	if left <= 0:
		var at: Vector2 = sh["at"]
		burst(at, sh["color"], 0.4)
		_shields[side] = {}
	set_process(true)


func has_shield(side: int) -> bool:
	return not _shields[side].is_empty()


## Green motes that rise around a point.
func motes(at: Vector2, color: Color, count: int, spread: float = 90.0) -> void:
	if Ui.reduce_motion():
		return
	for i: int in count:
		if _motes.size() >= MAX_MOTES:
			_motes.pop_front()
		_motes.append({
			"pos": at + Vector2(_rng.randf_range(-spread, spread), _rng.randf_range(-spread * 0.3, spread * 0.6)),
			"vel": Vector2(_rng.randf_range(-20, 20), _rng.randf_range(-260, -160)),
			"age": -_rng.randf() * 0.25, "life": 0.7, "color": color, "size": _rng.randf_range(7.0, 13.0),
		})
	set_process(true)


## Orbs that arc from `from` back to `to` over `time` seconds (drain).
func orbs(from: Vector2, to: Vector2, count: int, color: Color, time: float = 0.34) -> void:
	if Ui.reduce_motion():
		return
	for i: int in count:
		var bend: float = (float(i) / maxf(1.0, float(count - 1)) - 0.5) * 2.0
		_orbs.append({"from": from, "to": to, "bend": bend * 160.0, "age": -0.05 * i, "life": time, "color": color})
	set_process(true)


func clear() -> void:
	_shots.clear()
	_bursts.clear()
	_motes.clear()
	_orbs.clear()
	_shields = [{}, {}]
	set_process(false)
	queue_redraw()


func busy() -> bool:
	return not (_shots.is_empty() and _bursts.is_empty() and _motes.is_empty() and _orbs.is_empty())


func _process(delta: float) -> void:
	_time += delta
	for list: Array in [_shots, _bursts, _orbs]:
		for d: Dictionary in list:
			d["age"] = float(d["age"]) + delta
	for m: Dictionary in _motes:
		m["age"] = float(m["age"]) + delta
		if float(m["age"]) > 0.0:
			m["pos"] = (m["pos"] as Vector2) + (m["vel"] as Vector2) * delta
	_shots = _shots.filter(func(d: Dictionary) -> bool: return float(d["age"]) < float(d["life"]))
	_bursts = _bursts.filter(func(d: Dictionary) -> bool: return float(d["age"]) < float(d["life"]))
	_orbs = _orbs.filter(func(d: Dictionary) -> bool: return float(d["age"]) < float(d["life"]))
	_motes = _motes.filter(func(d: Dictionary) -> bool: return float(d["age"]) < float(d["life"]))
	var shields_live: bool = false
	for sh: Dictionary in _shields:
		if sh.is_empty():
			continue
		shields_live = true
		sh["flash"] = maxf(0.0, float(sh["flash"]) - delta * 3.0)
		sh["grow"] = minf(1.0, float(sh["grow"]) + delta * 7.0)
	if not busy() and not shields_live:
		set_process(false)
	queue_redraw()


func _draw() -> void:
	for sh: Dictionary in _shields:
		if not sh.is_empty():
			_draw_shield(sh)
	for d: Dictionary in _shots:
		_draw_shot(d)
	for d: Dictionary in _orbs:
		var k: float = clampf(float(d["age"]) / float(d["life"]), 0.0, 1.0)
		if float(d["age"]) < 0.0:
			continue
		var from: Vector2 = d["from"]
		var to: Vector2 = d["to"]
		var mid: Vector2 = (from + to) * 0.5 + (to - from).orthogonal().normalized() * float(d["bend"])
		var p: Vector2 = from.lerp(mid, k).lerp(mid.lerp(to, k), k)
		var col: Color = d["color"]
		draw_circle(p, 16.0, Color(col, 0.35))
		draw_circle(p, 9.0, col.lightened(0.4))
	for m: Dictionary in _motes:
		if float(m["age"]) < 0.0:
			continue
		var a: float = 1.0 - float(m["age"]) / float(m["life"])
		var col: Color = m["color"]
		var s: float = float(m["size"])
		var p: Vector2 = m["pos"]
		draw_line(p - Vector2(s, 0), p + Vector2(s, 0), Color(col, a), 4.0, true)
		draw_line(p - Vector2(0, s), p + Vector2(0, s), Color(col, a), 4.0, true)
	for d: Dictionary in _bursts:
		_draw_burst(d)


func _draw_shot(d: Dictionary) -> void:
	var k: float = clampf(float(d["age"]) / float(d["life"]), 0.0, 1.0)
	var eased: float = k * k
	var from: Vector2 = d["from"]
	var to: Vector2 = d["to"]
	var dir: Vector2 = (to - from).normalized()
	var p: Vector2 = from.lerp(to, eased)
	var col: Color = d["color"]
	if bool(d["echo"]):
		col = col.lerp(Ui.ECHO, 0.45)
	match int(d["kind"]):
		CardDef.Kind.PIERCE:
			var tail: Vector2 = from.lerp(to, maxf(0.0, eased - 0.35))
			draw_line(tail, p, Color(col, 0.35), 18.0, true)
			draw_line(tail, p, col.lightened(0.5), 6.0, true)
			draw_circle(p, 8.0, Color.WHITE)
		CardDef.Kind.DRAIN:
			for i: int in 4:
				var q: Vector2 = from.lerp(to, maxf(0.0, eased - 0.06 * i)) + dir.orthogonal() * sin(_time * 18.0 + i) * 14.0
				draw_circle(q, 18.0 - 3.5 * i, Color(col, 0.75 - 0.15 * i))
		_:
			# A slash: a crescent facing the way it flies, swelling as it goes.
			var r: float = 46.0 + 30.0 * eased
			var ang: float = dir.angle()
			var pts: PackedVector2Array = PackedVector2Array()
			for i: int in 15:
				var a: float = ang - 1.1 + 2.2 * float(i) / 14.0
				pts.append(p + Vector2.from_angle(a) * r)
			for i: int in 15:
				var a: float = ang + 1.1 - 2.2 * float(i) / 14.0
				pts.append(p - dir * r * 0.35 + Vector2.from_angle(a) * r * 0.9)
			draw_colored_polygon(pts, Color(col, 0.85))
			draw_polyline(pts.slice(0, 15), col.lightened(0.6), 5.0, true)
			var tail: Vector2 = from.lerp(to, maxf(0.0, eased - 0.25))
			draw_line(tail, p - dir * r * 0.3, Color(col, 0.3), 14.0, true)


func _draw_burst(d: Dictionary) -> void:
	var k: float = clampf(float(d["age"]) / float(d["life"]), 0.0, 1.0)
	var at: Vector2 = d["at"]
	var col: Color = d["color"]
	var size: float = float(d["size"])
	if Ui.reduce_motion():
		draw_circle(at, size * 0.45, Color(col, 0.35 * (1.0 - k)))
		return
	var a: float = 1.0 - k
	var spikes: int = int(d["spikes"])
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in spikes * 2:
		var ang: float = TAU * float(i) / float(spikes * 2) + 0.3
		var r: float = size * (0.25 + 0.75 * sqrt(k)) * (1.0 if i % 2 == 0 else 0.38)
		pts.append(at + Vector2.from_angle(ang) * r)
	draw_colored_polygon(pts, Color(col.lightened(0.3), a * 0.85))
	draw_circle(at, size * 0.22 * (1.0 - k * 0.5), Color(1, 1, 1, a))
	draw_arc(at, size * (0.4 + 0.8 * k), 0.0, TAU, 40, Color(col, a * 0.7), 6.0, true)


func _draw_shield(sh: Dictionary) -> void:
	var at: Vector2 = sh["at"]
	var col: Color = sh["color"]
	var strength: int = int(sh["strength"])
	var grow: float = float(sh["grow"])
	var flash: float = float(sh["flash"])
	var r: float = float(sh["radius"]) * (0.6 + 0.4 * grow) * (1.0 + 0.04 * sin(_time * 5.0))
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in SHIELD_SIDES:
		pts.append(at + Vector2.from_angle(TAU * float(i) / SHIELD_SIDES - PI / 2.0) * r)
	var fill: float = clampf(0.1 + 0.03 * strength, 0.1, 0.3) + flash * 0.3
	draw_colored_polygon(pts, Color(col.lerp(Color.WHITE, flash * 0.6), fill * grow))
	pts.append(pts[0])
	var width: float = clampf(4.0 + 1.2 * strength, 5.0, 16.0)
	draw_polyline(pts, Color(col.lerp(Color.WHITE, flash), 0.9 * grow), width, true)
	for c: float in sh["cracks"]:
		var dir: Vector2 = Vector2.from_angle(c)
		var a: Vector2 = at + dir * r * 0.15
		var b: Vector2 = at + dir * r * 0.55 + dir.orthogonal() * r * 0.12
		var e: Vector2 = at + dir * r * 0.95
		draw_polyline(PackedVector2Array([a, b, e]), Color(Ui.BG, 0.8), 4.0, true)
