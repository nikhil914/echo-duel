class_name Icon
extends Control
## Small line icons drawn in code, so no icon font or image is needed.

enum Glyph { BACK, PAUSE, HELP, GEAR, LOCK, CLOSE, NEXT }

var glyph: Glyph = Glyph.BACK:
	set(v):
		glyph = v
		queue_redraw()
var color: Color = Ui.TEXT:
	set(v):
		color = v
		queue_redraw()
## Share of the smaller side the glyph spans.
var scale_k: float = 0.36


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = minf(size.x, size.y) * scale_k * 0.5
	var w: float = maxf(3.0, r * 0.2)
	match glyph:
		Glyph.BACK:
			draw_polyline(PackedVector2Array([c + Vector2(r * 0.35, -r), c + Vector2(-r * 0.55, 0), c + Vector2(r * 0.35, r)]), color, w, true)
		Glyph.NEXT:
			draw_polyline(PackedVector2Array([c + Vector2(-r * 0.35, -r), c + Vector2(r * 0.55, 0), c + Vector2(-r * 0.35, r)]), color, w, true)
		Glyph.PAUSE:
			for x: float in [-0.42, 0.42]:
				var rect: Rect2 = Rect2(c + Vector2(r * x - w * 0.6, -r * 0.85), Vector2(w * 1.2, r * 1.7))
				draw_rect(rect, color)
		Glyph.HELP:
			draw_arc(c, r, 0.0, TAU, 40, color, w * 0.8, true)
			var font: Font = Ui.font(700)
			var fs: int = int(r * 1.3)
			var y: float = c.y + (font.get_ascent(fs) - font.get_descent(fs)) * 0.5
			draw_string(font, Vector2(c.x - r, y), "?", HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, fs, color)
		Glyph.GEAR:
			for i: int in 8:
				var a: float = TAU * i / 8.0
				draw_line(c + Vector2.from_angle(a) * r * 0.6, c + Vector2.from_angle(a) * r, color, w * 1.4, true)
			draw_arc(c, r * 0.62, 0.0, TAU, 32, color, w, true)
			draw_circle(c, r * 0.22, color, true, -1.0, true)
		Glyph.LOCK:
			draw_arc(c + Vector2(0, -r * 0.15), r * 0.5, PI, TAU, 20, color, w, true)
			draw_line(c + Vector2(-r * 0.5, -r * 0.15), c + Vector2(-r * 0.5, r * 0.1), color, w, true)
			draw_line(c + Vector2(r * 0.5, -r * 0.15), c + Vector2(r * 0.5, r * 0.1), color, w, true)
			var body: StyleBoxFlat = Ui.box(color, int(r * 0.2))
			draw_style_box(body, Rect2(c + Vector2(-r * 0.8, r * 0.05), Vector2(r * 1.6, r * 1.05)))
		Glyph.CLOSE:
			draw_line(c + Vector2(-r, -r) * 0.7, c + Vector2(r, r) * 0.7, color, w, true)
			draw_line(c + Vector2(r, -r) * 0.7, c + Vector2(-r, r) * 0.7, color, w, true)
