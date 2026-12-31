class_name CardWidget
extends Container
## One card. In the hand it can be raised by tapping; in the clash area it shows the
## card back, an empty outline or the face.

signal tapped

enum Mode { EMPTY, BACK, FACE }

const LIFT: float = 44.0
const ECHO_TINT: Color = Ui.ECHO
const RADIUS: int = 26
const ART: float = 112.0
const ART_COMPACT: float = 88.0
## Where the eyes are in a hero image, as a share of its height.
const HERO_EYES: float = 0.4

var card: CardDef
var mode: Mode = Mode.EMPTY
var compact: bool = false
## Hand cards reserve room above them so they can rise when selected.
var liftable: bool = false
var selected: bool = false:
	set(v):
		selected = v
		_restyle()
		if is_inside_tree():
			var t: Tween = create_tween()
			t.tween_property(self, "lift", LIFT if v else 0.0, 0.12).set_ease(Tween.EASE_OUT)
		else:
			lift = LIFT if v else 0.0
var lift: float = 0.0:
	set(v):
		lift = v
		queue_sort()
var glow: float = 0.0:
	set(v):
		glow = v
		if _overlay != null:
			_overlay.queue_redraw()

var _face: PanelContainer
var _style: StyleBoxFlat
var _overlay: Control
## The gap between the title and the kind, where the hero's face shows.
var _window: Control
var _down: bool = false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face = PanelContainer.new()
	_style = Ui.box(Ui.PANEL_HI, 26)
	_style.content_margin_left = 12
	_style.content_margin_right = 12
	_style.content_margin_top = 12
	_style.content_margin_bottom = 12
	_face.add_theme_stylebox_override("panel", _style)
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.visible = false
	_face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_face.draw.connect(_draw_hero)
	add_child(_face)
	_overlay = Control.new()
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)


func make_hand_card(def: CardDef) -> void:
	liftable = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	show_face(def)


func show_face(def: CardDef) -> void:
	card = def
	mode = Mode.FACE
	_build_face()
	_restyle()


func show_back() -> void:
	mode = Mode.BACK
	_update_a11y()
	_face.visible = false
	_overlay.queue_redraw()


func show_empty() -> void:
	card = null
	mode = Mode.EMPTY
	_update_a11y()
	_face.visible = false
	_overlay.queue_redraw()


