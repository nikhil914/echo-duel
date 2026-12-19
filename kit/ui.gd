class_name Ui
extends RefCounted
## Design tokens and widget helpers shared by every screen. Sizes are in viewport
## pixels on a 1080 wide canvas, roughly 3 px per dp on a 360 dp phone.

# Colour roles
const BG: Color = Color("#13141d")
const PANEL: Color = Color("#1f2130")
const PANEL_HI: Color = Color("#2c2f44")
const LINE: Color = Color("#3b3f58")
const TEXT: Color = Color("#f2f2f7")
const MUTED: Color = Color("#a9adc2")
const ACCENT: Color = Color("#7a5af0")
const ECHO: Color = Color("#b9a8ff")
const GOOD: Color = Color("#66d98a")
const BAD: Color = Color("#f26666")
const GOLD: Color = Color("#ffcc4d")
const SHADE: Color = Color(0.02, 0.02, 0.05, 0.72)

# Type scale
const FONT_CAPTION: int = 30
const FONT_SMALL: int = 34
const FONT: int = 44
const FONT_TITLE: int = 56
const FONT_BIG: int = 72
const FONT_HUGE: int = 132

# Spacing, radii, sizes
const SPACE_XS: int = 12
const SPACE_S: int = 24
const SPACE_M: int = 36
const SPACE_L: int = 48
const SPACE_XL: int = 72
const GAP: int = SPACE_S
const PAD: int = 40
const RADIUS: int = 28
const RADIUS_S: int = 18
const BUTTON_H: int = 144
const ICON_BUTTON: int = 144

# Motion
const FAST: float = 0.15
const NORMAL: float = 0.25
const SLOW: float = 0.4

enum Style { PRIMARY, SECONDARY, QUIET }

static var _fonts: Dictionary = {}


## Fredoka is a variable font whose default weight is 300, which reads thin on a
## phone. Body text uses 500 and headings 650.
static func font(weight: int = 500) -> FontVariation:
	if _fonts.has(weight):
		return _fonts[weight]
	var f: FontVariation = FontVariation.new()
	f.base_font = load("res://kit/Fredoka.ttf")
	var ts: TextServer = TextServerManager.get_primary_interface()
	f.variation_opentype = {ts.name_to_tag("wght"): weight}
	_fonts[weight] = f
	return f


static func theme(accent: Color) -> Theme:
	var t: Theme = Theme.new()
	t.default_font = font(500)
	t.default_font_size = FONT
	t.set_color("font_color", "Label", TEXT)
	_style_button(t, "Button", accent, TEXT)
	t.set_stylebox("panel", "PanelContainer", box(PANEL))
	var grabber: StyleBoxFlat = box(Color(MUTED, 0.5), 6)
	t.set_stylebox("grabber", "VScrollBar", grabber)
	t.set_stylebox("grabber_highlight", "VScrollBar", grabber)
	t.set_stylebox("grabber_pressed", "VScrollBar", grabber)
	t.set_stylebox("scroll", "VScrollBar", box(Color(0, 0, 0, 0), 6))
	return t


static func _style_button(t: Theme, type: String, fill: Color, ink: Color) -> void:
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		t.set_stylebox(state, type, _button_box(fill, state))
	for key: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(key, type, ink)
	t.set_color("font_disabled_color", type, MUTED)


static func _button_box(fill: Color, state: String) -> StyleBoxFlat:
	var sb: StyleBoxFlat = box(fill)
	match state:
		"pressed":
			sb.bg_color = fill.darkened(0.2)
		"hover":
			sb.bg_color = fill.lightened(0.06)
		"disabled":
			sb.bg_color = PANEL_HI
		"focus":
			sb.bg_color = Color(0, 0, 0, 0)
			sb.border_color = TEXT
			sb.set_border_width_all(5)
			sb.draw_center = false
	return sb


static func box(color: Color, radius: int = RADIUS) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = PAD * 0.75
	sb.content_margin_right = PAD * 0.75
	sb.content_margin_top = PAD * 0.4
	sb.content_margin_bottom = PAD * 0.4
	sb.anti_aliasing = true
	return sb


