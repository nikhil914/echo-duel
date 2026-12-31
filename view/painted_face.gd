class_name PaintedFace
extends Control
## The portrait inside a CharacterBust. The bust keeps the pose numbers; this turns them
## into a moved, zoomed and tilted picture inside a rounded frame, with the hit flash, the
## defeat grey and the glow on top.

const SHADER: Shader = preload("res://view/painted_face.gdshader")
const RADIUS: float = 34.0
## The picture is a little larger than the frame, so small moves never show its edge.
const FIT: float = 1.14

var _bust: CharacterBust
var _moved: Vector2
var _base: Color
var _picture: Control = Control.new()
var _rim: Control = Control.new()
var _paint: ShaderMaterial = ShaderMaterial.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paint.shader = SHADER
	_picture.material = _paint
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for c: Control in [_picture, _rim]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(c)
	_picture.draw.connect(_draw_picture)
	_rim.draw.connect(_draw_rim)


## Redraws for the bust's current pose. `moved` is its offset in the bust's -1..1 space and
## `base` its colour, already greyed when defeated or dimmed.
func show_pose(bust: CharacterBust, moved: Vector2, base: Color) -> void:
	_bust = bust
	_moved = moved
	_base = base
	_paint.set_shader_parameter("tint", bust.look.color)
	_paint.set_shader_parameter("grey", 0.85 if bust.defeated or bust.dimmed else 0.0)
	_paint.set_shader_parameter("shade", 0.5 if bust.dimmed else (0.3 if bust.defeated else 0.0))
	_paint.set_shader_parameter("wash", Color.WHITE if bust.flash > 0.0 else Ui.BAD)
	_paint.set_shader_parameter("wash_amount", bust.flash if bust.flash > 0.0 else bust.hurt * 0.45)
	_paint.set_shader_parameter("soft", 0.0 if bust.framed else 1.0)
	_picture.queue_redraw()
	_rim.queue_redraw()


## Where a point of the frame (-1..1) falls on the picture, in 0..1 texture coordinates.
static func picture_point(p: Vector2, moved: Vector2, zoom: float, tilt: float) -> Vector2:
	return ((p - moved) / (zoom * FIT)).rotated(-tilt) * 0.5 + Vector2(0.5, 0.5)


func _draw_picture() -> void:
	if _bust == null or size.x <= 0.0 or size.y <= 0.0:
		return
	var outline: PackedVector2Array = ChapterBanner.rounded(size, minf(RADIUS, minf(size.x, size.y) * 0.5))
	var uvs: PackedVector2Array = PackedVector2Array()
	var spots: PackedColorArray = PackedColorArray()
	var half: float = minf(size.x, size.y) * 0.5
	for p: Vector2 in outline:
		uvs.append(picture_point((p - size * 0.5) / half, _moved, _bust.zoom, _bust.tilt))
		spots.append(Color(p.x / size.x, p.y / size.y, 0.0))
	_picture.draw_polygon(outline, spots, uvs, _bust.look.portrait)


func _draw_rim() -> void:
	if _bust == null or not _bust.framed:
		return
	var r: Rect2 = Rect2(Vector2.ZERO, size)
	if _bust.glow > 0.0:
		var step: int = maxi(2, int(minf(size.x, size.y) * 0.025))
		for i: int in 3:
			_ring(r.grow(-4.0 - step * i), Color(_bust.look.accent, _bust.glow * (0.6 - 0.18 * i)), step)
	_ring(r, Color(_base, 0.85), 4)


func _ring(r: Rect2, col: Color, width: int) -> void:
	var sb: StyleBoxFlat = Ui.box(col, int(RADIUS))
	sb.draw_center = false
	sb.border_color = col
	sb.set_border_width_all(width)
	_rim.draw_style_box(sb, r)
