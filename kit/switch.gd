class_name Switch
extends Control
## On/off pill drawn in code. Its parent button handles input.

var on: bool = false:
	set(v):
		on = v
		if not is_inside_tree() or Ui.reduce_motion():
			_knob = 1.0 if v else 0.0
			queue_redraw()
			return
		create_tween().tween_method(_set_knob, _knob, 1.0 if v else 0.0, Ui.FAST)

var _knob: float = 0.0


func _init() -> void:
	custom_minimum_size = Vector2(132, 76)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _set_knob(v: float) -> void:
	_knob = v
	queue_redraw()


func _draw() -> void:
	var r: Rect2 = Rect2(Vector2.ZERO, size)
	var track: StyleBoxFlat = Ui.box(Ui.LINE.lerp(Ui.ACCENT, _knob), int(size.y * 0.5))
	draw_style_box(track, r)
	var rad: float = size.y * 0.5 - 8.0
	var x: float = lerpf(size.y * 0.5, size.x - size.y * 0.5, _knob)
	draw_circle(Vector2(x, size.y * 0.5), rad, Ui.TEXT, true, -1.0, true)