static func button(text: String, on_press: Callable, min_w: float = 0.0, style: Style = Style.PRIMARY) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_w, BUTTON_H)
	b.add_theme_font_override("font", font(600))
	restyle(b, style)
	b.pressed.connect(func() -> void:
		Sfx.play("tap")
		Sfx.buzz(8)
		on_press.call())
	return b


static func restyle(b: Button, style: Style) -> void:
	if style == Style.PRIMARY:
		for state: String in ["normal", "hover", "pressed", "disabled"]:
			b.remove_theme_stylebox_override(state)
		for key: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.remove_theme_color_override(key)
		return
	var fill: Color = PANEL_HI if style == Style.SECONDARY else Color(0, 0, 0, 0)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var sb: StyleBoxFlat = _button_box(fill, state)
		if style == Style.SECONDARY and state != "disabled":
			sb.border_color = LINE
			sb.set_border_width_all(3)
		if style == Style.QUIET and state == "pressed":
			sb.bg_color = Color(1, 1, 1, 0.06)
		b.add_theme_stylebox_override(state, sb)
	for key: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(key, TEXT if style == Style.SECONDARY else MUTED)


## Square button with a drawn glyph. The name is read by screen readers.
static func icon_button(glyph: Icon.Glyph, name: String, on_press: Callable) -> Button:
	var b: Button = button("", on_press, ICON_BUTTON, Style.QUIET)
	b.custom_minimum_size = Vector2(ICON_BUTTON, ICON_BUTTON)
	b.tooltip_text = name
	b.accessibility_name = name
	var icon: Icon = Icon.new()
	icon.glyph = glyph
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.add_child(icon)
	return b


static func label(text: String, size: int = FONT, color: Color = TEXT, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func heading(text: String, size: int = FONT_BIG, color: Color = TEXT, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l: Label = label(text, size, color, align)
	l.add_theme_font_override("font", font(650))
	return l


## Single-line label that keeps its natural width inside a row.
static func tag(text: String, size: int, col: Color = TEXT, weight: int = 600) -> Label:
	var l: Label = label(text, size, col)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.add_theme_font_override("font", font(weight))
	return l


static func panel(color: Color = PANEL, radius: int = RADIUS) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(color, radius))
	return p


static func vbox(gap: int = GAP) -> VBoxContainer:
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	return v


static func hbox(gap: int = GAP) -> HBoxContainer:
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	return h


static func margin(child: Control, pad: int = PAD) -> MarginContainer:
	var m: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, pad)
	m.add_child(child)
	return m


static func spacer() -> Control:
	var c: Control = Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func gap(height: float) -> Control:
	var c: Control = Control.new()
	c.custom_minimum_size = Vector2(0, height)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func stars(n: int, size: float = 56.0, of: int = 3) -> StarRow:
	var row: StarRow = StarRow.new()
	row.filled = n
	row.total = of
	row.star_size = size
	row.custom_minimum_size = Vector2(size * of * 1.15, size)
	return row


## A full-width settings row: title, optional line under it and an on/off switch.
static func toggle_row(title: String, sub: String, key: String, fallback: bool, on_change: Callable = Callable()) -> Button:
	var b: Button = button("", func() -> void: pass, 0.0, Style.QUIET)
	b.custom_minimum_size = Vector2(0, BUTTON_H if sub == "" else BUTTON_H + 30)
	var row: HBoxContainer = hbox(SPACE_S)
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = SPACE_S
	row.offset_right = -SPACE_S
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var text: VBoxContainer = vbox(0)
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_child(label(title, FONT, TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	if sub != "":
		text.add_child(label(sub, FONT_CAPTION, MUTED, HORIZONTAL_ALIGNMENT_LEFT))
	for c: Node in text.get_children():
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(text)
	var sw: Switch = Switch.new()
	sw.on = bool(Save.get_value(key, fallback))
	sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(sw)
	b.add_child(row)
	b.accessibility_name = "%s, %s" % [title, "on" if sw.on else "off"]
	b.pressed.connect(func() -> void:
		sw.on = not sw.on
		Save.set_value(key, sw.on)
		b.accessibility_name = "%s, %s" % [title, "on" if sw.on else "off"]
		if on_change.is_valid():
			on_change.call(sw.on))
	return b


static func clear(node: Node) -> void:
	for c: Node in node.get_children():
		node.remove_child(c)
		c.queue_free()


static func reduce_motion() -> bool:
	return Save.reduce_motion()
