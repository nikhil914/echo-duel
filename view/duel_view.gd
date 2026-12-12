class_name DuelView
extends Control
## Duel screen: rival on top, echo tracks around the clash area, the player's hand at
## the bottom. A round is played in one go by the rules, then replayed here event by
## event from the returned list so the player can follow it.

signal finished(won: bool, stars: int, text: String)

const ACCENT: Color = Color("#7a5af0")
const REVEAL_TIME: float = 0.45
## Time budget for a round's events; each step is clamped to STEP_MIN..STEP_MAX.
const ROUND_TIME: float = 2.9
const STEP_MIN: float = 0.22
const STEP_MAX: float = 0.38
const SHAKE: float = 16.0
const END_PAUSE: float = 1.3
const PICK_HINT: String = "Tap a card to pick it, tap again or press Play."
const VERBS: Dictionary = {
	CardDef.Kind.STRIKE: "hits",
	CardDef.Kind.PIERCE: "pierces",
	CardDef.Kind.DRAIN: "drains",
}

var ladder: LadderDef
var rival: DuelistDef
var level: int = 0
var duel: Duel = Duel.new()
var ai_rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _selected: int = -1
var _busy: bool = false
var _ending: bool = false
var _done: bool = false
var _won: bool = false
var _stars: int = 0
var _text: String = ""

# Board numbers as shown while a round replays; synced to the duel afterwards.
var _hp: Array[int] = [0, 0]
var _guard: Array[int] = [0, 0]
var _charge: Array[int] = [0, 0]
var _events: Array[Dictionary] = []
var _slot_of: Array[int] = []
var _hush_queue: Array[Array] = [[], []]
var _round_cards: Array[CardDef] = [null, null]

var _main: VBoxContainer
var _stage: Control
var _fx: Control
var _pulses: RingLayer
var _blocker: Control
var _portrait: RivalPortrait
var _bars: Array[HpBar] = [null, null]
var _guard_badges: Array[HBoxContainer] = [null, null]
var _charge_badges: Array[HBoxContainer] = [null, null]
var _tracks: Array[EchoTrack] = [null, null]
var _clash_cards: Array[CardWidget] = [null, null]
var _round_label: Label
var _callout: Label
var _hint: Label
var _hand_row: HBoxContainer
var _hand: Array[CardWidget] = []
var _play: Button
var _seq: Tween
var _fx_tweens: Array[Tween] = []


func setup(ladder_def: LadderDef, level_index: int, seed_value: int) -> void:
	ladder = ladder_def
	level = level_index
	rival = ladder.rivals[level]
	var decks: Array[PackedStringArray] = [ladder.deck_for_level(level), rival.deck]
	duel.setup(ladder.book, PackedStringArray(["You", rival.title]), PackedInt32Array([ladder.player_hp, rival.hp]), decks, ladder.hand_size, ladder.max_rounds, seed_value)
	ai_rng.seed = seed_value + 1


func is_busy() -> bool:
	return _busy


func hand_size() -> int:
	return _hand.size()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var backdrop: RingLayer = RingLayer.new()
	backdrop.tint = ACCENT
	backdrop.ambient = true
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	_stage = Control.new()
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_stage)
	_main = Ui.vbox(14)
	_main.set_anchors_preset(Control.PRESET_FULL_RECT)
	_main.minimum_size_changed.connect(update_minimum_size)
	_stage.add_child(_main)
	_main.add_child(_build_rival_header())
	_tracks[1] = EchoTrack.new()
	_tracks[1].above_centre = true
	_main.add_child(_tracks[1])
	_main.add_child(_build_clash())
	_tracks[0] = EchoTrack.new()
	_main.add_child(_tracks[0])
	_main.add_child(_build_player_row())
	_hand_row = Ui.hbox(14)
	_main.add_child(_hand_row)
	_play = Ui.button("Pick a card", commit)
	_main.add_child(_play)
	_fx = Control.new()
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_fx)
	_pulses = RingLayer.new()
	_pulses.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fx.add_child(_pulses)
	_blocker = Control.new()
	_blocker.set_anchors_preset(Control.PRESET_FULL_RECT)
	_blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	_blocker.visible = false
	_blocker.gui_input.connect(_on_blocker_input)
	add_child(_blocker)
	for i: int in 2:
		var s: Side = duel.sides[i]
		_hp[i] = s.hp
		_bars[i].setup(s.hp, s.max_hp)
		_tracks[i].show_ids(ladder.book, s.echoes)
		_set_badges(i)
	_round_label.text = "Round 1"
	_set_callout("Every card you play echoes for 3 more rounds.", Ui.TEXT)
	_rebuild_hand()


