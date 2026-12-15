class_name EchoSlot
extends PanelContainer
## One echo on a track: icon, title and echo power. Dots show how many more rounds
## the card will fire. Can flash when it fires and be crossed out by a hush.

var card: CardDef
var index: int = 0
var hushed: bool = false:
	set(v):
		hushed = v
		_overlay.queue_redraw()
var glow: float = 0.0:
	set(v):
		glow = v
		_overlay.queue_redraw()

var _overlay: Control
var _style: StyleBoxFlat


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style = Ui.box(Ui.PANEL, 22)
	_style.content_margin_left = 12
	_style.content_margin_right = 12
	_style.content_margin_top = 8
	_style.content_margin_bottom = 8
	add_theme_stylebox_override("panel", _style)
	_overlay = Control.new()
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(_draw_overlay)


func setup(def: CardDef, slot_index: int) -> void:
	card = def
	index = slot_index
	if def == null:
		_style.bg_color = Color(1, 1, 1, 0.03)
		_style.border_color = Color(Ui.MUTED, 0.25)
		_style.set_border_width_all(3)
		var l: Label = Ui.label(Strings.SILENT, 28, Color(Ui.MUTED, 0.55))
		add_child(l)
		accessibility_name = Strings.A11Y_EMPTY_ECHO
		add_child(_overlay)
		return
	var col: Color = KindStyle.color(def.kind)
	_style.bg_color = KindStyle.face(def.kind).darkened(0.15)
	_style.border_color = Color(col, 0.8)
	_style.set_border_width_all(3)
	var row: HBoxContainer = Ui.hbox(10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var art: CardArt = CardArt.new()
	var side: float = custom_minimum_size.y - 28.0
	art.custom_minimum_size = Vector2(side, side) * 0.82
	art.kind = def.kind
	art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(art)
	var info: VBoxContainer = Ui.vbox(-6)
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	accessibility_name = Strings.A11Y_ECHO % [def.title, def.echo_power, Duel.ECHO_DEPTH - index]
	var title: Label = Ui.label(def.title, 30 if index == 0 else 28, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	title.add_theme_font_override("font", Ui.font(600))
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.custom_minimum_size = Vector2(40, 0)
	info.add_child(title)
	var power: HBoxContainer = Ui.hbox(8)
	power.add_child(Ui.tag(str(def.echo_power), 52 if index == 0 else 46, Ui.ECHO, 650))
	power.add_child(Ui.tag(Strings.ECHO, 28, Color(Ui.ECHO, 0.8), 500))
	info.add_child(power)
	row.add_child(info)
	add_child(row)
	add_child(_overlay)


func flash() -> void:
	glow = 1.0
	create_tween().tween_property(self, "glow", 0.0, 0.4)


func _draw_overlay() -> void:
	var r: Rect2 = Rect2(Vector2.ZERO, _overlay.size)
	if card != null:
		var left: int = Duel.ECHO_DEPTH - index
		for i: int in left:
			var p: Vector2 = Vector2(r.size.x - 12.0 - i * 24.0, r.size.y - 12.0)
			_overlay.draw_circle(p, 8.0, Ui.ECHO, true, -1.0, true)
	if glow > 0.0:
		var g: Rect2 = r.grow(8.0)
		var sb: StyleBoxFlat = Ui.box(Color(Ui.ECHO, glow * 0.25), 24)
		sb.border_color = Color(Ui.ECHO.lightened(0.4), glow)
		sb.set_border_width_all(6)
		_overlay.draw_style_box(sb, g)
	if hushed:
		var hush: Color = KindStyle.color(CardDef.Kind.HUSH)
		_overlay.draw_rect(r.grow(6.0), Color(Ui.BG, 0.8))
		_overlay.draw_line(r.position, r.end, hush, 8.0, true)
		_overlay.draw_line(Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), hush, 8.0, true)
		var font: Font = _overlay.get_theme_default_font()
		var y: float = r.size.y * 0.5 + 12.0
		_overlay.draw_string_outline(font, Vector2(0, y), Strings.HUSHED, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 34, 10, Ui.BG)
		_overlay.draw_string(font, Vector2(0, y), Strings.HUSHED, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 34, hush)
