class_name FxLayer
extends Control
## Short-lived battle effects drawn in one pass: shots that fly between the duelists,
## impact bursts, guard shields and their shards, charge auras, hush rings and stamps,
## healing motes and drain orbs. Positions are in this
## control's own pixels. Reduce motion keeps only what carries meaning (shields and a
## still impact mark), and drops anything that flies or drifts.

const SHIELD_SIDES: int = 6
const MAX_MOTES: int = 48
const MAX_SHARDS: int = 40
const SHARD_GRAVITY: float = 1400.0

var _shots: Array[Dictionary] = []
var _bursts: Array[Dictionary] = []
var _motes: Array[Dictionary] = []
var _orbs: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _stamps: Array[Dictionary] = []
var _shards: Array[Dictionary] = []
var _spirals: Array[Dictionary] = []
## By side: {"at", "radius", "color", "strength", "flash", "cracks"} or empty.
var _shields: Array[Dictionary] = [{}, {}]
## By side: {"at", "radius", "color", "strength", "flash"} or empty. Lasts the round.
var _auras: Array[Dictionary] = [{}, {}]
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _time: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.seed = 9137
	set_process(false)


## A shot from `from` to `to` that lands after `time` seconds. Style follows the kind.
## A charged shot leaves a trail in the charge colour.
func shot(from: Vector2, to: Vector2, kind: int, color: Color, time: float, echo: bool = false, charged: bool = false) -> void:
	if Ui.reduce_motion() or time <= 0.0:
		return
	_shots.append({"from": from, "to": to, "kind": kind, "color": color, "age": 0.0, "life": time, "echo": echo, "charged": charged})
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
		shards(at, sh["color"], 10, float(sh["radius"]) * 0.7)
		_shields[side] = {}
	set_process(true)


func has_shield(side: int) -> bool:
	return not _shields[side].is_empty()


func shield_at(side: int) -> Vector2:
	return _shields[side].get("at", Vector2.ZERO)


## Pieces of glass that fly out from a point and fall.
func shards(at: Vector2, color: Color, count: int, spread: float = 60.0) -> void:
	if Ui.reduce_motion():
		return
	for i: int in count:
		if _shards.size() >= MAX_SHARDS:
			_shards.pop_front()
		var dir: Vector2 = Vector2.from_angle(_rng.randf() * TAU)
		_shards.append({
			"pos": at + dir * _rng.randf_range(0.0, spread), "vel": dir * _rng.randf_range(260.0, 620.0) + Vector2(0, -260.0),
			"spin": _rng.randf_range(-14.0, 14.0), "turn": _rng.randf() * TAU, "size": _rng.randf_range(10.0, 22.0),
			"age": 0.0, "life": _rng.randf_range(0.45, 0.7), "color": color.lightened(_rng.randf_range(0.1, 0.5)),
		})
	set_process(true)


## Rings that shrink into a point: a hush landing, or an echo that is cut off.
func implode(at: Vector2, color: Color, radius: float = 110.0, count: int = 3, life: float = 0.38) -> void:
	if Ui.reduce_motion():
		return
	for i: int in count:
		_rings.append({"at": at, "color": color, "r": radius * (1.0 - 0.15 * i), "age": -0.08 * i, "life": life})
	set_process(true)


## A "muted" mark that pops onto a hushed echo and fades.
func stamp(at: Vector2, color: Color, size: float = 46.0) -> void:
	_stamps.append({"at": at, "color": color, "size": size, "age": 0.0, "life": 0.9})
	set_process(true)


## Motes that spiral in from around a point over `time` seconds (charging up).
func spiral(at: Vector2, color: Color, count: int, time: float, radius: float = 230.0) -> void:
	if Ui.reduce_motion() or time <= 0.0:
		return
	for i: int in count:
		_spirals.append({"at": at, "color": color, "a0": TAU * float(i) / float(count), "r": radius * _rng.randf_range(0.8, 1.1), "age": -0.02 * i, "life": time})
	set_process(true)