func _get_minimum_size() -> Vector2:
	return _main.get_combined_minimum_size() if _main != null else Vector2.ZERO


# --- Layout -------------------------------------------------------------------------

func _build_rival_header() -> HBoxContainer:
	var row: HBoxContainer = Ui.hbox(22)
	_portrait = RivalPortrait.new()
	_portrait.setup(rival.color, level)
	row.add_child(_portrait)
	var info: VBoxContainer = Ui.vbox(4)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	var name_row: HBoxContainer = Ui.hbox(14)
	var title: Label = Ui.label(rival.title, 56, rival.color.lightened(0.2), HORIZONTAL_ALIGNMENT_LEFT)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	name_row.add_child(title)
	var epithet: Label = Ui.label(rival.epithet, 30, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	epithet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	epithet.autowrap_mode = TextServer.AUTOWRAP_OFF
	epithet.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	epithet.custom_minimum_size = Vector2(60, 0)
	name_row.add_child(epithet)
	info.add_child(name_row)
	_bars[1] = HpBar.new()
	info.add_child(_bars[1])
	info.add_child(_build_badges(1))
	row.add_child(info)
	return row


func _build_player_row() -> HBoxContainer:
	var row: HBoxContainer = Ui.hbox(16)
	row.add_child(KindStyle.tag("You", 46))
	_bars[0] = HpBar.new()
	_bars[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bars[0].size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_bars[0])
	row.add_child(_build_badges(0))
	return row


func _build_badges(side: int) -> HBoxContainer:
	var row: HBoxContainer = Ui.hbox(18)
	_guard_badges[side] = _badge(CardDef.Kind.GUARD)
	_charge_badges[side] = _badge(CardDef.Kind.CHARGE)
	row.add_child(_guard_badges[side])
	row.add_child(_charge_badges[side])
	return row


func _badge(kind: int) -> HBoxContainer:
	var b: HBoxContainer = Ui.hbox(4)
	var art: CardArt = CardArt.new()
	art.kind = kind
	art.disc = false
	art.custom_minimum_size = Vector2(44, 44)
	art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_child(art)
	var l: Label = KindStyle.tag("0", 38, KindStyle.color(kind))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.custom_minimum_size = Vector2(44, 0)
	b.add_child(l)
	return b


func _build_clash() -> HBoxContainer:
	var area: HBoxContainer = Ui.hbox(18)
	area.alignment = BoxContainer.ALIGNMENT_CENTER
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	area.add_child(_clash_column(0))
	var mid: VBoxContainer = Ui.vbox(10)
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.custom_minimum_size = Vector2(420, 0)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_round_label = Ui.label("", 64, ACCENT.lightened(0.35))
	mid.add_child(_round_label)
	_callout = Ui.label("", 34, Ui.TEXT)
	_callout.custom_minimum_size = Vector2(0, 130)
	mid.add_child(_callout)
	_hint = Ui.label(PICK_HINT, 26, Ui.MUTED)
	mid.add_child(_hint)
	area.add_child(mid)
	area.add_child(_clash_column(1))
	return area


func _clash_column(side: int) -> VBoxContainer:
	var col: VBoxContainer = Ui.vbox(6)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(Ui.label("You" if side == 0 else rival.title, 28, Ui.MUTED))
	var c: CardWidget = CardWidget.new()
	c.compact = true
	c.custom_minimum_size = Vector2(220, 290)
	c.show_empty()
	col.add_child(c)
	_clash_cards[side] = c
	return col


func _rebuild_hand() -> void:
	Ui.clear(_hand_row)
	_hand.clear()
	_selected = -1
	for i: int in duel.sides[0].hand.size():
		var w: CardWidget = CardWidget.new()
		w.make_hand_card(ladder.book.get_card(duel.sides[0].hand[i]))
		w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		w.custom_minimum_size = Vector2(150, 0)
		w.tapped.connect(_on_card_tapped.bind(i))
		_hand_row.add_child(w)
		_hand.append(w)
	_update_play()


func _set_badges(side: int) -> void:
	for pair: Array in [[_guard_badges[side], _guard[side]], [_charge_badges[side], _charge[side]]]:
		var b: HBoxContainer = pair[0]
		var v: int = pair[1]
		(b.get_child(1) as Label).text = str(maxi(0, v))
		b.modulate.a = 1.0 if v > 0 else 0.3


func _set_callout(text: String, col: Color) -> void:
	_callout.text = text
	_callout.add_theme_color_override("font_color", col)


func _update_play() -> void:
	var can: bool = not _busy and _selected >= 0 and not duel.is_over()
	_play.disabled = not can
	if can:
		_play.text = "Play %s" % ladder.book.get_card(duel.sides[0].hand[_selected]).title
	else:
		_play.text = "..." if _busy else "Pick a card"


# --- Input --------------------------------------------------------------------------

func _on_card_tapped(index: int) -> void:
	if _busy or duel.is_over():
		return
	if index == _selected:
		commit()
	else:
		select_card(index)


func select_card(index: int) -> void:
	if _busy or index < 0 or index >= _hand.size():
		return
	_selected = index
	for i: int in _hand.size():
		_hand[i].selected = i == index
	Sfx.play("tap")
	var card: CardDef = _hand[index].card
	_set_callout("%s: %s" % [card.title, KindStyle.blurb(card.kind)], KindStyle.color(card.kind).lightened(0.3))
	_update_play()


## Locks in the selected card, lets the rival pick, plays the round and replays it.
func commit() -> void:
	if _busy or _selected < 0 or duel.is_over():
		return
	var pick: int = RivalAi.choose(duel, 1, rival, ai_rng)
	var mine: CardDef = ladder.book.get_card(duel.sides[0].hand[_selected])
	var theirs: CardDef = ladder.book.get_card(duel.sides[1].hand[pick])
	var before: Array[PackedStringArray] = [duel.sides[0].echoes.duplicate(), duel.sides[1].echoes.duplicate()]
	for i: int in 2:
		_hp[i] = duel.sides[i].hp
		_guard[i] = 0
		_charge[i] = 0
	var played: CardWidget = _hand[_selected]
	_events = duel.play_round(_selected, pick)
	_map_slots(before)
	_round_cards = [mine, theirs]
	_animate_round(played)


# Touch arrives as emulated mouse buttons, so only those are handled to avoid double taps.
func _on_blocker_input(event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb != null and mb.pressed:
		skip_animation()


## Jumps to the end of the round being shown, or past the closing pause.
func skip_animation() -> void:
	if _ending:
		_emit_result()
	elif _busy:
		_finish_round()


# --- Round replay -------------------------------------------------------------------

## Works out which echo slot each echo event came from, and which slots get hushed.
## Same-id echoes fire in track order, so taking the first unused match is exact.
func _map_slots(before: Array[PackedStringArray]) -> void:
	_slot_of.clear()
	var used: Array[Array] = [[], []]
	_hush_queue = [[], []]
	for e: Dictionary in _events:
		var idx: int = -1
		var s: int = int(e["side"])
		if e["echo"]:
			for j: int in before[s].size():
				if before[s][j] == e["card"] and not used[s].has(j):
					idx = j
					used[s].append(j)
					break
			if e["cancelled"] and idx >= 0:
				_hush_queue[s].append(idx)
		_slot_of.append(idx)
	for q: Array in _hush_queue:
		q.sort()


func _animate_round(played: CardWidget) -> void:
	_busy = true
	_blocker.visible = true
	_update_play()
	_hint.text = "Tap anywhere to skip"
	_round_label.text = "Round %d" % duel.round
	for w: CardWidget in _hand:
		w.modulate.a = 0.0 if w == played else 0.45
	for i: int in 2:
		_clash_cards[i].modulate = Color.WHITE
	_clash_cards[0].show_face(_round_cards[0])
	_clash_cards[0].pop(0.15)
	_clash_cards[1].show_back()
	_set_callout("%s picks..." % rival.title, Ui.MUTED)
	Sfx.play("coin")
	var step: float = clampf(ROUND_TIME / float(maxi(1, _events.size())), STEP_MIN, STEP_MAX)
	_seq = create_tween()
	_seq.tween_interval(0.2)
	_seq.tween_callback(_reveal_rival)
	_seq.tween_interval(REVEAL_TIME)
	for i: int in _events.size():
		_seq.tween_callback(_show_event.bind(i))
		_seq.tween_interval(step * 0.6 if _events[i]["cancelled"] else step)
	_seq.tween_interval(0.3)
	_seq.tween_callback(_finish_round)


func _reveal_rival() -> void:
	_clash_cards[1].flip_to(_round_cards[1], 0.26)
	_set_callout("%s plays %s" % [rival.title, _round_cards[1].title], KindStyle.color(_round_cards[1].kind).lightened(0.3))
	Sfx.play("tap")


func _show_event(i: int) -> void:
	var e: Dictionary = _events[i]
	var side: int = int(e["side"])
	var foe: int = 1 - side
	var card: CardDef = ladder.book.get_card(e["card"])
	var echo: bool = e["echo"]
	var label: String = "%s %s%s" % [_owner(side), card.title, " echo" if echo else ""]
	var src: Control = _source(side, echo, _slot_of[i])
	if e["cancelled"]:
		var hushed: EchoSlot = src as EchoSlot
		if hushed != null:
			hushed.hushed = true
		_set_callout("%s is hushed" % label, KindStyle.color(CardDef.Kind.HUSH))
		return
	if src is EchoSlot:
		(src as EchoSlot).flash()
		_pulses.pulse(_centre_of(src), CardWidget.ECHO_TINT, 190.0, 0.6, 3, 5.0)
	elif src is CardWidget:
		(src as CardWidget).flash()
		_pulses.pulse(_centre_of(src), KindStyle.color(card.kind), 260.0, 0.5, 2, 8.0)
	var amount: int = int(e["amount"])
	var col: Color = KindStyle.color(card.kind)
	var text: String = label
	match int(e["kind"]):
		CardDef.Kind.HUSH:
			var q: Array = _hush_queue[foe]
			for _k: int in amount:
				if not q.is_empty():
					var slot: EchoSlot = _tracks[foe].slot(int(q.pop_front()))
					if slot != null:
						slot.hushed = true
			text += " hushes %d echo%s" % [amount, "" if amount == 1 else "es"] if amount > 0 else " finds nothing to hush"
			_float(_centre_of(_tracks[foe]), "Hush" if amount > 0 else "No echo", col)
			Sfx.play("tap")
		CardDef.Kind.GUARD:
			_guard[side] += amount
			_set_badges(side)
			text += " guards %d" % amount
			_float(_centre_of(_guard_badges[side]), "+%d" % amount, col)
			Sfx.play("coin")
		CardDef.Kind.BREAK:
			_guard[foe] -= amount
			_set_badges(foe)
			text += " breaks %d guard" % amount if amount > 0 else " finds no guard"
			_float(_centre_of(_guard_badges[foe]), "-%d" % amount if amount > 0 else "0", col)
			Sfx.play("coin")
		CardDef.Kind.CHARGE:
			_charge[side] += amount
			_set_badges(side)
			text += " charges +%d" % amount
			_float(_centre_of(_charge_badges[side]), "+%d" % amount, col)
			Sfx.play("coin")
		CardDef.Kind.STRIKE, CardDef.Kind.PIERCE, CardDef.Kind.DRAIN:
			text += _attack(e, side, foe, amount, col)
		CardDef.Kind.MEND:
			_hp[side] += amount
			_bars[side].set_value(_hp[side])
			text += " heals %d" % amount if amount > 0 else " heals nothing"
			_float(_centre_of(_bars[side]), "+%d" % amount if amount > 0 else "Full", Ui.GOOD)
			Sfx.play("good" if side == 0 else "tap")
	var recoil: int = int(e["recoil"])
	if recoil > 0:
		_hp[side] -= recoil
		_bars[side].set_value(_hp[side])
		_float(_centre_of(_bars[side]) + Vector2(220, 30), "-%d recoil" % recoil, Ui.BAD.lerp(Ui.GOLD, 0.4), 40)
		text += ", recoil %d" % recoil
	_set_callout(text, col.lightened(0.3))


func _attack(e: Dictionary, side: int, foe: int, amount: int, col: Color) -> String:
	var bar: Vector2 = _centre_of(_bars[foe])
	var blocked: int = int(e["blocked"])
	var text: String = " %s for %d" % [VERBS.get(int(e["kind"]), "hits"), amount]
	if blocked > 0:
		_guard[foe] -= blocked
		_set_badges(foe)
		_float(_centre_of(_guard_badges[foe]), "%d blocked" % blocked, KindStyle.color(CardDef.Kind.GUARD), 40)
		text += " (%d blocked)" % blocked
	if amount > 0:
		_hp[foe] -= amount
		_bars[foe].set_value(_hp[foe])
		_float(bar, "-%d" % amount, col)
		_hit(foe)
		if int(e["kind"]) == CardDef.Kind.DRAIN:
			var healed: int = mini(duel.sides[side].max_hp, _hp[side] + amount) - _hp[side]
			if healed > 0:
				_hp[side] += healed
				_bars[side].set_value(_hp[side])
				_float(_centre_of(_bars[side]), "+%d" % healed, Ui.GOOD)
	elif blocked == 0:
		_float(bar, "0", Ui.MUTED, 48)
		Sfx.play("tap")
	else:
		Sfx.play("coin")
	return text


func _hit(side: int) -> void:
	if side == 0:
		Sfx.play("bad")
		Sfx.buzz(40)
		var t: Tween = create_tween()
		_fx_tweens.append(t)
		for k: int in 4:
			var off: Vector2 = Vector2(SHAKE if k % 2 == 0 else -SHAKE, SHAKE * (0.4 if k < 2 else -0.4)) * (1.0 - k * 0.2)
			t.tween_property(_stage, "position", off, 0.035)
		t.tween_property(_stage, "position", Vector2.ZERO, 0.05)
	else:
		Sfx.play("good")
		Sfx.buzz(15)
		_portrait.hit()


func _float(at: Vector2, text: String, col: Color, font_size: int = 64) -> void:
	var l: Label = Ui.label(text, font_size, col)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_constant_override("outline_size", 14)
	l.add_theme_color_override("font_outline_color", Ui.BG)
	_fx.add_child(l)
	l.reset_size()
	l.position = at - l.size * 0.5
	l.pivot_offset = l.size * 0.5
	l.scale = Vector2(0.5, 0.5)
	var t: Tween = create_tween().set_parallel()
	_fx_tweens.append(t)
	t.tween_property(l, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(l, "position:y", l.position.y - 100.0, 0.8).set_ease(Tween.EASE_OUT)
	t.tween_property(l, "modulate:a", 0.0, 0.3).set_delay(0.5)
	t.chain().tween_callback(l.queue_free)


func _source(side: int, echo: bool, slot_index: int) -> Control:
	if echo:
		return _tracks[side].slot(slot_index)
	return _clash_cards[side]


func _centre_of(c: Control) -> Vector2:
	return c.get_global_rect().get_center() - _fx.get_global_rect().position


func _owner(side: int) -> String:
	return "Your" if side == 0 else "%s's" % rival.title


func _finish_round() -> void:
	if not _busy or _ending:
		return
	if _seq != null:
		_seq.kill()
		_seq = null
	for t: Tween in _fx_tweens:
		t.kill()
	_fx_tweens.clear()
	for c: Node in _fx.get_children():
		if c != _pulses:
			c.queue_free()
	_stage.position = Vector2.ZERO
	for i: int in 2:
		var s: Side = duel.sides[i]
		_hp[i] = s.hp
		_bars[i].set_value(s.hp)
		_guard[i] = 0
		_charge[i] = 0
		_set_badges(i)
		_tracks[i].show_ids(ladder.book, s.echoes)
		_tracks[i].pop_newest()
		_clash_cards[i].show_face(_round_cards[i])
		_clash_cards[i].scale = Vector2.ONE
		_clash_cards[i].glow = 0.0
		_clash_cards[i].modulate = Color(1, 1, 1, 0.6)
	_portrait.hurt = 0.0
	_busy = false
	_blocker.visible = false
	if duel.is_over():
		_end_duel()
		return
	_rebuild_hand()
	_round_label.text = "Round %d" % (duel.round + 1)
	var echoes: int = duel.sides[0].echoes.size()
	_set_callout("%d of your cards echo next round." % echoes if echoes != 1 else "1 of your cards echoes next round.", Ui.TEXT)
	_hint.text = PICK_HINT


func _end_duel() -> void:
	_ending = true
	_busy = true
	_blocker.visible = true
	_won = duel.winner == 0
	_stars = ladder.stars_for(duel.sides[0].hp, duel.sides[0].max_hp) if _won else 0
	_text = _result_text()
	for w: CardWidget in _hand:
		w.modulate.a = 0.25
	_round_label.text = "Victory" if _won else ("Draw" if duel.winner == Duel.DRAW else "Defeat")
	_play.disabled = true
	_play.text = _round_label.text
	_round_label.add_theme_color_override("font_color", Ui.GOOD if _won else Ui.BAD)
	var lines: PackedStringArray = _text.split("\n")
	_set_callout(lines[lines.size() - 1], Ui.TEXT)
	_hint.text = "Tap to continue"
	_seq = create_tween()
	_seq.tween_interval(END_PAUSE)
	_seq.tween_callback(_emit_result)


func _result_text() -> String:
	var me: Side = duel.sides[0]
	var them: Side = duel.sides[1]
	var lines: PackedStringArray = PackedStringArray()
	if _won:
		if rival.reward != "" and Save.stars(level) == 0:
			var reward: CardDef = ladder.book.get_card(rival.reward)
			if reward != null:
				lines.append("New card: %s" % reward.title)
		lines.append("Won in %d rounds with %d HP left." % [duel.round, me.hp])
	elif duel.winner == Duel.DRAW:
		lines.append("Both of you fell in round %d." % duel.round if me.is_down() else "Dead even after %d rounds." % duel.round)
	elif me.is_down():
		lines.append("%s won with %d HP left." % [rival.title, maxi(0, them.hp)])
	else:
		lines.append("Out of rounds. %s kept more health." % rival.title)
	return "\n".join(lines)


func _emit_result() -> void:
	if _done:
		return
	_done = true
	if _seq != null:
		_seq.kill()
		_seq = null
	finished.emit(_won, _stars, _text)
