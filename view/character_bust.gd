class_name CharacterBust
extends Control
## A duelist: a painted portrait when the look has one, otherwise drawn from simple shapes: shoulders, head, face, headgear, two floating
## hands and a prop. Shapes are written in a unit square (-1..1, y down) and mapped to
## pixels by hand, like CardArt. Poses are short tweens on a few numbers (body shift,
## zoom, tilt, hands, prop angle), so any look can do any pose.

enum Mood { NORMAL, FOCUS, HURT, HAPPY, DOWN }

const BLINK_EVERY: Vector2 = Vector2(2.4, 5.0)
const BREATH_HZ: float = 0.35
const HAND_R: float = 0.11
const REST_L: Vector2 = Vector2(-0.52, 0.5)
const REST_R: Vector2 = Vector2(0.52, 0.5)
## The figure is drawn a little smaller than the frame so hands and props stay inside.
const FIT: float = 0.88
const OUTLINE: float = 0.028
const PROP_SCALE: float = 1.3

var look: CharacterLook = CharacterLook.new()
## Screen direction of the opponent; lunges and flinches follow it.
var toward: Vector2 = Vector2(0, 1)
## Draws the rounded frame behind the bust.
var framed: bool = true

## Idle motion; off for small thumbnails and with reduce motion.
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
var mood: Mood = Mood.NORMAL:
	set(v):
		mood = v
		queue_redraw()

# Pose numbers, tweened by the pose methods. All in unit space.
var shift: Vector2 = Vector2.ZERO:
	set(v):
		shift = v
		queue_redraw()
var zoom: float = 1.0:
	set(v):
		zoom = v
		queue_redraw()
var tilt: float = 0.0:
	set(v):
		tilt = v
		queue_redraw()
var hand_l: Vector2 = Vector2.ZERO:
	set(v):
		hand_l = v
		queue_redraw()
var hand_r: Vector2 = Vector2.ZERO:
	set(v):
		hand_r = v
		queue_redraw()
var prop_turn: float = 0.0:
	set(v):
		prop_turn = v
		queue_redraw()
## 0..1: shakes the bust and flushes it red.
var hurt: float = 0.0:
	set(v):
		hurt = v
		queue_redraw()
## 0..1: washes the bust white for a hit flash.
var flash: float = 0.0:
	set(v):
		flash = v
		queue_redraw()
## 0..1: a ring of light around the bust in the look's accent colour.
var glow: float = 0.0:
	set(v):
		glow = v
		queue_redraw()

var _face_art: PaintedFace
var _c: Vector2
var _k: float
var _xf: Transform2D = Transform2D.IDENTITY
var _frame: StyleBoxFlat = Ui.box(Color.BLACK, 34)
var _time: float = 0.0
var _blink: float = 0.0
var _next_blink: float = 1.5
var _pose: Tween
var _flash_tween: Tween
var _ink: Color
var _skin: Color
var _dark: Color
var _cloth: Color


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(170, 170)
	clip_contents = true
	_frame.set_border_width_all(4)


func set_look(l: CharacterLook) -> void:
	look = l
	if look.portrait != null and _face_art == null:
		_face_art = PaintedFace.new()
		_face_art.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(_face_art)
	if _face_art != null:
		_face_art.visible = look.portrait != null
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


# --- Poses --------------------------------------------------------------------------
# Each pose returns to rest on its own, except win() and lose(), which hold.

## Total length of a pose in seconds, so callers can line effects up with it.
const ATTACK_TIME: float = 0.42
const HIT_TIME: float = 0.4


func _start(t_mood: Mood) -> Tween:
	if _pose != null:
		_pose.kill()
	mood = t_mood
	_pose = create_tween()
	return _pose


func _settle(t: Tween, after: float, end_mood: Mood = Mood.NORMAL) -> void:
	# chain() starts a new step, so the settle runs after the pose rather than over it.
	t.set_parallel(true)
	t.chain()
	t.tween_property(self, "shift", Vector2.ZERO, after).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "zoom", 1.0, after).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "tilt", 0.0, after)
	t.tween_property(self, "hand_l", Vector2.ZERO, after)
	t.tween_property(self, "hand_r", Vector2.ZERO, after)
	t.tween_property(self, "prop_turn", 0.0, after)
	t.tween_property(self, "glow", 0.0, after)
	t.set_parallel(false)
	t.tween_callback(func() -> void: mood = end_mood)