func pop(amount: float = 0.12) -> void:
	if Ui.reduce_motion():
		amount *= 0.5
	pivot_offset = size * 0.5
	scale = Vector2.ONE * (1.0 + amount)
	create_tween().tween_property(self, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func flash() -> void:
	glow = 1.0
	create_tween().tween_property(self, "glow", 0.0, 0.35)
	pop(0.08)


## Turns a face-down card over to show def.
func flip_to(def: CardDef, seconds: float = 0.3) -> void:
	pivot_offset = size * 0.5
	var t: Tween = create_tween()
	t.tween_property(self, "scale:x", 0.0, seconds * 0.5).set_ease(Tween.EASE_IN)
	t.tween_callback(show_face.bind(def))
	t.tween_property(self, "scale:x", 1.0, seconds * 0.5).set_ease(Tween.EASE_OUT)


func _build_face() -> void:
	Ui.clear(_face)
	_face.visible = true
	var col: Color = KindStyle.color(card.kind)
	var box: VBoxContainer = Ui.vbox(2)
	var title: Label = Ui.tag(card.title, Ui.FONT_SMALL if not compact else 32, Ui.TEXT)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not compact:
		title.custom_minimum_size = Vector2(0, 86)
	box.add_child(title)
	var side: float = ART_COMPACT if compact else ART
	if GameArt.HEROES.has(card.kind):
		_window = Ui.gap(side)
		box.add_child(_window)
	else:
		var art: CardArt = CardArt.new()
		art.kind = card.kind
		art.custom_minimum_size = Vector2(side, side)
		art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(art)
	box.add_child(Ui.gap(6))
	var kind_text: String = CardDef.kind_name(card.kind)
	if card.level > 1:
		kind_text = Strings.CARD_KIND_LEVEL % [kind_text, card.level]
	box.add_child(Ui.tag(kind_text, 28, Ui.ECHO if card.level > 1 else col.lightened(0.2), 600))
	var powers: HBoxContainer = Ui.hbox(22)
	powers.alignment = BoxContainer.ALIGNMENT_CENTER
	powers.add_child(_power(card.play_power, Strings.NOW, Ui.TEXT))
	powers.add_child(_power(card.echo_power, Strings.ECHO, ECHO_TINT))
	box.add_child(powers)
	if card.recoil > 0:
		box.add_child(Ui.tag(Strings.RECOIL % card.recoil, 28, Ui.BAD))
	_face.add_child(box)
	_ignore_mouse(box)
	_update_a11y()


func _update_a11y() -> void:
	match mode:
		Mode.FACE:
			accessibility_name = Strings.A11Y_CARD % [card.title, CardDef.kind_name(card.kind), card.play_power, card.echo_power, card.text]
		Mode.BACK:
			accessibility_name = Strings.A11Y_HIDDEN
		_:
			accessibility_name = Strings.A11Y_NO_CARD


func _power(value: int, caption: String, col: Color) -> VBoxContainer:
	var v: VBoxContainer = Ui.vbox(-12)
	v.add_child(Ui.tag(str(value), 62 if not compact else 54, col, 650))
	v.add_child(Ui.tag(caption, 28, Color(col, 0.8), 500))
	return v


func _ignore_mouse(node: Node) -> void:
	for c: Node in node.get_children():
		if c is Control:
			(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ignore_mouse(c)


func _restyle() -> void:
	if card == null:
		return
	var col: Color = KindStyle.color(card.kind)
	_style.bg_color = KindStyle.face(card.kind).lightened(0.08 if selected else 0.0)
	_style.border_color = Ui.TEXT if selected else col
	_style.set_border_width_all(7 if selected else 4)
	_style.shadow_color = Color(col, 0.45) if selected else Color(0, 0, 0, 0)
	_style.shadow_size = 18 if selected else 0
	_face.queue_redraw()


func _face_rect() -> Rect2:
	if not liftable:
		return Rect2(Vector2.ZERO, size)
	return Rect2(Vector2(0, LIFT - lift), Vector2(size.x, size.y - LIFT))


func _get_minimum_size() -> Vector2:
	var m: Vector2 = _face.get_combined_minimum_size()
	if liftable:
		m.y += LIFT
	return m


func _notification(what: int) -> void:
	if what == NOTIFICATION_FOCUS_ENTER or what == NOTIFICATION_FOCUS_EXIT:
		_overlay.queue_redraw()
	if what == NOTIFICATION_SORT_CHILDREN:
		var r: Rect2 = _face_rect()
		fit_child_in_rect(_face, r)
		fit_child_in_rect(_overlay, r)


func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		tapped.emit()
		accept_event()
		return
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb == null or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if mb.pressed:
		_down = true
	elif _down:
		_down = false
		if Rect2(Vector2.ZERO, size).has_point(mb.position):
			tapped.emit()
	accept_event()


## The hero fills the card, dark at the top and bottom where the words go.
func _draw_hero() -> void:
	if card == null or not GameArt.HEROES.has(card.kind):
		return
	var area: Vector2 = _face.size
	var hero: Texture2D = GameArt.HEROES[card.kind]
	var part: Rect2 = ChapterBanner.cover(hero.get_size(), area)
	var eyes: float = (_window.global_position.y - _face.global_position.y) / _face.get_global_transform().get_scale().y + _window.size.y * 0.42
	part.position.y = HERO_EYES - eyes / area.y * part.size.y
	var outline: PackedVector2Array = ChapterBanner.rounded(area, RADIUS)
	var uvs: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in outline:
		uvs.append(part.position + p / area * part.size)
	_face.draw_colored_polygon(outline, Color.WHITE.darkened(0.0 if selected else 0.08), uvs, hero)
	_shade(area, 0.0, 0.34, 0.8, 0.0)
	_shade(area, 0.48, 0.68, 0.0, 0.86)
	_shade(area, 0.68, 1.0, 0.86, 0.94)
	var border: StyleBoxFlat = _style.duplicate()
	border.draw_center = false
	border.shadow_size = 0
	_face.draw_style_box(border, Rect2(Vector2.ZERO, area))


## Darkens a band of the card, from one strength at its top to another at its bottom.
func _shade(area: Vector2, top: float, bottom: float, from: float, to: float) -> void:
	var left: PackedVector2Array = PackedVector2Array()
	var right: PackedVector2Array = PackedVector2Array()
	var tones: PackedColorArray = PackedColorArray()
	for i: int in 17:
		var k: float = i / 16.0
		var y: float = lerpf(top, bottom, k) * area.y
		var over: float = maxf(0.0, RADIUS - minf(y, area.y - y))
		var inset: float = RADIUS - sqrt(maxf(0.0, RADIUS * RADIUS - over * over))
		left.append(Vector2(inset, y))
		right.append(Vector2(area.x - inset, y))
		tones.append(Color(Ui.BG, lerpf(from, to, k)))
	for i: int in 16:
		_face.draw_primitive(PackedVector2Array([left[i], right[i], right[i + 1], left[i + 1]]),
			PackedColorArray([tones[i], tones[i], tones[i + 1], tones[i + 1]]), PackedVector2Array())


func _draw_overlay() -> void:
	var r: Rect2 = Rect2(Vector2.ZERO, _overlay.size)
	match mode:
		Mode.EMPTY:
			var sb: StyleBoxFlat = Ui.box(Color(1, 1, 1, 0.03), 26)
			sb.border_color = Color(Ui.MUTED, 0.35)
			sb.set_border_width_all(4)
			_overlay.draw_style_box(sb, r)
			var font: Font = _overlay.get_theme_default_font()
			_overlay.draw_string(font, Vector2(0, r.size.y * 0.5 + 24), "?", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 72, Color(Ui.MUTED, 0.4))
		Mode.BACK:
			_draw_back(r)
	if has_focus() and liftable:
		var ring: StyleBoxFlat = Ui.box(Color(0, 0, 0, 0), 30)
		ring.draw_center = false
		ring.border_color = Ui.TEXT
		ring.set_border_width_all(4)
		ring.expand_margin_left = 6
		ring.expand_margin_right = 6
		ring.expand_margin_top = 6
		ring.expand_margin_bottom = 6
		_overlay.draw_style_box(ring, r)
	if glow > 0.0:
		var sb: StyleBoxFlat = Ui.box(Color(1, 1, 1, glow * 0.3), 26)
		sb.border_color = Color(1, 1, 1, glow)
		sb.set_border_width_all(8)
		_overlay.draw_style_box(sb, r)


func _draw_back(r: Rect2) -> void:
	var accent: Color = Ui.ACCENT
	var sb: StyleBoxFlat = Ui.box(accent.darkened(0.55), 26)
	sb.border_color = accent
	sb.set_border_width_all(5)
	_overlay.draw_style_box(sb, r)
	var c: Vector2 = r.get_center()
	var base: float = minf(r.size.x, r.size.y) * 0.13
	for i: int in 3:
		_overlay.draw_arc(c, base * (1.0 + i * 0.85), 0.0, TAU, 40, Color(accent.lightened(0.3), 0.85 - i * 0.25), 5.0, true)
	_overlay.draw_circle(c, base * 0.45, accent.lightened(0.5), true, -1.0, true)
