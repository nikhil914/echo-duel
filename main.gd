extends Shell

const LADDER_PORTRAIT: float = 150.0
const REWARD_ART: float = 72.0
const KIND_ICON: float = 64.0

var ladder: LadderDef = load("res://data/ladder.tres")
var _rings: RingLayer
var _pulse_tween: Tween


func app_title() -> String:
	return Strings.APP_TITLE


func tagline() -> String:
	return Strings.TAGLINE


func level_count() -> int:
	return ladder.rivals.size()


func level_name(level: int) -> String:
	return ladder.rivals[level].title


func make_game(level: int) -> Control:
	var view: DuelView = DuelView.new()
	view.setup(ladder, level, int(Time.get_unix_time_from_system() * 1000.0) % 1000000007)
	view.help_requested.connect(show_help)
	return view


func make_logo() -> Control:
	return EchoLogo.new()


func make_backdrop() -> Control:
	_rings = RingLayer.new()
	_rings.tint = Ui.ACCENT
	_rings.ambient = true
	return _rings


func _on_motion_changed() -> void:
	if _rings != null:
		_rings.set_process(true)


# --- Title --------------------------------------------------------------------------

func title_extras(box: VBoxContainer) -> void:
	var next: int = Save.next_level(level_count())
	var first: bool = Save.total_stars() == 0
	var label: String = Strings.PLAY if first else Strings.CONTINUE
	if next >= 0:
		box.add_child(Ui.button(label, func() -> void: show_intro(next)))
		if not first:
			box.add_child(Ui.label(Strings.CONTINUE_VS % level_name(next), Ui.FONT_SMALL, Ui.MUTED))
	else:
		box.add_child(Ui.label(Strings.ALL_BEATEN, Ui.FONT_SMALL, Ui.GOLD))
	box.add_child(Ui.button(Strings.RIVALS, show_levels, 0.0, Ui.Style.PRIMARY if next < 0 else Ui.Style.SECONDARY))
	box.add_child(Ui.button(Strings.HOW_TO_PLAY, show_how_to, 0.0, Ui.Style.QUIET))


# --- Rival ladder -------------------------------------------------------------------

func show_levels() -> void:
	_set_screen("levels")
	var box: VBoxContainer = Ui.vbox(Ui.SPACE_S)
	box.add_child(_top_bar(Strings.RIVALS, show_title))
	var total: HBoxContainer = Ui.hbox(Ui.SPACE_XS)
	total.alignment = BoxContainer.ALIGNMENT_CENTER
	total.add_child(Ui.stars(1, 44.0, 1))
	total.add_child(Ui.tag(Strings.STARS_TOTAL % [Save.total_stars(), level_count() * 3], Ui.FONT, Ui.GOLD))
	box.add_child(total)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list: VBoxContainer = Ui.vbox(Ui.SPACE_S)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var current: int = Save.next_level(level_count())
	var focus: Control = null
	for i: int in level_count():
		var row: Button = _ladder_row(i, i == current)
		list.add_child(row)
		if i == current or (focus == null and current < 0):
			focus = row
	scroll.add_child(list)
	box.add_child(scroll)
	_root.add_child(box)
	if focus != null:
		_scroll_to.call_deferred(scroll, focus)


func _scroll_to(scroll: ScrollContainer, row: Control) -> void:
	if not is_instance_valid(row):
		return
	scroll.ensure_control_visible(row)
	row.grab_focus()