## Pulls back, then lunges at the opponent with the prop hand.
func attack() -> void:
	if defeated:
		return
	var t: Tween = _start(Mood.FOCUS)
	if Ui.reduce_motion():
		t.tween_interval(ATTACK_TIME)
		t.tween_callback(func() -> void: mood = Mood.NORMAL)
		return
	var side: float = _prop_side()
	t.set_parallel(true)
	t.tween_property(self, "shift", -toward * 0.06, 0.12).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "hand_r" if side > 0.0 else "hand_l", Vector2(0.12 * side, -0.22), 0.12)
	t.tween_property(self, "prop_turn", -0.5 * side, 0.12)
	t.chain()
	t.tween_property(self, "shift", toward * 0.1, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(self, "zoom", 1.1, 0.09).set_ease(Tween.EASE_IN)
	t.tween_property(self, "hand_r" if side > 0.0 else "hand_l", Vector2(-0.38 * side, 0.02), 0.09).set_ease(Tween.EASE_IN)
	t.tween_property(self, "prop_turn", 0.9 * side, 0.09)
	t.set_parallel(false)
	_settle(t, 0.21)


## Flinches away from the opponent. Strength 0..1 scales the jolt.
func hit(strength: float = 0.5) -> void:
	var s: float = clampf(strength, 0.0, 1.0)
	var t: Tween = _start(Mood.DOWN if defeated else Mood.HURT)
	t.tween_property(self, "hurt", 1.0, 0.04)
	t.tween_property(self, "hurt", 0.0, 0.32)
	if Ui.reduce_motion() or defeated:
		return
	var p: Tween = create_tween().set_parallel(true)
	p.tween_property(self, "shift", -toward * (0.05 + 0.08 * s), 0.05)
	p.tween_property(self, "tilt", (0.08 + 0.12 * s) * (1.0 if randf() < 0.5 else -1.0), 0.05)
	p.tween_property(self, "hand_l", Vector2(0.1, -0.12 - 0.1 * s), 0.06)
	p.tween_property(self, "hand_r", Vector2(-0.1, -0.12 - 0.1 * s), 0.06)
	p.tween_property(self, "zoom", 1.0 - 0.05 * s, 0.05)
	p.set_parallel(false)
	p.tween_interval(0.08 + 0.1 * s)
	_settle(p, 0.25)
	_pose = p


## A landed hit: an optional white flash, a freeze for `hold` seconds (hit-stop), then
## the flinch. The caller decides whether a flash is allowed (see FxPlan.FlashGate).
func impact(strength: float, hold: float, with_flash: bool, flash_amount: float = 0.85) -> void:
	if with_flash and not Ui.reduce_motion():
		if _flash_tween != null:
			_flash_tween.kill()
		flash = flash_amount
		_flash_tween = create_tween()
		_flash_tween.tween_interval(maxf(0.04, hold))
		_flash_tween.tween_property(self, "flash", 0.0, 0.12)
	if hold <= 0.0 or Ui.reduce_motion() or defeated:
		hit(strength)
		return
	var t: Tween = _start(Mood.HURT)
	hurt = 0.7
	shift = -toward * 0.025
	t.tween_interval(hold)
	t.tween_callback(hit.bind(strength))


## Raises the shield or the guard hand toward the opponent.
func block() -> void:
	if defeated:
		return
	var t: Tween = _start(Mood.FOCUS)
	if Ui.reduce_motion():
		t.tween_interval(0.35)
		t.tween_callback(func() -> void: mood = Mood.NORMAL)
		return
	var side: float = -_prop_side() if _shield() else _prop_side()
	t.set_parallel(true)
	t.tween_property(self, "hand_l" if side < 0.0 else "hand_r", Vector2(0.32 * -side, -0.34), 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "zoom", 1.04, 0.1)
	t.tween_property(self, "shift", -toward * 0.02, 0.1)
	t.set_parallel(false)
	t.tween_interval(0.2)
	_settle(t, 0.22)


## A finger to the lips, leaning in a little: for Hush.
func hush() -> void:
	if defeated:
		return
	var t: Tween = _start(Mood.FOCUS)
	if Ui.reduce_motion():
		t.tween_interval(0.35)
		t.tween_callback(func() -> void: mood = Mood.NORMAL)
		return
	# The free hand goes up to the mouth; the prop stays where it is.
	var left: bool = _prop_side() > 0.0
	t.set_parallel(true)
	t.tween_property(self, "hand_l" if left else "hand_r", Vector2(0.54 if left else -0.54, -0.36), 0.12).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "tilt", 0.07 if left else -0.07, 0.12)
	t.tween_property(self, "zoom", 1.04, 0.12)
	t.set_parallel(false)
	t.tween_interval(0.24)
	_settle(t, 0.26)


## Slides in from off to one side (dir -1 left, +1 right) over `time` seconds.
func slide_in(dir: float, time: float) -> void:
	var t: Tween = _start(Mood.FOCUS)
	if Ui.reduce_motion():
		t.tween_interval(time)
		t.tween_callback(func() -> void: mood = Mood.NORMAL)
		return
	shift = Vector2(1.3 * dir, 0.0)
	t.tween_property(self, "shift", Vector2.ZERO, time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_callback(func() -> void: mood = Mood.NORMAL)


## Hands up and a glow: for Charge and other self-spells.
func cast(tint: Color = Color.TRANSPARENT) -> void:
	if defeated:
		return
	if tint.a > 0.0:
		look.accent = tint
	var t: Tween = _start(Mood.FOCUS)
	t.set_parallel(true)
	t.tween_property(self, "glow", 1.0, 0.14)
	if not Ui.reduce_motion():
		t.tween_property(self, "hand_l", Vector2(0.18, -0.3), 0.14).set_ease(Tween.EASE_OUT)
		t.tween_property(self, "hand_r", Vector2(-0.18, -0.3), 0.14).set_ease(Tween.EASE_OUT)
		t.tween_property(self, "shift", Vector2(0, -0.03), 0.14)
	t.set_parallel(false)
	t.tween_interval(0.16)
	_settle(t, 0.28)


## Eyes close, shoulders drop, a soft glow.
func heal(tint: Color = Ui.GOOD) -> void:
	if defeated:
		return
	look.accent = tint
	var t: Tween = _start(Mood.HAPPY)
	t.set_parallel(true)
	t.tween_property(self, "glow", 0.8, 0.18)
	if not Ui.reduce_motion():
		t.tween_property(self, "shift", Vector2(0, 0.03), 0.2).set_trans(Tween.TRANS_SINE)
		t.tween_property(self, "hand_l", Vector2(0.06, 0.06), 0.2)
		t.tween_property(self, "hand_r", Vector2(-0.06, 0.06), 0.2)
	t.set_parallel(false)
	t.tween_interval(0.2)
	_settle(t, 0.3)


## Jumps and throws the hands up, then holds a happy pose.
func win() -> void:
	defeated = false
	var t: Tween = _start(Mood.HAPPY)
	look.accent = Ui.GOLD
	if Ui.reduce_motion():
		glow = 0.6
		return
	t.set_parallel(true)
	t.tween_property(self, "shift", Vector2(0, -0.12), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "hand_l", Vector2(-0.04, -0.62), 0.16).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "hand_r", Vector2(0.04, -0.62), 0.16).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "prop_turn", -0.35 * _prop_side(), 0.16)
	t.tween_property(self, "glow", 0.8, 0.2)
	t.set_parallel(false)
	t.tween_property(self, "shift", Vector2(0, 0.0), 0.2).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "shift", Vector2(0, -0.06), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "shift", Vector2(0, 0.0), 0.16).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "glow", 0.35, 0.5)


