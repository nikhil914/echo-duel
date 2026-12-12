class_name EchoTrack
extends HBoxContainer
## A side's echo track: the cards played in the last rounds, newest first. Older slots
## shrink, fade and step away from the middle of the board.

const SIZES: Array[Vector2] = [Vector2(330, 150), Vector2(298, 134), Vector2(268, 120)]
const FADE: Array[float] = [1.0, 0.74, 0.52]
const STEP: int = 14

## True for the rival's track, which sits above the board's middle.
var above_centre: bool = false
var _slots: Array[EchoSlot] = []


func _init() -> void:
	add_theme_constant_override("separation", 18)
	alignment = BoxContainer.ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_ids(book: CardBook, ids: PackedStringArray) -> void:
	Ui.clear(self)
	_slots.clear()
	for i: int in Duel.ECHO_DEPTH:
		var wrap: MarginContainer = MarginContainer.new()
		wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wrap.add_theme_constant_override("margin_bottom" if above_centre else "margin_top", STEP * i)
		var slot: EchoSlot = EchoSlot.new()
		slot.custom_minimum_size = SIZES[i]
		slot.size_flags_vertical = Control.SIZE_SHRINK_END if above_centre else Control.SIZE_SHRINK_BEGIN
		slot.setup(book.get_card(ids[i]) if i < ids.size() else null, i)
		slot.modulate.a = FADE[i]
		wrap.add_child(slot)
		add_child(wrap)
		_slots.append(slot)


func slot(index: int) -> EchoSlot:
	return _slots[index] if index >= 0 and index < _slots.size() else null


## Brief slide-in for the card that just joined the front of the track.
func pop_newest() -> void:
	if _slots.is_empty() or _slots[0].card == null:
		return
	var s: EchoSlot = _slots[0]
	s.pivot_offset = s.custom_minimum_size * 0.5
	s.scale = Vector2(1.18, 1.18)
	create_tween().tween_property(s, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