## A ring of charge around a side that stays for the rest of the round and brightens
## with every point added.
func aura(side: int, at: Vector2, radius: float, color: Color, strength: int) -> void:
	var a: Dictionary = _auras[side]
	if a.is_empty():
		a = {"at": at, "radius": radius, "color": color, "strength": 0, "flash": 0.0}
		_auras[side] = a
	a["strength"] = strength
	a["flash"] = 1.0
	set_process(true)


func has_aura(side: int) -> bool:
	return not _auras[side].is_empty()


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
	_rings.clear()
	_stamps.clear()
	_shards.clear()
	_spirals.clear()
	_shields = [{}, {}]
	_auras = [{}, {}]
	set_process(false)
	queue_redraw()


func busy() -> bool:
	for list: Array in [_shots, _bursts, _motes, _orbs, _rings, _stamps, _shards, _spirals]:
		if not list.is_empty():
			return true
	return false


func _process(delta: float) -> void:
	_time += delta
	for list: Array in [_shots, _bursts, _orbs, _rings, _stamps, _spirals]:
		for d: Dictionary in list:
			d["age"] = float(d["age"]) + delta
	for d: Dictionary in _shards:
		d["age"] = float(d["age"]) + delta
		d["vel"] = (d["vel"] as Vector2) + Vector2(0, SHARD_GRAVITY * delta)
		d["pos"] = (d["pos"] as Vector2) + (d["vel"] as Vector2) * delta
		d["turn"] = float(d["turn"]) + float(d["spin"]) * delta
	for m: Dictionary in _motes:
		m["age"] = float(m["age"]) + delta
		if float(m["age"]) > 0.0:
			m["pos"] = (m["pos"] as Vector2) + (m["vel"] as Vector2) * delta
	_shots = _shots.filter(func(d: Dictionary) -> bool: return float(d["age"]) < float(d["life"]))
	_bursts = _bursts.filter(func(d: Dictionary) -> bool: return float(d["age"]) < float(d["life"]))
	_orbs = _orbs.filter(func(d: Dictionary) -> bool: return float(d["age"]) < float(d["life"]))
	_motes = _motes.filter(func(d: Dictionary) -> bool: return float(d["age"]) < float(d["life"]))
	_rings = _rings.filter(func(d: Dictionary) -> bool: return float(d["age"]) < float(d["life"]))
	_stamps = _stamps.filter(func(d: Dictionary) -> bool: return float(d["age"]) < float(d["life"]))
	_shards = _shards.filter(func(d: Dictionary) -> bool: return float(d["age"]) < float(d["life"]))
	_spirals = _spirals.filter(func(d: Dictionary) -> bool: return float(d["age"]) < float(d["life"]))
	var shields_live: bool = false
	for a: Dictionary in _auras:
		if not a.is_empty():
			shields_live = true
			a["flash"] = maxf(0.0, float(a["flash"]) - delta * 2.5)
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
	for a: Dictionary in _auras:
		if not a.is_empty():
			_draw_aura(a)
	for sh: Dictionary in _shields:
		if not sh.is_empty():
			_draw_shield(sh)
	for d: Dictionary in _spirals:
		if float(d["age"]) < 0.0:
			continue
		var k: float = clampf(float(d["age"]) / float(d["life"]), 0.0, 1.0)
		var ang: float = float(d["a0"]) + k * 2.4
		var p: Vector2 = (d["at"] as Vector2) + Vector2.from_angle(ang) * float(d["r"]) * (1.0 - k * k)
		var col: Color = d["color"]
		draw_circle(p, 13.0, Color(col, 0.3 * (0.4 + k)))
		draw_circle(p, 6.0, Color(col.lightened(0.5), 0.5 + 0.5 * k))
	for d: Dictionary in _rings:
		if float(d["age"]) < 0.0:
			continue
		var k: float = clampf(float(d["age"]) / float(d["life"]), 0.0, 1.0)
		var r: float = maxf(2.0, float(d["r"]) * (1.0 - k))
		draw_arc(d["at"], r, 0.0, TAU, 40, Color(d["color"], 0.25 + 0.65 * k), 4.0 + 6.0 * k, true)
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
	for d: Dictionary in _shards:
		var a: float = 1.0 - float(d["age"]) / float(d["life"])
		var at: Vector2 = d["pos"]
		var sz: float = float(d["size"])
		var rot: float = float(d["turn"])
		var pts: PackedVector2Array = PackedVector2Array([
			at + Vector2.from_angle(rot) * sz,
			at + Vector2.from_angle(rot + 2.3) * sz * 0.6,
			at + Vector2.from_angle(rot + 3.9) * sz * 0.8,
		])
		draw_colored_polygon(pts, Color(d["color"], a))
	for d: Dictionary in _bursts:
		_draw_burst(d)
	for d: Dictionary in _stamps:
		_draw_stamp(d)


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
	if bool(d.get("charged", false)):
		var trail: Vector2 = from.lerp(to, maxf(0.0, eased - 0.45))
		var charge: Color = KindStyle.color(CardDef.Kind.CHARGE)
		draw_line(trail, p, Color(charge, 0.28), 34.0, true)
		draw_line(trail, p, Color(charge.lightened(0.4), 0.6), 8.0, true)
	match int(d["kind"]):
		CardDef.Kind.HUSH:
			# A soft ring that shrinks as it drifts in.
			var r: float = 54.0 * (1.0 - 0.6 * eased)
			draw_arc(p, r, 0.0, TAU, 40, Color(col, 0.85), 6.0, true)
			draw_arc(p, r * 0.55, 0.0, TAU, 32, Color(col.lightened(0.4), 0.6), 4.0, true)
		CardDef.Kind.BREAK:
			# A spinning wedge.
			var r: float = 40.0
			var spin: float = _time * 16.0
			var pts: PackedVector2Array = PackedVector2Array()
			for i: int in 3:
				pts.append(p + Vector2.from_angle(spin + TAU * float(i) / 3.0) * r * (1.0 if i == 0 else 0.55))
			draw_colored_polygon(pts, Color(col, 0.95))
			pts.append(pts[0])
			draw_polyline(pts, col.lightened(0.6), 4.0, true)
			var tail: Vector2 = from.lerp(to, maxf(0.0, eased - 0.2))
			draw_line(tail, p, Color(col, 0.3), 12.0, true)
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