func _ladder_row(i: int, current: bool) -> Button:
	var rival: DuelistDef = ladder.rivals[i]
	var open: bool = Save.is_unlocked(i)
	var stars: int = Save.stars(i)
	var b: Button = Ui.button("", show_intro.bind(i), 0.0, Ui.Style.QUIET)
	b.disabled = not open
	var sb: StyleBoxFlat = Ui.box(Ui.PANEL if open else Ui.BG.lerp(Ui.PANEL, 0.5))
	sb.border_color = rival.color if current else Ui.LINE
	sb.set_border_width_all(5 if current else 2)
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var s: StyleBoxFlat = sb.duplicate()
		if state == "pressed":
			s.bg_color = Ui.PANEL_HI
		if state == "focus":
			s.draw_center = false
			s.border_color = Ui.ECHO
			s.set_border_width_all(6)
		b.add_theme_stylebox_override(state, s)
	b.custom_minimum_size = Vector2(0, LADDER_PORTRAIT + Ui.SPACE_M)
	var row: HBoxContainer = Ui.hbox(Ui.SPACE_S)
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = Ui.SPACE_S
	row.offset_right = -Ui.SPACE_S
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var portrait: RivalPortrait = RivalPortrait.new()
	portrait.setup(rival.color, i)
	portrait.custom_minimum_size = Vector2(LADDER_PORTRAIT, LADDER_PORTRAIT)
	portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	portrait.alive = false
	portrait.dimmed = not open
	row.add_child(portrait)
	var info: VBoxContainer = Ui.vbox(4)
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name_row: HBoxContainer = Ui.hbox(Ui.SPACE_XS)
	name_row.add_child(Ui.tag("%d" % (i + 1), Ui.FONT, Ui.MUTED, 600))
	name_row.add_child(Ui.tag(rival.title, Ui.FONT_TITLE, rival.color.lightened(0.3) if open else Ui.MUTED, 650))
	info.add_child(name_row)
	var sub: String = rival.epithet if open else Strings.LOCKED % ladder.rivals[i - 1].title
	var sub_label: Label = Ui.label(sub, Ui.FONT_CAPTION, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	info.add_child(sub_label)
	if open:
		var row_stars: StarRow = Ui.stars(stars, 40.0)
		row_stars.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		info.add_child(row_stars)
	row.add_child(info)
	if not open:
		var lock: Icon = Icon.new()
		lock.glyph = Icon.Glyph.LOCK
		lock.color = Ui.MUTED
		lock.custom_minimum_size = Vector2(80, 80)
		lock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(lock)
	elif rival.reward != "":
		row.add_child(_reward_chip(rival.reward, stars > 0))
	for c: Node in row.find_children("*", "Control", true, false):
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var state: String = Strings.LOCKED % ladder.rivals[i - 1].title if not open else Strings.STARS_TOTAL % [stars, 3]
	b.accessibility_name = "%s, %s. %s" % [rival.title, rival.epithet, state]
	if current and not Ui.reduce_motion():
		_pulse(b)
	return b


func _reward_chip(card_id: String, taken: bool) -> VBoxContainer:
	var card: CardDef = ladder.book.get_card(card_id)
	var box: VBoxContainer = Ui.vbox(2)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.custom_minimum_size = Vector2(170, 0)
	var art: CardArt = CardArt.new()
	art.kind = card.kind
	art.custom_minimum_size = Vector2(REWARD_ART, REWARD_ART)
	art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	art.modulate.a = 0.5 if taken else 1.0
	box.add_child(art)
	var l: Label = Ui.label((Strings.REWARD_TAKEN if taken else Strings.REWARD) % card.title, 26, Ui.MUTED if taken else Ui.TEXT)
	box.add_child(l)
	return box


func _pulse(row: Control) -> void:
	if _pulse_tween != null:
		_pulse_tween.kill()
	_pulse_tween = row.create_tween().set_loops()
	_pulse_tween.tween_property(row, "modulate", Color(1.12, 1.12, 1.2), 0.8).set_trans(Tween.TRANS_SINE)
	_pulse_tween.tween_property(row, "modulate", Color.WHITE, 0.8).set_trans(Tween.TRANS_SINE)


# --- Rival intro --------------------------------------------------------------------

func next_level(level: int) -> void:
	show_intro(level)


func show_intro(level: int) -> void:
	_set_screen("intro")
	_level = level
	var rival: DuelistDef = ladder.rivals[level]
	var box: VBoxContainer = Ui.vbox(Ui.SPACE_S)
	box.add_child(_top_bar(Strings.RIVALS, show_levels))
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var body: VBoxContainer = Ui.vbox(Ui.SPACE_S)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var portrait: RivalPortrait = RivalPortrait.new()
	portrait.setup(rival.color, level)
	portrait.custom_minimum_size = Vector2(300, 300)
	portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	body.add_child(portrait)
	body.add_child(Ui.heading(rival.title, Ui.FONT_BIG, rival.color.lightened(0.3)))
	body.add_child(Ui.label(rival.epithet, Ui.FONT, Ui.MUTED))
	if level == level_count() - 1:
		body.add_child(Ui.label(Strings.FINAL_RIVAL, Ui.FONT_SMALL, Ui.GOLD))
	var facts: HBoxContainer = Ui.hbox(Ui.SPACE_M)
	facts.alignment = BoxContainer.ALIGNMENT_CENTER
	facts.add_child(Ui.tag(Strings.HP % rival.hp, Ui.FONT, Ui.TEXT, 650))
	facts.add_child(Ui.stars(Save.stars(level), 48.0))
	body.add_child(facts)
	body.add_child(Ui.label(Strings.STYLES[int(rival.style)], Ui.FONT, Ui.TEXT))
	body.add_child(Ui.gap(Ui.SPACE_XS))
	body.add_child(Ui.label(Strings.RIVAL_DECK, Ui.FONT_SMALL, Ui.MUTED))
	body.add_child(_deck_kinds(rival.deck))
	if rival.reward != "" and Save.stars(level) == 0:
		body.add_child(Ui.gap(Ui.SPACE_XS))
		body.add_child(Ui.label(Strings.YOUR_REWARD, Ui.FONT_SMALL, Ui.MUTED))
		var card: CardWidget = CardWidget.new()
		card.custom_minimum_size = Vector2(260, 340)
		card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		card.show_face(ladder.book.get_card(rival.reward))
		body.add_child(card)
	scroll.add_child(body)
	box.add_child(scroll)
	var go: Button = Ui.button(Strings.DUEL, func() -> void: start_game(level))
	box.add_child(go)
	_root.add_child(box)
	go.grab_focus.call_deferred()


func _deck_kinds(deck: PackedStringArray) -> HFlowContainer:
	var counts: Dictionary = {}
	for id: String in deck:
		var card: CardDef = ladder.book.get_card(id)
		if card != null:
			counts[card.kind] = int(counts.get(card.kind, 0)) + 1
	var flow: HFlowContainer = HFlowContainer.new()
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.add_theme_constant_override("h_separation", Ui.SPACE_M)
	flow.add_theme_constant_override("v_separation", Ui.SPACE_XS)
	var words: PackedStringArray = PackedStringArray()
	for kind: int in DuelSummary.ORDER:
		if not counts.has(kind):
			continue
		var chip: HBoxContainer = Ui.hbox(6)
		var art: CardArt = CardArt.new()
		art.kind = kind
		art.disc = false
		art.custom_minimum_size = Vector2(KIND_ICON, KIND_ICON)
		chip.add_child(art)
		chip.add_child(Ui.tag("x%d" % int(counts[kind]), Ui.FONT, KindStyle.color(kind), 650))
		flow.add_child(chip)
		words.append("%d %s" % [int(counts[kind]), CardDef.kind_name(kind)])
	flow.accessibility_name = "%s: %s" % [Strings.RIVAL_DECK, ", ".join(words)]
	return flow


func _leave_game() -> void:
	show_levels()


func go_back() -> void:
	if _overlay == null:
		match _screen:
			"how_to":
				show_title()
				return
			"intro":
				show_levels()
				return
	super.go_back()


# --- Pause, help and how to play ----------------------------------------------------

func pause_extras(box: VBoxContainer) -> void:
	box.add_child(Ui.button(Strings.HOW_TO_PLAY, show_help, 0.0, Ui.Style.SECONDARY))


func show_help() -> void:
	var box: VBoxContainer = Ui.vbox(Ui.SPACE_S)
	box.add_child(Ui.heading(Strings.HOW_TO_PLAY, Ui.FONT_TITLE))
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(0, 1100)
	var body: VBoxContainer = _how_to_body(Ui.FONT_SMALL)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(body)
	box.add_child(scroll)
	var close: Button = Ui.button(Strings.RESUME, _close_overlay)
	box.add_child(close)
	_show_overlay(box)
	close.grab_focus.call_deferred()


func show_how_to() -> void:
	_set_screen("how_to")
	var box: VBoxContainer = Ui.vbox(Ui.SPACE_S)
	box.add_child(_top_bar(Strings.HOW_TO_PLAY, show_title))
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var body: VBoxContainer = _how_to_body(Ui.FONT)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(body)
	box.add_child(scroll)
	_root.add_child(box)


func _how_to_body(text_size: int) -> VBoxContainer:
	var body: VBoxContainer = Ui.vbox(Ui.SPACE_S)
	for i: int in Strings.HOW_TO.size():
		var row: HBoxContainer = Ui.hbox(Ui.SPACE_S)
		var num: Label = Ui.tag(str(i + 1), Ui.FONT_TITLE, Ui.ECHO, 650)
		num.custom_minimum_size = Vector2(64, 0)
		num.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(num)
		var line: Label = Ui.label(Strings.HOW_TO[i], text_size, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(line)
		body.add_child(row)
	body.add_child(Ui.gap(Ui.SPACE_XS))
	body.add_child(Ui.heading(Strings.CARD_KINDS, Ui.FONT_TITLE, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT))
	for kind: int in DuelSummary.ORDER:
		var row: HBoxContainer = Ui.hbox(Ui.SPACE_S)
		var art: CardArt = CardArt.new()
		art.kind = kind
		art.custom_minimum_size = Vector2(96, 96)
		row.add_child(art)
		var text: VBoxContainer = Ui.vbox(0)
		text.alignment = BoxContainer.ALIGNMENT_CENTER
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var name: Label = Ui.tag(CardDef.kind_name(kind), text_size, KindStyle.color(kind), 650)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		text.add_child(name)
		text.add_child(Ui.label(KindStyle.blurb(kind), text_size - 6, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT))
		row.add_child(text)
		body.add_child(row)
	return body


# --- Settings -----------------------------------------------------------------------

func settings_extras(box: VBoxContainer) -> void:
	box.add_child(Ui.toggle_row(Strings.FAST_REPLAY, Strings.FAST_REPLAY_SUB, "fast_replay", false))
	var note: Label = Ui.label("", Ui.FONT_CAPTION, Ui.GOOD)
	var tips: Button = _link_row(Strings.REPLAY_TUTORIAL, func() -> void:
		Save.set_value("tutorial_done", false)
		note.text = Strings.TUTORIAL_RESET)
	box.add_child(tips)
	note.accessibility_live = DisplayServer.LIVE_POLITE
	box.add_child(note)


# --- Results ------------------------------------------------------------------------

func results_body(won: bool, stars: int, text: String) -> Control:
	var view: DuelView = _game as DuelView
	var info: Dictionary = view.result_info() if view != null else {}
	var rival: DuelistDef = ladder.rivals[_level]
	var box: VBoxContainer = Ui.vbox(Ui.SPACE_S)
	var head: String = Strings.VICTORY if won else (Strings.DRAW if bool(info.get("draw", false)) else Strings.DEFEAT)
	box.add_child(Ui.heading(head, Ui.FONT_BIG, Ui.GOOD if won else Ui.BAD))
	var portrait: RivalPortrait = RivalPortrait.new()
	portrait.setup(rival.color, _level)
	portrait.defeated = won
	portrait.custom_minimum_size = Vector2(200, 200)
	portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(portrait)
	if won:
		var row: StarRow = Ui.stars(0, 110.0)
		row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		row.accessibility_name = Strings.STARS_TOTAL % [stars, 3]
		box.add_child(row)
		_fill_stars(row, stars)
		if not info.is_empty():
			box.add_child(_stats(info))
		var reward: String = str(info.get("reward", ""))
		if reward != "":
			box.add_child(Ui.label(Strings.NEW_CARD, Ui.FONT_SMALL, Ui.GOLD))
			var card: CardWidget = CardWidget.new()
			card.custom_minimum_size = Vector2(220, 290)
			card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			card.show_face(ladder.book.get_card(reward))
			box.add_child(card)
	else:
		box.add_child(Ui.label(text, Ui.FONT, Ui.TEXT))
		var blow: String = str(info.get("biggest", ""))
		if blow != "":
			box.add_child(Ui.label(blow, Ui.FONT_SMALL, Ui.MUTED))
		var tip: PanelContainer = Ui.panel(Ui.PANEL_HI, Ui.RADIUS_S)
		var tip_text: Label = Ui.label(Strings.TIPS[int(info.get("tip", 0))], Ui.FONT_SMALL, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
		tip.add_child(Ui.margin(tip_text, Ui.SPACE_S))
		box.add_child(tip)
	return box


func _stats(info: Dictionary) -> HBoxContainer:
	var row: HBoxContainer = Ui.hbox(Ui.SPACE_M)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for pair: Array in [[Strings.STAT_ROUNDS, str(info["rounds"])], [Strings.STAT_HP, "%d/%d" % [int(info["hp"]), int(info["max_hp"])]], [Strings.STAT_DEALT, str(info["dealt"])]]:
		var col: VBoxContainer = Ui.vbox(0)
		col.custom_minimum_size = Vector2(230, 0)
		col.add_child(Ui.tag(pair[1], Ui.FONT_TITLE, Ui.TEXT, 650))
		col.add_child(Ui.label(pair[0], Ui.FONT_CAPTION, Ui.MUTED))
		row.add_child(col)
	return row


func _fill_stars(row: StarRow, stars: int) -> void:
	if Ui.reduce_motion():
		row.filled = stars
		return
	var t: Tween = row.create_tween()
	for i: int in stars:
		t.tween_interval(0.28)
		t.tween_callback(func() -> void:
			row.filled = i + 1
			Sfx.play("star")
			Sfx.buzz(12))
