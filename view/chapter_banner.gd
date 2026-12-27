class_name ChapterBanner
extends PanelContainer
## Chapter header with the chapter's scene behind it, cropped to fill and rounded to match
## the other panels.

## How much of the scene the board colour covers, so the text stays readable.
const SHADE: float = 0.3
const ARROW_SHADE: float = 0.55
const CORNER_STEPS: int = 8

var scene: Texture2D
var tint: Color = Ui.LINE


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func setup(texture: Texture2D, border: Color) -> void:
	scene = texture
	tint = border
	var sb: StyleBoxFlat = Ui.box(Ui.PANEL)
	sb.border_color = Color(tint, 0.6)
	sb.set_border_width_all(3)
	sb.content_margin_top = Ui.SPACE_XS
	sb.content_margin_bottom = Ui.SPACE_XS
	add_theme_stylebox_override("panel", sb)
	queue_redraw()


## The part of the scene that fills a box of this size, in 0..1 texture coordinates.
static func cover(texture_size: Vector2, box: Vector2) -> Rect2:
	var k: float = maxf(box.x / texture_size.x, box.y / texture_size.y)
	var part: Vector2 = box / (texture_size * k)
	return Rect2((Vector2.ONE - part) * 0.5, part)


func _draw() -> void:
	if scene == null or size.x <= 0.0 or size.y <= 0.0:
		return
	var outline: PackedVector2Array = _rounded(size, Ui.RADIUS)
	var part: Rect2 = cover(scene.get_size(), size)
	var uvs: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in outline:
		uvs.append(part.position + p / size * part.size)
	draw_colored_polygon(outline, Color.WHITE, uvs, scene)
	draw_colored_polygon(outline, Color(Ui.BG, SHADE))
	var reach: float = Ui.PAD * 0.75 + Ui.ICON_BUTTON * 0.5
	for x: float in [reach, size.x - reach]:
		draw_circle(Vector2(x, size.y * 0.5), 50.0, Color(Ui.BG, ARROW_SHADE), true, -1.0, true)
	var border: StyleBoxFlat = Ui.box(Ui.PANEL)
	border.draw_center = false
	border.border_color = Color(tint, 0.6)
	border.set_border_width_all(3)
	draw_style_box(border, Rect2(Vector2.ZERO, size))


static func _rounded(box: Vector2, radius: float) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	var corners: Array[Vector2] = [
		Vector2(radius, radius), Vector2(box.x - radius, radius),
		Vector2(box.x - radius, box.y - radius), Vector2(radius, box.y - radius),
	]
	for i: int in 4:
		for s: int in CORNER_STEPS + 1:
			pts.append(corners[i] + Vector2.from_angle(PI + (i + float(s) / CORNER_STEPS) * PI * 0.5) * radius)
	return pts