func _draw_stamp(d: Dictionary) -> void:
	var k: float = clampf(float(d["age"]) / float(d["life"]), 0.0, 1.0)
	var pop: float = 1.0 if Ui.reduce_motion() else 1.0 + 0.5 * maxf(0.0, 1.0 - k * 6.0)
	var a: float = 1.0 if k < 0.6 else 1.0 - (k - 0.6) / 0.4
	var at: Vector2 = d["at"]
	var r: float = float(d["size"]) * pop
	var col: Color = d["color"]
	draw_circle(at, r, Color(Ui.BG, 0.75 * a))
	draw_arc(at, r, 0.0, TAU, 40, Color(col.lightened(0.3), a), 7.0, true)
	var slash: Vector2 = Vector2.from_angle(-PI * 0.25) * r * 0.7
	draw_line(at - slash, at + slash, Color(col.lightened(0.3), a), 7.0, true)


func _draw_aura(au: Dictionary) -> void:
	var at: Vector2 = au["at"]
	var col: Color = au["color"]
	var strength: int = int(au["strength"])
	var flash: float = float(au["flash"])
	var bright: float = clampf(0.3 + 0.1 * strength, 0.3, 0.8)
	var wobble: float = 0.0 if Ui.reduce_motion() else sin(_time * 6.0) * 0.03
	var r: float = float(au["radius"]) * (1.0 + wobble + flash * 0.08)
	for i: int in 2:
		draw_arc(at, r + 14.0 * i, 0.0, TAU, 56, Color(col.lerp(Color.WHITE, flash * 0.5), (bright - 0.18 * i)), 6.0 - 2.0 * i, true)