## Slumps and greys out, then holds.
func lose() -> void:
	var t: Tween = _start(Mood.DOWN)
	if Ui.reduce_motion():
		defeated = true
		return
	t.set_parallel(true)
	t.tween_property(self, "shift", Vector2(0, 0.1), 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(self, "tilt", 0.14 * _prop_side(), 0.45)
	t.tween_property(self, "hand_l", Vector2(0.02, 0.16), 0.4)
	t.tween_property(self, "hand_r", Vector2(-0.02, 0.16), 0.4)
	t.tween_property(self, "prop_turn", 0.8 * _prop_side(), 0.45)
	t.set_parallel(false)
	t.tween_callback(func() -> void: defeated = true)


## Back to rest at once, keeping defeated as it is.
func reset_pose() -> void:
	if _pose != null:
		_pose.kill()
		_pose = null
	shift = Vector2.ZERO
	zoom = 1.0
	tilt = 0.0
	hand_l = Vector2.ZERO
	hand_r = Vector2.ZERO
	prop_turn = 0.0
	hurt = 0.0
	glow = 0.0
	if _flash_tween != null:
		_flash_tween.kill()
	flash = 0.0
	mood = Mood.DOWN if defeated else Mood.NORMAL


## +1 when the prop sits in the right hand, -1 for the left.
func _prop_side() -> float:
	return -1.0 if _shield() else 1.0


func _shield() -> bool:
	return look.prop in [CharacterLook.Prop.LEAF_SHIELD, CharacterLook.Prop.TOWER_SHIELD, CharacterLook.Prop.BUCKLER]


# --- Drawing ------------------------------------------------------------------------

func _draw() -> void:
	_k = minf(size.x, size.y) * 0.5
	_c = size * 0.5
	var base: Color = look.color
	if defeated or dimmed:
		var grey: float = base.get_luminance()
		base = base.lerp(Color(grey, grey, grey), 0.75 if defeated else 0.85).darkened(0.25 if defeated else 0.45)
	_skin = base.lerp(Ui.BAD, hurt * 0.6).lerp(Color.WHITE, flash)
	_dark = base.darkened(0.55).lerp(Color.WHITE, flash * 0.8)
	_cloth = _dark.lightened(0.18)
	_ink = base.darkened(0.82)
	if framed:
		_frame.bg_color = base.darkened(0.72)
		_frame.border_color = Color(base, 0.7)
		draw_style_box(_frame, Rect2(Vector2.ZERO, size))
	var jolt: Vector2 = Vector2(sin(hurt * 40.0), cos(hurt * 31.0)) * hurt * 0.05
	var breath: float = sin(_time * TAU * BREATH_HZ) * 0.018
	var slump: float = 0.1 if defeated and shift == Vector2.ZERO else 0.0
	if look.portrait != null:
		_face_art.show_pose(self, shift + jolt + Vector2(0, breath * 0.5 + slump * 0.5), base)
		return
	var fit: float = zoom * FIT
	var root: Transform2D = Transform2D(0.0, Vector2(fit, fit), 0.0, shift + jolt + Vector2(0, breath + slump - 0.02))
	if glow > 0.0:
		_xf = root
		for i: int in 3:
			_ring(Vector2(0, -0.05), 0.5 + 0.1 * i + glow * 0.06, Color(look.accent, glow * (0.55 - 0.15 * i)), 0.05 - 0.012 * i)
	# Head and shoulders turn together around the neck.
	var neck: Vector2 = Vector2(0, 0.35)
	_xf = root * Transform2D(tilt, neck) * Transform2D(0.0, -neck)
	_gear_back()
	_body()
	_head()
	_face()
	_gear_front()
	_xf = root
	var bob: float = sin(_time * TAU * BREATH_HZ + 1.3) * 0.02
	var side: float = _prop_side()
	var pl: Vector2 = REST_L + hand_l + Vector2(0, bob)
	var pr: Vector2 = REST_R + hand_r + Vector2(0, -bob)
	var prop_at: Vector2 = pr if side > 0.0 else pl
	var free_at: Vector2 = pl if side > 0.0 else pr
	_hand(free_at)
	if look.prop == CharacterLook.Prop.TWIN_BLADES:
		_blade(free_at, -0.35 - prop_turn * 0.5, true)
	_prop(prop_at, side)


func _map(p: Vector2) -> Vector2:
	return _c + (_xf * p) * _k


func _poly(points: PackedVector2Array, col: Color, outline: bool = true) -> void:
	var px: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in points:
		px.append(_map(p))
	draw_colored_polygon(px, col)
	px.append(px[0])
	if outline:
		draw_polyline(px, _ink, OUTLINE * _k, true)
	else:
		draw_polyline(px, col, 1.5, true)


func _oval_points(centre: Vector2, radii: Vector2, from: float = 0.0, to: float = TAU, steps: int = 28) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in steps + 1:
		var a: float = lerpf(from, to, float(i) / float(steps))
		pts.append(centre + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	if to - from < TAU:
		pts.append(centre)
	else:
		pts.remove_at(pts.size() - 1)
	return pts


func _oval(centre: Vector2, radii: Vector2, col: Color, outline: bool = true, from: float = 0.0, to: float = TAU) -> void:
	_poly(_oval_points(centre, radii, from, to), col, outline)


func _line(a: Vector2, b: Vector2, col: Color, width: float) -> void:
	draw_line(_map(a), _map(b), col, width * _k * zoom * FIT, true)


func _arc(centre: Vector2, r: float, from: float, to: float, col: Color, width: float) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	var steps: int = maxi(6, int(absf(to - from) / TAU * 48.0))
	for i: int in steps + 1:
		var a: float = lerpf(from, to, float(i) / float(steps))
		pts.append(_map(centre + Vector2(cos(a), sin(a)) * r))
	draw_polyline(pts, col, width * _k * zoom * FIT, true)


func _ring(centre: Vector2, r: float, col: Color, width: float) -> void:
	_arc(centre, r, 0.0, TAU, col, width)


# --- Body and head ------------------------------------------------------------------

func _body() -> void:
	match look.body:
		CharacterLook.Body.ARMOUR:
			_oval(Vector2(0, 0.98), Vector2(0.86, 0.52), _cloth.lightened(0.1), true, PI, TAU)
			var plate: Color = Ui.MUTED.lerp(_cloth, 0.45)
			_oval(Vector2(-0.5, 0.64), Vector2(0.22, 0.13), plate)
			_oval(Vector2(0.5, 0.64), Vector2(0.22, 0.13), plate)
		CharacterLook.Body.CLOAK:
			_poly(PackedVector2Array([Vector2(-0.28, 0.3), Vector2(0.28, 0.3), Vector2(0.78, 1.05), Vector2(-0.78, 1.05)]), _dark)
			_poly(PackedVector2Array([Vector2(-0.12, 0.34), Vector2(0.12, 0.34), Vector2(0, 0.58)]), _skin.darkened(0.25))
		CharacterLook.Body.COAT:
			_oval(Vector2(0, 0.98), Vector2(0.74, 0.5), _cloth, true, PI, TAU)
			_poly(PackedVector2Array([Vector2(-0.1, 0.5), Vector2(0.1, 0.5), Vector2(0.03, 1.0), Vector2(-0.03, 1.0)]), _ink)
		CharacterLook.Body.NARROW:
			_oval(Vector2(0, 0.98), Vector2(0.6, 0.5), _cloth, true, PI, TAU)
		_:
			_oval(Vector2(0, 0.98), Vector2(0.72, 0.5), _cloth.lightened(0.05), true, PI, TAU)
			_line(Vector2(-0.18, 0.55), Vector2(0, 0.72), _dark.darkened(0.3), 0.03)
			_line(Vector2(0.18, 0.55), Vector2(0, 0.72), _dark.darkened(0.3), 0.03)


func _head() -> void:
	match look.gear:
		CharacterLook.Gear.BOX_HELM:
			_poly(PackedVector2Array([Vector2(-0.4, -0.48), Vector2(0.4, -0.48), Vector2(0.36, 0.38), Vector2(-0.36, 0.38)]), _skin.darkened(0.15))
			_poly(PackedVector2Array([Vector2(-0.4, -0.48), Vector2(0.4, -0.48), Vector2(0.4, -0.34), Vector2(-0.4, -0.34)]), _skin.lightened(0.15))
		CharacterLook.Gear.FLAME_HEAD:
			_flame(Vector2(0, -0.02), 0.34, 0.62, _skin, _skin.lightened(0.4))
		CharacterLook.Gear.PLAIN_MASK:
			_oval(Vector2(0, -0.04), Vector2(0.32, 0.38), Color(0.95, 0.94, 0.9).lerp(_skin, 0.15 + hurt * 0.4))
		CharacterLook.Gear.PLUMED_VISOR:
			_oval(Vector2(0, -0.08), Vector2(0.38, 0.44), _skin.darkened(0.1))
		_:
			_oval(Vector2(0, -0.02), Vector2(0.32, 0.37), _skin)


## Eyes (and mouth where the face shows), shaped by the mood and the blink.
func _face() -> void:
	var down: bool = defeated or mood == Mood.DOWN
	var shine: Color = look.accent.lightened(0.3)
	match look.eyes:
		CharacterLook.Eyes.VISOR:
			_poly(PackedVector2Array([Vector2(-0.38, -0.1), Vector2(0.38, -0.1), Vector2(0.38, 0.05), Vector2(-0.38, 0.05)]), Ui.BG)
			_eye_glyphs(Vector2(0, -0.025), 0.16, 0.035, _skin.lightened(0.5))
			_line(Vector2(0, 0.08), Vector2(0, 0.32), _dark, 0.05)
		CharacterLook.Eyes.SLIT:
			_eye_glyphs(Vector2(0, -0.06), 0.14, 0.05, Color.WHITE, true)
			_mouth(Vector2(0, 0.17), 0.07)
		CharacterLook.Eyes.CALM:
			_eye_glyphs(Vector2(0, -0.05), 0.14, 0.06, _dark, false, true)
			_oval(Vector2(0, 0.3), Vector2(0.24, 0.2), _skin.lightened(0.35), true, 0.0, PI)
			_mouth(Vector2(0, 0.15), 0.06)
		CharacterLook.Eyes.VEILED:
			_eye_glyphs(Vector2(0, -0.1), 0.13, 0.05, Ui.BG)
		CharacterLook.Eyes.GLOW:
			if look.gear == CharacterLook.Gear.BOX_HELM:
				_poly(PackedVector2Array([Vector2(-0.3, -0.18), Vector2(0.3, -0.18), Vector2(0.3, -0.06), Vector2(-0.3, -0.06)]), Ui.BG)
				for x: float in [-0.16, 0.0, 0.16]:
					_line(Vector2(x, 0.04), Vector2(x, 0.3), _dark, 0.035)
				_eye_glyphs(Vector2(0, -0.12), 0.15, 0.03, Ui.BAD.lerp(Ui.GOLD, 0.5) if not down else _dark)
			elif look.gear == CharacterLook.Gear.DEEP_HOOD:
				_eye_glyphs(Vector2(0, -0.02), 0.12, 0.05, shine if not down else _dark)
			else:
				_eye_glyphs(Vector2(0, 0.0), 0.12, 0.06, Ui.BG)
				_mouth(Vector2(0, 0.15), 0.06)
		CharacterLook.Eyes.BAND:
			_poly(PackedVector2Array([Vector2(-0.3, -0.07), Vector2(0.3, -0.07), Vector2(0.3, 0.0), Vector2(-0.3, 0.0)]), Color.WHITE.lerp(_skin, 0.1))
			_eye_glyphs(Vector2(0, -0.035), 0.001, 0.045, Ui.BG)
		CharacterLook.Eyes.MASK:
			_ring(Vector2(0, -0.04), 0.2, Color(look.color, 0.9), 0.035)
			_eye_glyphs(Vector2(0, -0.08), 0.12, 0.045, Ui.BG)
		_:
			var white: bool = look.gear in [CharacterLook.Gear.POINTED_CAP, CharacterLook.Gear.FEATHER_CAP, CharacterLook.Gear.GOGGLES, CharacterLook.Gear.OPEN_HELM]
			_eye_glyphs(Vector2(0, -0.04), 0.13, 0.075, Ui.BG)
			if white and mood == Mood.NORMAL and not down:
				_eye_glyphs(Vector2(-0.02, -0.07), 0.11, 0.025, Color.WHITE)
			_mouth(Vector2(0, 0.17), 0.08)


## Draws a pair of eyes gap apart around centre. The mood picks the shape: dots,
## squeezed > <, happy arcs, or closed arcs when down.
func _eye_glyphs(centre: Vector2, gap: float, r: float, col: Color, slanted: bool = false, closed: bool = false) -> void:
	var down: bool = defeated or mood == Mood.DOWN
	for s: float in [-1.0, 1.0]:
		var c: Vector2 = centre + Vector2(gap * s, 0)
		if mood == Mood.HURT and not down:
			_line(c + Vector2(-r * s, -r), c + Vector2(r * s, 0), col, r * 0.7)
			_line(c + Vector2(r * s, 0), c + Vector2(-r * s, r), col, r * 0.7)
		elif mood == Mood.HAPPY and not down:
			_arc(c + Vector2(0, r * 0.4), r, PI * 1.1, PI * 1.9, col, r * 0.6)
		elif down or closed:
			_arc(c - Vector2(0, r * 0.6), r, PI * 0.15, PI * 0.85, col, r * 0.55)
		elif slanted:
			_line(c + Vector2(gap * 0.5 * s, -0.01 - (0.02 if mood == Mood.FOCUS else 0.0)), c + Vector2(-gap * 0.4 * s, 0.015), col, r * 0.7)
		else:
			var squash: float = (1.0 - _blink * 0.85) * (0.5 if mood == Mood.FOCUS else 1.1)
			_oval(c, Vector2(r, r * squash), col, false)


func _mouth(at: Vector2, w: float) -> void:
	var down: bool = defeated or mood == Mood.DOWN
	if mood == Mood.HURT and not down:
		_oval(at + Vector2(0, 0.01), Vector2(w * 0.5, w * 0.6), _dark)
	elif mood == Mood.HAPPY and not down:
		_oval(at, Vector2(w, w * 0.8), _dark, false, 0.0, PI)
	elif down:
		_arc(at + Vector2(0, w * 0.9), w, PI * 1.2, PI * 1.8, _dark, 0.025)
	elif mood == Mood.FOCUS:
		_line(at + Vector2(-w * 0.7, 0), at + Vector2(w * 0.7, 0), _dark, 0.025)
	else:
		_oval(at, Vector2(w, w * 0.55), _dark, false, 0.0, PI)


# --- Headgear -----------------------------------------------------------------------

func _gear_back() -> void:
	match look.gear:
		CharacterLook.Gear.RING_HALO:
			for i: int in 3:
				_ring(Vector2(0, -0.08), 0.5 + 0.12 * i, Color(_skin, 0.5 - 0.14 * i), 0.02)
		CharacterLook.Gear.HOOD_VEIL:
			_oval(Vector2(0, -0.05), Vector2(0.46, 0.55), _dark.lightened(0.12))
		CharacterLook.Gear.DEEP_HOOD:
			_poly(PackedVector2Array([Vector2(0, -0.72), Vector2(0.46, -0.3), Vector2(0.5, 0.36), Vector2(-0.5, 0.36), Vector2(-0.46, -0.3)]), _dark.lightened(0.1))
		CharacterLook.Gear.FLAME_CROWN:
			var flame: Color = Ui.GOLD.lerp(_skin, 0.4)
			for i: int in 5:
				var x: float = lerpf(-0.3, 0.3, float(i) / 4.0)
				var tall: float = 0.72 if i == 2 else (0.62 if i % 2 == 1 else 0.52)
				tall += sin(_time * 6.0 + i) * 0.03
				_poly(PackedVector2Array([Vector2(x - 0.09, -0.3), Vector2(x, -tall), Vector2(x + 0.09, -0.3)]), flame)
		CharacterLook.Gear.PLUMED_VISOR:
			_poly(PackedVector2Array([Vector2(0.05, -0.5), Vector2(0.18, -0.92), Vector2(0.3, -0.85), Vector2(0.22, -0.45)]), Ui.BAD.lerp(_skin, 0.4))
		CharacterLook.Gear.TOPKNOT:
			_oval(Vector2(0, -0.48), Vector2(0.14, 0.12), _dark.lightened(0.2))
		CharacterLook.Gear.FEATHER_CAP:
			_poly(PackedVector2Array([Vector2(0.12, -0.36), Vector2(0.5, -0.86), Vector2(0.56, -0.8), Vector2(0.24, -0.3)]), Ui.GOLD.lerp(_skin, 0.3))


func _gear_front() -> void:
	match look.gear:
		CharacterLook.Gear.POINTED_CAP:
			_poly(PackedVector2Array([Vector2(0, -0.92), Vector2(0.42, -0.2), Vector2(-0.42, -0.2)]), _dark.lightened(0.1))
			_poly(PackedVector2Array([Vector2(-0.44, -0.24), Vector2(0.44, -0.24), Vector2(0.4, -0.14), Vector2(-0.4, -0.14)]), _dark.lightened(0.3))
		CharacterLook.Gear.MASK_BAND:
			_poly(PackedVector2Array([Vector2(-0.34, -0.16), Vector2(0.34, -0.16), Vector2(0.3, 0.02), Vector2(-0.3, 0.02)]), _dark)
			_eye_glyphs(Vector2(0, -0.065), 0.14, 0.04, Color.WHITE, true)
			_oval(Vector2(0.32, -0.06), Vector2(0.16, 0.05), _dark)
		CharacterLook.Gear.HOOD_VEIL:
			_poly(PackedVector2Array([Vector2(-0.33, 0.02), Vector2(0.33, 0.02), Vector2(0.24, 0.42), Vector2(0, 0.5), Vector2(-0.24, 0.42)]), _dark.lightened(0.3))
		CharacterLook.Gear.FLAME_CROWN:
			_poly(PackedVector2Array([Vector2(-0.33, -0.36), Vector2(0.33, -0.36), Vector2(0.33, -0.26), Vector2(-0.33, -0.26)]), Ui.GOLD)
		CharacterLook.Gear.DEEP_HOOD:
			_poly(PackedVector2Array([Vector2(0, -0.6), Vector2(0.36, -0.22), Vector2(0.34, 0.3), Vector2(0.22, 0.3), Vector2(0.24, -0.16), Vector2(0, -0.38), Vector2(-0.24, -0.16), Vector2(-0.22, 0.3), Vector2(-0.34, 0.3), Vector2(-0.36, -0.22)]), _dark.lightened(0.22))
		CharacterLook.Gear.GOGGLES:
			_poly(PackedVector2Array([Vector2(-0.34, -0.33), Vector2(0.34, -0.33), Vector2(0.33, -0.25), Vector2(-0.33, -0.25)]), _dark)
			for s: float in [-1.0, 1.0]:
				_oval(Vector2(0.13 * s, -0.3), Vector2(0.11, 0.09), Ui.GOLD.lerp(_dark, 0.35))
				_oval(Vector2(0.13 * s, -0.3), Vector2(0.065, 0.05), look.accent.lightened(0.2), false)
		CharacterLook.Gear.FEATHER_CAP:
			_oval(Vector2(0, -0.27), Vector2(0.38, 0.2), _dark.lightened(0.15), true, PI, TAU)
			_poly(PackedVector2Array([Vector2(-0.42, -0.28), Vector2(0.42, -0.28), Vector2(0.38, -0.2), Vector2(-0.38, -0.2)]), _dark.lightened(0.35))
		CharacterLook.Gear.OPEN_HELM:
			_oval(Vector2(0, -0.12), Vector2(0.4, 0.38), Ui.MUTED.lerp(_skin, 0.25), true, PI * 0.98, TAU * 1.01)
			_poly(PackedVector2Array([Vector2(-0.4, -0.16), Vector2(-0.3, -0.16), Vector2(-0.3, 0.26), Vector2(-0.4, 0.2)]), Ui.MUTED.lerp(_skin, 0.25))
			_poly(PackedVector2Array([Vector2(0.4, -0.16), Vector2(0.3, -0.16), Vector2(0.3, 0.26), Vector2(0.4, 0.2)]), Ui.MUTED.lerp(_skin, 0.25))
			_poly(PackedVector2Array([Vector2(-0.03, -0.5), Vector2(0.03, -0.5), Vector2(0.03, -0.18), Vector2(-0.03, -0.18)]), _dark)
		CharacterLook.Gear.FLAME_HEAD:
			pass


func _flame(centre: Vector2, w: float, h: float, col: Color, core: Color) -> void:
	var lick: float = sin(_time * 7.0) * 0.04
	var pts: PackedVector2Array = PackedVector2Array([
		centre + Vector2(0, -h - 0.06 + lick), centre + Vector2(w * 0.45, -h * 0.45), centre + Vector2(w * 0.7, -h * 0.75 - lick),
		centre + Vector2(w, -0.05), centre + Vector2(w * 0.8, w * 0.75), centre + Vector2(0, w * 1.08),
		centre + Vector2(-w * 0.8, w * 0.75), centre + Vector2(-w, -0.05), centre + Vector2(-w * 0.7, -h * 0.7 + lick),
		centre + Vector2(-w * 0.4, -h * 0.4),
	])
	_poly(pts, col)
	_oval(centre + Vector2(0, w * 0.35), Vector2(w * 0.55, w * 0.6), core, false)


# --- Hands and props ----------------------------------------------------------------

func _hand(at: Vector2) -> void:
	_oval(at, Vector2(HAND_R, HAND_R * 0.92), _skin.lightened(0.08))


## Draws the prop held in the hand at `at`, then the hand over its grip.
func _prop(at: Vector2, side: float) -> void:
	var turn: float = prop_turn
	match look.prop:
		CharacterLook.Prop.WOODEN_SWORD:
			_blade(at, 0.35 * side + turn, false, Color("#c9965a"))
			_hand(at)
		CharacterLook.Prop.TWIN_BLADES:
			_blade(at, 0.35 + turn, true)
			_hand(at)
		CharacterLook.Prop.HOURGLASS:
			_hand(at)
			_hourglass(at + Vector2(0, -0.17), turn)
		CharacterLook.Prop.RAISED_FINGER:
			_held(at, turn, func() -> void:
				_poly(PackedVector2Array([Vector2(-0.035, 0), Vector2(0.035, 0), Vector2(0.035, -0.19), Vector2(0, -0.22), Vector2(-0.035, -0.19)]), _skin.lightened(0.08)))
			_hand(at)
		CharacterLook.Prop.FIREBALL:
			_hand(at)
			var f: Color = Ui.GOLD.lerp(Ui.BAD, 0.35)
			_xf_flame(at + Vector2(0, -0.16), f)
		CharacterLook.Prop.RING_ORB:
			_hand(at)
			_oval(at + Vector2(0, -0.17), Vector2(0.08, 0.08), Color.WHITE.lerp(_skin, 0.3))
			_ring(at + Vector2(0, -0.17), 0.13 + sin(_time * 3.0) * 0.01, Color(_skin, 0.7), 0.018)
		CharacterLook.Prop.RING_STAFF:
			_held(at, -0.1 * side + turn, func() -> void:
				_poly(PackedVector2Array([Vector2(-0.025, 0.3), Vector2(0.025, 0.3), Vector2(0.025, -0.62), Vector2(-0.025, -0.62)]), Color("#b08350"))
				_ring(Vector2(0, -0.72), 0.1, look.accent, 0.03))
			_hand(at)
		CharacterLook.Prop.TUNING_FORK:
			_held(at, 0.25 * side + turn, func() -> void:
				var metal: Color = Ui.MUTED.lerp(Color.WHITE, 0.3)
				_poly(PackedVector2Array([Vector2(-0.025, 0.1), Vector2(0.025, 0.1), Vector2(0.025, -0.2), Vector2(-0.025, -0.2)]), metal)
				_poly(PackedVector2Array([Vector2(-0.11, -0.2), Vector2(0.11, -0.2), Vector2(0.11, -0.52), Vector2(0.06, -0.52), Vector2(0.06, -0.25), Vector2(-0.06, -0.25), Vector2(-0.06, -0.52), Vector2(-0.11, -0.52)]), metal))
			_hand(at)
		CharacterLook.Prop.HAND_BELL:
			_held(at, 0.3 * side + turn, func() -> void:
				_poly(PackedVector2Array([Vector2(-0.03, 0.0), Vector2(0.03, 0.0), Vector2(0.03, -0.12), Vector2(-0.03, -0.12)]), Color("#b08350"))
				_poly(PackedVector2Array([Vector2(-0.06, -0.12), Vector2(0.06, -0.12), Vector2(0.16, -0.36), Vector2(-0.16, -0.36)]), Ui.GOLD)
				_oval(Vector2(0, -0.39), Vector2(0.04, 0.04), Ui.GOLD.darkened(0.3)))
			_hand(at)
		CharacterLook.Prop.WISP_ORB:
			_hand(at)
			_oval(at + Vector2(0, -0.2 + sin(_time * 2.6) * 0.02), Vector2(0.09, 0.09), look.accent.lightened(0.4))
			_ring(at + Vector2(0, -0.2), 0.14, Color(look.accent, 0.5), 0.015)
		CharacterLook.Prop.FAN:
			_held(at, 0.2 * side + turn, func() -> void:
				var pts: PackedVector2Array = _oval_points(Vector2.ZERO, Vector2(0.3, 0.3), PI * 1.15, PI * 1.85, 10)
				_poly(pts, _cloth.lightened(0.35))
				for i: int in 4:
					var a: float = lerpf(PI * 1.15, PI * 1.85, float(i + 1) / 5.0)
					_line(Vector2.ZERO, Vector2(cos(a), sin(a)) * 0.3, _dark, 0.012))
			_hand(at)
		CharacterLook.Prop.LEAF_SHIELD, CharacterLook.Prop.TOWER_SHIELD, CharacterLook.Prop.BUCKLER:
			_hand(at)
			_shield_at(at, turn)
		_:
			_hand(at)


## Runs draw with the transform moved to the hand and turned by angle.
func _held(at: Vector2, angle: float, draw_fn: Callable) -> void:
	var keep: Transform2D = _xf
	_xf = _xf * Transform2D(angle, Vector2(PROP_SCALE, PROP_SCALE), 0.0, at)
	draw_fn.call()
	_xf = keep


func _blade(at: Vector2, angle: float, steel: bool, wood: Color = Color.WHITE) -> void:
	_held(at, angle, func() -> void:
		var col: Color = Ui.MUTED.lerp(Color.WHITE, 0.35) if steel else wood
		_poly(PackedVector2Array([Vector2(-0.035, -0.06), Vector2(0.035, -0.06), Vector2(0.035, -0.58), Vector2(0, -0.66), Vector2(-0.035, -0.58)]), col)
		_poly(PackedVector2Array([Vector2(-0.11, -0.04), Vector2(0.11, -0.04), Vector2(0.11, -0.09), Vector2(-0.11, -0.09)]), _dark.lightened(0.2))
		_poly(PackedVector2Array([Vector2(-0.025, 0.1), Vector2(0.025, 0.1), Vector2(0.025, -0.04), Vector2(-0.025, -0.04)]), _dark))


func _hourglass(at: Vector2, angle: float) -> void:
	_held(at, angle * 0.5, func() -> void:
		var frame_col: Color = Color("#b08350")
		_poly(PackedVector2Array([Vector2(-0.12, -0.16), Vector2(0.12, -0.16), Vector2(0.12, -0.12), Vector2(-0.12, -0.12)]), frame_col)
		_poly(PackedVector2Array([Vector2(-0.12, 0.12), Vector2(0.12, 0.12), Vector2(0.12, 0.16), Vector2(-0.12, 0.16)]), frame_col)
		_poly(PackedVector2Array([Vector2(-0.09, -0.12), Vector2(0.09, -0.12), Vector2(0.01, 0.0), Vector2(0.09, 0.12), Vector2(-0.09, 0.12), Vector2(-0.01, 0.0)]), Color(1, 1, 1, 0.75))
		_poly(PackedVector2Array([Vector2(-0.06, 0.12), Vector2(0.06, 0.12), Vector2(0.0, 0.05)]), Ui.GOLD, false))


func _xf_flame(at: Vector2, col: Color) -> void:
	_held(at, 0.0, func() -> void:
		_flame(Vector2.ZERO, 0.1, 0.18, col, Ui.GOLD.lightened(0.5)))


func _shield_at(at: Vector2, angle: float) -> void:
	var keep: Transform2D = _xf
	_xf = _xf * Transform2D(angle * 0.3, Vector2(PROP_SCALE, PROP_SCALE), 0.0, at)
	var metal: Color = Ui.MUTED.lerp(_skin, 0.3)
	if look.prop == CharacterLook.Prop.TOWER_SHIELD:
		_poly(PackedVector2Array([Vector2(-0.18, -0.3), Vector2(0.18, -0.3), Vector2(0.18, 0.22), Vector2(0, 0.32), Vector2(-0.18, 0.22)]), metal)
		_line(Vector2(0, -0.24), Vector2(0, 0.22), _dark, 0.03)
	elif look.prop == CharacterLook.Prop.LEAF_SHIELD:
		_poly(PackedVector2Array([Vector2(0, -0.28), Vector2(0.18, -0.12), Vector2(0.15, 0.12), Vector2(0, 0.26), Vector2(-0.15, 0.12), Vector2(-0.18, -0.12)]), Ui.GOOD.lerp(_cloth, 0.45))
		_line(Vector2(0, -0.22), Vector2(0, 0.2), _dark, 0.02)
	else:
		_oval(Vector2.ZERO, Vector2(0.19, 0.19), metal)
		_oval(Vector2.ZERO, Vector2(0.07, 0.07), Ui.GOLD.lerp(_skin, 0.3))
	_xf = keep
