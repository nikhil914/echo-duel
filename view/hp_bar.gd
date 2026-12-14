class_name HpBar
extends Control
## Health bar with a pale trail that catches up after a hit.

const HEIGHT: float = 52.0

## Read by screen readers before the numbers, e.g. "Your".
var who: String = ""
var max_value: int = 1
var value: int = 0

var _shown: float = 0.0
var _trail: float = 0.0
var _tween: Tween
var _back: StyleBoxFlat = Ui.box(Color(0, 0, 0, 0.35), 18)
var _fill: StyleBoxFlat = Ui.box(Ui.GOOD, 18)
var _ghost: StyleBoxFlat = Ui.box(Color(1, 1, 1, 0.35), 18)


func _init() -> void:
	custom_minimum_size = Vector2(0, HEIGHT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(hp: int, hp_max: int) -> void:
	max_value = maxi(1, hp_max)
	value = hp
	_shown = hp
	_trail = hp
	_update_a11y()
	queue_redraw()


func _update_a11y() -> void:
	accessibility_name = Strings.A11Y_HP % [who, maxi(0, value), max_value]


func set_value(hp: int, animate: bool = true) -> void:
	var before: float = _shown
	value = hp
	_update_a11y()
	if _tween != null:
		_tween.kill()
	if not animate:
		_shown = hp
		_trail = hp
		queue_redraw()
		return
	if hp > before:
		_trail = hp
	_tween = create_tween().set_parallel()
	_tween.tween_method(_set_shown, before, float(hp), 0.22).set_ease(Tween.EASE_OUT)
	_tween.tween_method(_set_trail, _trail, float(hp), 0.45).set_delay(0.3)


func _set_shown(v: float) -> void:
	_shown = v
	queue_redraw()


func _set_trail(v: float) -> void:
	_trail = v
	queue_redraw()


func _draw() -> void:
	var r: Rect2 = Rect2(Vector2.ZERO, size)
	draw_style_box(_back, r)
	var share: float = clampf(_shown / float(max_value), 0.0, 1.0)
	var trail: float = clampf(_trail / float(max_value), 0.0, 1.0)
	if trail > share:
		draw_style_box(_ghost, Rect2(Vector2.ZERO, Vector2(size.x * trail, size.y)))
	if share > 0.0:
		_fill.bg_color = Ui.BAD.lerp(Ui.GOLD, clampf(share * 2.0, 0.0, 1.0)).lerp(Ui.GOOD, clampf(share * 2.0 - 1.0, 0.0, 1.0))
		draw_style_box(_fill, Rect2(Vector2.ZERO, Vector2(maxf(size.y, size.x * share), size.y)))
	var font: Font = Ui.font(600)
	var fs: int = 36
	var text: String = "%d / %d" % [maxi(0, value), max_value]
	var y: float = (size.y + font.get_ascent(fs) - font.get_descent(fs)) * 0.5
	draw_string_outline(font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, 8, Color(0, 0, 0, 0.6))
	draw_string(font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, Ui.TEXT)
