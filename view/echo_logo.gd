class_name EchoLogo
extends Control
## Title mark: a card with three fading echo outlines trailing behind it.

const ECHOES: int = 3

var color: Color = Ui.ACCENT
var _time: float = 0.0


func _init() -> void:
	custom_minimum_size = Vector2(360, 300)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_process(not Ui.reduce_motion())


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var k: float = minf(size.x / 360.0, size.y / 300.0)
	var c: Vector2 = size * 0.5
	var card: Vector2 = Vector2(150, 210) * k
	var drift: float = 0.0 if Ui.reduce_motion() else sin(_time * 1.6) * 6.0 * k
	for i: int in range(ECHOES, 0, -1):
		var off: Vector2 = Vector2(i * 34.0 * k + drift * i * 0.4, -i * 10.0 * k)
		var r: Rect2 = Rect2(c - card * 0.5 + off, card)
		var sb: StyleBoxFlat = Ui.box(Color(0, 0, 0, 0), int(22 * k))
		sb.draw_center = false
		sb.border_color = Ui.ECHO
		sb.border_color.a = 0.65 - i * 0.17
		sb.set_border_width_all(maxi(2, int(6 * k)))
		draw_style_box(sb, r)
	var front: Rect2 = Rect2(c - card * 0.5 - Vector2(24, 0) * k, card)
	var face: StyleBoxFlat = Ui.box(color, int(22 * k))
	face.border_color = Ui.ECHO
	face.set_border_width_all(maxi(2, int(5 * k)))
	draw_style_box(face, front)
	var mid: Vector2 = front.get_center()
	for j: int in 3:
		var rad: float = (22.0 + j * 22.0) * k
		draw_arc(mid, rad, -0.9, 0.9, 24, Color(1, 1, 1, 0.95 - j * 0.25), maxf(2.0, 7.0 * k), true)
	draw_circle(mid - Vector2(10, 0) * k, 12.0 * k, Color.WHITE)
