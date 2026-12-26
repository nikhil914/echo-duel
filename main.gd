extends Shell

const LADDER_PORTRAIT: float = 150.0
const REWARD_ART: float = 72.0
const KIND_ICON: float = 64.0
const AVATAR_PREVIEW: float = 360.0
const AVATAR_TILE: float = 170.0
const SWATCH: float = 96.0

var ladder: LadderDef = load("res://data/ladder.tres")
var _rings: RingLayer
var _pulse_tween: Tween
## Chapter shown on the rival map; -1 opens the chapter of the next unbeaten level.
var _chapter: int = -1
## Where the look picker goes on Done or back.
var _after_avatar: Callable
var _deck_back: Callable
## "ladder", "gauntlet" or "daily": what the duel on screen counts for.
var _mode: String = "ladder"
var _updater: AppUpdater
## "Later" on a downloaded update lasts until the game is next opened or resumed.
var _restart_later: bool = false
## An immediate update that was cancelled or failed is not opened again in this run.
var _immediate_stopped: bool = false


func app_title() -> String:
	return Strings.APP_TITLE


func tagline() -> String:
	return Strings.TAGLINE


func level_count() -> int:
	return ladder.level_count()


func level_name(level: int) -> String:
	return ladder.levels[level].rival.title


func make_game(level: int) -> Control:
	var view: DuelView = DuelView.new()
	var seed_value: int = int(Time.get_unix_time_from_system() * 1000.0) % 1000000007
	match _mode:
		"gauntlet":
			var run: Dictionary = Save.gauntlet()
			view.setup(ladder, level, seed_value, PackedStringArray(run.get("deck", [])))
			view.set_start_hp(int(run.get("hp", 30)))
			view.ladder_duel = false
		"daily":
			view.setup(ladder, level, DailyDuel.today() * 7919 + level, Save.duel_deck(ladder))
			view.ladder_duel = false
		_:
			view.setup(ladder, level, seed_value, Save.duel_deck(ladder))
	view.help_requested.connect(show_help)
	var power: int = Save.power_pick()
	if power != EchoPower.NONE:
		view.duel.set_power(0, power, Save.power_level(power))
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


func _ready() -> void:
	super()
	use_updater(_make_updater())


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and _updater != null:
		_restart_later = false
		_updater.check()


# --- App updates --------------------------------------------------------------------

## Only the Play build has the plugin.
func _make_updater() -> AppUpdater:
	if Engine.has_singleton(PlayUpdater.PLUGIN):
		return PlayUpdater.new(Engine.get_singleton(PlayUpdater.PLUGIN))
	return AppUpdater.new()


func use_updater(updater: AppUpdater) -> void:
	_updater = updater
	_updater.changed.connect(_on_update_changed)
	_updater.declined.connect(_on_update_declined)
	_updater.check()


func _on_update_changed() -> void:
	if _updater.state == AppUpdater.State.FAILED and _updater.immediate:
		_immediate_stopped = true
	_offer_update()


func _on_update_declined() -> void:
	if _updater.immediate:
		_immediate_stopped = true
	else:
		_hide_update()


func _hide_update() -> void:
	Save.set_value("update_later", UpdateLater.make(_updater.version, int(Time.get_unix_time_from_system())))


## Updates are only ever offered on the title screen, and never over another sheet.
func _offer_update() -> void:
	if _updater == null or _screen != "title" or _overlay != null:
		return
	match _updater.state:
		AppUpdater.State.AVAILABLE when _updater.immediate:
			if not _immediate_stopped:
				_updater.start()
		AppUpdater.State.AVAILABLE:
			if not UpdateLater.hides(Save.get_value("update_later"), _updater.version, int(Time.get_unix_time_from_system())):
				_update_sheet(Strings.UPDATE_TITLE, Strings.UPDATE_TEXT, Strings.UPDATE, _updater.start, _hide_update)
		AppUpdater.State.READY_TO_INSTALL:
			if not _restart_later:
				_update_sheet(Strings.UPDATE_READY_TITLE, Strings.UPDATE_READY_TEXT, Strings.UPDATE_RESTART, _updater.install,
					func() -> void: _restart_later = true)
		AppUpdater.State.FAILED:
			_update_sheet(Strings.UPDATE_FAILED_TITLE, Strings.UPDATE_FAILED_TEXT, Strings.TRY_AGAIN, _updater.start, _hide_update)


## The back button counts as Later.
func _update_sheet(title: String, text: String, action: String, on_action: Callable, on_later: Callable) -> void:
	var box: VBoxContainer = Ui.vbox(Ui.SPACE_S)
	box.add_child(Ui.heading(title, Ui.FONT_TITLE))
	box.add_child(Ui.label(text, Ui.FONT, Ui.TEXT))
	box.add_child(Ui.gap(Ui.SPACE_XS))
	var go: Button = Ui.button(action, func() -> void:
		_close_overlay()
		on_action.call())
	box.add_child(go)
	var later: Callable = func() -> void:
		_close_overlay()
		on_later.call()
	box.add_child(Ui.button(Strings.UPDATE_LATER, later, 0.0, Ui.Style.QUIET))
	_show_overlay(box).set_meta("later", later)
	go.grab_focus.call_deferred()


# --- Title --------------------------------------------------------------------------

func show_title() -> void:
	super()
	_offer_update()


func title_extras(box: VBoxContainer) -> void:
	_mode = "ladder"
	_settle_cards()
	var next: int = Save.next_level(level_count())
	var first: bool = Save.total_stars() == 0
	var label: String = Strings.PLAY if first else Strings.CONTINUE
	if next >= 0:
		box.add_child(Ui.button(label, func() -> void: _first_avatar(show_intro.bind(next))))
		if not first:
			box.add_child(Ui.label(Strings.CONTINUE_VS % [next + 1, level_name(next)], Ui.FONT_SMALL, Ui.MUTED))
	else:
		box.add_child(Ui.label(Strings.ALL_BEATEN, Ui.FONT_SMALL, Ui.GOLD))
	box.add_child(Ui.button(Strings.RIVALS, open_map, 0.0, Ui.Style.PRIMARY if next < 0 else Ui.Style.SECONDARY))
	if Save.total_stars() > 0:
		box.add_child(Ui.button(Strings.DECK_BUTTON % Save.deck(ladder).size(), show_deck.bind(show_title), 0.0, Ui.Style.SECONDARY))
	if DailyDuel.is_open(Save.rivals_beaten()):
		var day: int = DailyDuel.today()
		var sub: String = Strings.DAILY_DONE_SHORT if Save.daily_won_today(day) else Strings.DAILY_READY
		box.add_child(Ui.button(Strings.CHALLENGES_BUTTON % sub, show_challenges, 0.0, Ui.Style.SECONDARY))
	box.add_child(Ui.button(Strings.HOW_TO_PLAY, show_how_to, 0.0, Ui.Style.QUIET))


# --- Rival map ----------------------------------------------------------------------

## Opens the map at the chapter of the next unbeaten level.
func open_map() -> void:
	_chapter = -1
	show_levels()


func show_levels() -> void:
	_mode = "ladder"
	_set_screen("levels")
	var current: int = Save.next_level(level_count())
	if _chapter < 0:
		_chapter = ladder.chapter_of(current if current >= 0 else level_count() - 1)
	_chapter = clampi(_chapter, 0, ladder.chapter_count() - 1)
	var box: VBoxContainer = Ui.vbox(Ui.SPACE_S)
	box.add_child(_top_bar(Strings.RIVALS, show_title))
	var total: HBoxContainer = Ui.hbox(Ui.SPACE_XS)
	total.alignment = BoxContainer.ALIGNMENT_CENTER
	total.add_child(Ui.stars(1, 44.0, 1))
	total.add_child(Ui.tag(Strings.STARS_TOTAL % [Save.total_stars(), level_count() * 3], Ui.FONT_SMALL, Ui.GOLD))
	box.add_child(total)
	box.add_child(_chapter_header(_chapter))
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list: VBoxContainer = Ui.vbox(Ui.SPACE_S)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var focus: Control = null
	var r: Vector2i = ladder.chapter_range(_chapter)
	for i: int in range(r.x, r.y):
		var row: Button = _ladder_row(i, i == current)
		list.add_child(row)
		if i == current or (focus == null and (current < 0 or current > i) and i == r.x):
			focus = row
	scroll.add_child(list)
	box.add_child(scroll)
	_root.add_child(box)
	if focus != null:
		_scroll_to.call_deferred(scroll, focus)


func _chapter_header(chapter: int) -> PanelContainer:
	var r: Vector2i = ladder.chapter_range(chapter)
	var tint: Color = ladder.levels[r.y - 1].rival.color
	var panel: PanelContainer = Ui.panel(Ui.PANEL, Ui.RADIUS)
	var sb: StyleBoxFlat = panel.get_theme_stylebox("panel") as StyleBoxFlat
	sb.border_color = Color(tint, 0.6)
	sb.set_border_width_all(3)
	sb.content_margin_top = Ui.SPACE_XS
	sb.content_margin_bottom = Ui.SPACE_XS
	var row: HBoxContainer = Ui.hbox(Ui.SPACE_XS)
	var prev: Button = Ui.icon_button(Icon.Glyph.BACK, Strings.PREV_CHAPTER, _turn_chapter.bind(-1))
	prev.disabled = chapter == 0
	row.add_child(prev)
	var mid: VBoxContainer = Ui.vbox(2)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.add_child(Ui.label(Strings.CHAPTER % [chapter + 1, ladder.chapter_count()], Ui.FONT_CAPTION, Ui.MUTED))
	var name: String = Strings.CHAPTER_NAMES[chapter] if chapter < Strings.CHAPTER_NAMES.size() else ""
	mid.add_child(Ui.heading(name, Ui.FONT_TITLE, tint.lightened(0.3)))
	var got: int = 0
	for i: int in range(r.x, r.y):
		got += Save.stars(i)
	var line: HBoxContainer = Ui.hbox(Ui.SPACE_XS)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(Ui.stars(1, 36.0, 1))
	line.add_child(Ui.tag(Strings.STARS_TOTAL % [got, (r.y - r.x) * 3], Ui.FONT_CAPTION, Ui.GOLD))
	mid.add_child(line)
	var twist: int = TwistInfo.new_in_chapter(ladder, chapter)
	if twist >= 0:
		mid.add_child(Ui.label(Strings.NEW_TWIST % TwistInfo.title(twist), Ui.FONT_CAPTION, Ui.ECHO))
	row.add_child(mid)
	var next: Button = Ui.icon_button(Icon.Glyph.NEXT, Strings.NEXT_CHAPTER, _turn_chapter.bind(1))
	next.disabled = chapter >= ladder.chapter_count() - 1
	row.add_child(next)
	panel.add_child(row)
	panel.accessibility_name = "%s. %s. %s" % [Strings.CHAPTER % [chapter + 1, ladder.chapter_count()], name, Strings.STARS_TOTAL % [got, (r.y - r.x) * 3]]
	return panel


func _turn_chapter(step: int) -> void:
	_chapter = clampi(_chapter + step, 0, ladder.chapter_count() - 1)
	Sfx.play("tap")
	show_levels()


func _scroll_to(scroll: ScrollContainer, row: Control) -> void:
	if not is_instance_valid(row):
		return
	scroll.ensure_control_visible(row)
	row.grab_focus()


func _ladder_row(i: int, current: bool) -> Button:
	var lv: LevelDef = ladder.levels[i]
	var rival: DuelistDef = lv.rival
	var open: bool = Save.is_unlocked(i)
	var stars: int = Save.stars(i)
	var b: Button = Ui.button("", show_intro.bind(i), 0.0, Ui.Style.QUIET)
	b.disabled = not open
	var sb: StyleBoxFlat = Ui.box(Ui.PANEL if open else Ui.BG.lerp(Ui.PANEL, 0.5))
	sb.border_color = rival.color if current else (Color(Ui.GOLD, 0.55) if lv.boss and open else Ui.LINE)
	sb.set_border_width_all(5 if current else (3 if lv.boss else 2))
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var s: StyleBoxFlat = sb.duplicate()
		if state == "pressed":
			s.bg_color = Ui.PANEL_HI
		if state == "focus":
			s.draw_center = false
			s.border_color = Ui.ECHO
			s.set_border_width_all(6)
		b.add_theme_stylebox_override(state, s)
	var marks: PackedStringArray = _row_marks(i)
	var show_marks: bool = open and not marks.is_empty()
	# A row with twist marks carries one more caption line, so it grows to fit.
	var extra: float = Ui.FONT_CAPTION + 14.0 if show_marks else 0.0
	b.custom_minimum_size = Vector2(0, LADDER_PORTRAIT + Ui.SPACE_M + extra)
	var row: HBoxContainer = Ui.hbox(Ui.SPACE_S)
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = Ui.SPACE_S
	row.offset_right = -Ui.SPACE_S
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var portrait: RivalPortrait = RivalPortrait.new()
	portrait.setup(rival.color, rival.look)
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
	var sub: String = rival.epithet if open else Strings.LOCKED % level_name(i - 1)
	var sub_label: Label = Ui.label(sub, Ui.FONT_CAPTION, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	info.add_child(sub_label)
	if show_marks:
		info.add_child(Ui.label(" · ".join(marks), Ui.FONT_CAPTION, Ui.GOLD if lv.boss else Ui.ECHO, HORIZONTAL_ALIGNMENT_LEFT))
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
	elif stars > 0 and Save.picked(i) != "":
		row.add_child(_reward_chip(Save.picked(i), true))
	elif stars == 0 and lv.reward != "":
		row.add_child(_reward_chip(lv.reward, false))
	for c: Node in row.find_children("*", "Control", true, false):
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var state: String = Strings.LOCKED % level_name(i - 1) if not open else Strings.STARS_TOTAL % [stars, 3]
	if show_marks:
		state += ". " + ", ".join(marks)
	b.accessibility_name = "%d. %s, %s. %s" % [i + 1, rival.title, rival.epithet, state]
	if current and not Ui.reduce_motion():
		_pulse(b)
	return b


## Short tags for a map row: boss or final rival, then the level's twists.
func _row_marks(i: int) -> PackedStringArray:
	var lv: LevelDef = ladder.levels[i]
	var marks: PackedStringArray = PackedStringArray()
	if i == level_count() - 1:
		marks.append(Strings.FINAL_RIVAL)
	elif lv.boss:
		marks.append(Strings.CHAPTER_BOSS)
	for t: int in lv.twists():
		marks.append(TwistInfo.title(t))
	return marks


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
	_chapter = ladder.chapter_of(level)
	var lv: LevelDef = ladder.levels[level]
	var rival: DuelistDef = lv.rival
	var box: VBoxContainer = Ui.vbox(Ui.SPACE_S)
	box.add_child(_top_bar(Strings.RIVALS, show_levels))
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var body: VBoxContainer = Ui.vbox(Ui.SPACE_S)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var portrait: RivalPortrait = RivalPortrait.new()
	portrait.setup(rival.color, rival.look)
	portrait.custom_minimum_size = Vector2(300, 300)
	portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	body.add_child(portrait)
	body.add_child(Ui.heading(rival.title, Ui.FONT_BIG, rival.color.lightened(0.3)))
	body.add_child(Ui.label(rival.epithet, Ui.FONT, Ui.MUTED))
	var place: String = Strings.CHAPTER % [lv.chapter + 1, ladder.chapter_count()]
	if level == level_count() - 1:
		place = Strings.FINAL_RIVAL
	elif lv.boss:
		place = "%s · %s" % [Strings.CHAPTER_BOSS, Strings.CHAPTER_NAMES[lv.chapter]]
	body.add_child(Ui.label(place, Ui.FONT_SMALL, Ui.GOLD if lv.boss else Ui.MUTED))
	var facts: HBoxContainer = Ui.hbox(Ui.SPACE_M)
	facts.alignment = BoxContainer.ALIGNMENT_CENTER
	facts.add_child(Ui.tag(Strings.HP % rival.hp, Ui.FONT, Ui.TEXT, 650))
	facts.add_child(Ui.stars(Save.stars(level), 48.0))
	body.add_child(facts)
	body.add_child(Ui.label(Strings.STYLES[int(rival.style)], Ui.FONT, Ui.TEXT))
	body.add_child(Ui.gap(Ui.SPACE_XS))
	body.add_child(Ui.label(Strings.RIVAL_DECK, Ui.FONT_SMALL, Ui.MUTED))
	body.add_child(_deck_kinds(rival.deck))
	if CardLevels.expected(level) > 1:
		body.add_child(Ui.label(Strings.RIVAL_CARD_LEVEL % CardLevels.expected(level), Ui.FONT_CAPTION, Ui.ECHO))
	if not lv.twists().is_empty():
		body.add_child(Ui.gap(Ui.SPACE_XS))
		body.add_child(Ui.label(Strings.TWISTS, Ui.FONT_SMALL, Ui.MUTED))
		for t: int in lv.twists():
			body.add_child(_twist_card(lv, t))
	if Save.stars(level) == 0:
		body.add_child(Ui.gap(Ui.SPACE_XS))
		body.add_child(Ui.label(Strings.YOUR_REWARD, Ui.FONT_SMALL, Ui.MUTED))
		body.add_child(_card_row(DeckRules.offer(ladder, level), 220.0))
	body.add_child(Ui.gap(Ui.SPACE_XS))
	var power: int = Save.power_pick()
	if power != EchoPower.NONE:
		body.add_child(Ui.label("%s: %s" % [Strings.ECHO_POWER, Strings.POWERS[power]], Ui.FONT_SMALL, Ui.ECHO))
		body.add_child(Ui.label(Strings.POWER_TEXT[power], Ui.FONT_CAPTION, Ui.MUTED))
	body.add_child(Ui.button(Strings.DECK_BUTTON % Save.deck(ladder).size(), show_deck.bind(show_intro.bind(level)), 0.0, Ui.Style.QUIET))
	scroll.add_child(body)
	box.add_child(scroll)
	var go: Button = Ui.button(Strings.DUEL, func() -> void: start_game(level))
	box.add_child(go)
	_root.add_child(box)
	go.grab_focus.call_deferred()


func _twist_card(lv: LevelDef, twist: int) -> PanelContainer:
	var panel: PanelContainer = Ui.panel(Ui.PANEL_HI, Ui.RADIUS_S)
	var col: VBoxContainer = Ui.vbox(2)
	col.add_child(Ui.tag(TwistInfo.title(twist), Ui.FONT_SMALL, Ui.ECHO, 650))
	col.add_child(Ui.label(TwistInfo.line(lv, twist, ladder.book), Ui.FONT_CAPTION, Ui.TEXT))
	panel.add_child(Ui.margin(col, Ui.SPACE_XS))
	return panel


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
	if _mode != "ladder":
		show_challenges()
		return
	show_levels()


func go_back() -> void:
	if _overlay != null and _overlay.has_meta("later"):
		(_overlay.get_meta("later") as Callable).call()
		return
	if _overlay == null:
		match _screen:
			"how_to":
				show_title()
				return
			"intro":
				show_levels()
				return
			"avatar":
				_after_avatar.call()
				return
			"deck":
				_deck_back.call()
				return
			"challenges":
				show_title()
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
	var look_row: Button = _link_row(Strings.YOUR_LOOK, show_avatar.bind(show_settings))
	look_row.tooltip_text = Strings.YOUR_LOOK_SUB
	box.add_child(look_row)
	box.add_child(_speed_row())
	box.add_child(Ui.toggle_row(Strings.SCREEN_SHAKE, Strings.SCREEN_SHAKE_SUB, "screen_shake", true))
	var note: Label = Ui.label("", Ui.FONT_CAPTION, Ui.GOOD)
	var tips: Button = _link_row(Strings.REPLAY_TUTORIAL, func() -> void:
		Save.set_value("tutorial_done", false)
		note.text = Strings.TUTORIAL_RESET)
	box.add_child(tips)
	note.accessibility_live = DisplayServer.LIVE_POLITE
	box.add_child(note)


## A settings row that steps through Normal, Fast and Instant on each press.
func _speed_row() -> Button:
	var b: Button = Ui.button("", func() -> void: pass, 0.0, Ui.Style.QUIET)
	b.custom_minimum_size = Vector2(0, Ui.BUTTON_H + 30)
	var row: HBoxContainer = Ui.hbox(Ui.SPACE_S)
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = Ui.SPACE_S
	row.offset_right = -Ui.SPACE_S
	var text: VBoxContainer = Ui.vbox(0)
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_child(Ui.label(Strings.BATTLE_SPEED, Ui.FONT, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	var sub: Label = Ui.label("", Ui.FONT_CAPTION, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	text.add_child(sub)
	row.add_child(text)
	var value: Label = Ui.tag("", Ui.FONT, Ui.ECHO, 650)
	value.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(value)
	for c: Node in row.find_children("*", "Control", true, false):
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var show: Callable = func() -> void:
		var s: int = FxPlan.saved_speed()
		value.text = Strings.SPEED_NAMES[s]
		sub.text = Strings.SPEED_SUBS[s]
		b.accessibility_name = "%s, %s. %s" % [Strings.BATTLE_SPEED, Strings.SPEED_NAMES[s], Strings.SPEED_SUBS[s]]
	show.call()
	b.pressed.connect(func() -> void:
		Save.set_value("battle_speed", (FxPlan.saved_speed() + 1) % Strings.SPEED_NAMES.size())
		show.call())
	return b


# --- Your look --------------------------------------------------------------------

## Shows the look picker once, before the first duel after it arrives.
func _first_avatar(then: Callable) -> void:
	if bool(Save.get_value("avatar_chosen", false)):
		then.call()
	else:
		show_avatar(then, true)


func show_avatar(then: Callable, first: bool = false, focus_look: int = -1, focus_colour: int = -1) -> void:
	_set_screen("avatar")
	var back: Callable = show_title if first else then
	_after_avatar = back
	var pick: int = int(Save.get_value("avatar", 0))
	var colour: int = int(Save.get_value("avatar_color", 0))
	var box: VBoxContainer = Ui.vbox(Ui.SPACE_S)
	box.add_child(_top_bar(Strings.AVATAR_TITLE, back))
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var body: VBoxContainer = Ui.vbox(Ui.SPACE_S)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var preview: CharacterBust = CharacterBust.new()
	preview.set_look(CharacterLook.avatar(pick, colour))
	preview.toward = Vector2(0, -1)
	preview.custom_minimum_size = Vector2(AVATAR_PREVIEW, AVATAR_PREVIEW)
	preview.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	preview.accessibility_name = Strings.A11Y_YOUR_BUST % Strings.AVATAR_NAMES[pick]
	body.add_child(preview)
	body.add_child(Ui.heading(Strings.AVATAR_NAMES[pick], Ui.FONT_BIG, CharacterLook.AVATAR_COLORS[colour].lightened(0.2)))
	body.add_child(Ui.label(Strings.AVATAR_BLURBS[pick], Ui.FONT_SMALL, Ui.MUTED))
	body.add_child(Ui.label(Strings.AVATAR_LOOKS, Ui.FONT_SMALL, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT))
	var grid: GridContainer = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", Ui.SPACE_S)
	grid.add_theme_constant_override("v_separation", Ui.SPACE_S)
	var focus: Control = null
	for i: int in CharacterLook.AVATAR_COUNT:
		var tile: Button = _avatar_tile(i, colour, i == pick, then, first)
		grid.add_child(tile)
		if i == focus_look:
			focus = tile
	body.add_child(grid)
	body.add_child(Ui.label(Strings.AVATAR_COLOURS, Ui.FONT_SMALL, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT))
	var swatches: HFlowContainer = HFlowContainer.new()
	swatches.add_theme_constant_override("h_separation", Ui.SPACE_S)
	swatches.add_theme_constant_override("v_separation", Ui.SPACE_S)
	for i: int in CharacterLook.AVATAR_COLORS.size():
		var sw: Button = _swatch(i, i == colour, then, first)
		swatches.add_child(sw)
		if i == focus_colour:
			focus = sw
	body.add_child(swatches)
	scroll.add_child(body)
	box.add_child(scroll)
	var done: Button = Ui.button(Strings.AVATAR_CONTINUE if first else Strings.AVATAR_DONE, func() -> void:
		Save.set_value("avatar_chosen", true)
		then.call())
	box.add_child(done)
	_root.add_child(box)
	if focus == null:
		done.grab_focus.call_deferred()
	else:
		focus.grab_focus.call_deferred()
		preview.win.call_deferred()


func _avatar_tile(i: int, colour: int, on: bool, then: Callable, first: bool) -> Button:
	var b: Button = Ui.button("", func() -> void:
		Save.set_value("avatar", i)
		show_avatar(then, first, i, -1), 0.0, Ui.Style.QUIET)
	_mark_selected(b, on, CharacterLook.AVATAR_COLORS[colour])
	b.custom_minimum_size = Vector2(0, AVATAR_TILE + 64.0)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col: VBoxContainer = Ui.vbox(2)
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	var bust: CharacterBust = CharacterBust.new()
	bust.set_look(CharacterLook.avatar(i, colour))
	bust.alive = false
	bust.custom_minimum_size = Vector2(AVATAR_TILE - 20.0, AVATAR_TILE - 20.0)
	bust.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(bust)
	col.add_child(Ui.label(Strings.AVATAR_NAMES[i], Ui.FONT_CAPTION, Ui.TEXT if on else Ui.MUTED))
	for c: Node in col.find_children("*", "Control", true, false):
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(col)
	b.toggle_mode = true
	b.button_pressed = on
	b.accessibility_name = Strings.A11Y_AVATAR % [Strings.AVATAR_NAMES[i], Strings.AVATAR_BLURBS[i]]
	return b


func _swatch(i: int, on: bool, then: Callable, first: bool) -> Button:
	var tint: Color = CharacterLook.AVATAR_COLORS[i]
	var b: Button = Ui.button("", func() -> void:
		Save.set_value("avatar_color", i)
		show_avatar(then, first, -1, i), 0.0, Ui.Style.QUIET)
	b.custom_minimum_size = Vector2(SWATCH, SWATCH)
	for state: String in ["normal", "hover", "pressed", "focus"]:
		var sb: StyleBoxFlat = Ui.box(tint, int(SWATCH * 0.5))
		sb.border_color = Ui.TEXT if on else tint.darkened(0.4)
		sb.set_border_width_all(8 if on else 3)
		if state == "focus":
			sb.bg_color = Color.TRANSPARENT
			sb.border_color = Ui.ECHO
			sb.set_border_width_all(4)
			sb.expand_margin_left = 6
			sb.expand_margin_right = 6
			sb.expand_margin_top = 6
			sb.expand_margin_bottom = 6
		b.add_theme_stylebox_override(state, sb)
	b.toggle_mode = true
	b.button_pressed = on
	b.accessibility_name = Strings.COLOUR_NAMES[i]
	return b


func _mark_selected(b: Button, on: bool, tint: Color) -> void:
	for state: String in ["normal", "hover", "pressed"]:
		var sb: StyleBoxFlat = Ui.box(Ui.PANEL_HI if on else Ui.PANEL, Ui.RADIUS_S)
		sb.border_color = tint if on else Ui.LINE
		sb.set_border_width_all(5 if on else 2)
		b.add_theme_stylebox_override(state, sb)


# --- Results ------------------------------------------------------------------------

func results_body(won: bool, stars: int, text: String) -> Control:
	var view: DuelView = _game as DuelView
	var info: Dictionary = view.result_info() if view != null else {}
	var lv: LevelDef = ladder.levels[_level]
	var rival: DuelistDef = lv.rival
	var box: VBoxContainer = Ui.vbox(Ui.SPACE_S)
	var head: String = Strings.VICTORY if won else (Strings.DRAW if bool(info.get("draw", false)) else Strings.DEFEAT)
	box.add_child(Ui.heading(head, Ui.FONT_BIG, Ui.GOOD if won else Ui.BAD))
	var pair: HBoxContainer = Ui.hbox(Ui.SPACE_M)
	pair.alignment = BoxContainer.ALIGNMENT_CENTER
	var me: CharacterBust = CharacterBust.new()
	me.set_look(CharacterLook.saved_avatar())
	me.toward = Vector2(0, -1)
	me.custom_minimum_size = Vector2(240, 240)
	pair.add_child(me)
	var portrait: RivalPortrait = RivalPortrait.new()
	portrait.setup(rival.color, rival.look)
	portrait.custom_minimum_size = Vector2(240, 240)
	pair.add_child(portrait)
	box.add_child(pair)
	var draw: bool = bool(info.get("draw", false))
	if won:
		me.win.call_deferred()
		portrait.defeated = true
	elif draw:
		me.mood = CharacterBust.Mood.DOWN
		portrait.mood = CharacterBust.Mood.DOWN
	else:
		me.defeated = true
		portrait.win.call_deferred()
	if won:
		var row: StarRow = Ui.stars(0, 110.0)
		row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		row.accessibility_name = Strings.STARS_TOTAL % [stars, 3]
		box.add_child(row)
		_fill_stars(row, stars)
		if bool(info.get("both_down", false)):
			box.add_child(Ui.label(text, Ui.FONT_SMALL, Ui.TEXT))
		elif not info.is_empty():
			box.add_child(_stats(info))
		if lv.boss and bool(info.get("first_win", false)):
			box.add_child(Ui.label(Strings.CHAPTER_CLEARED % Strings.CHAPTER_NAMES[lv.chapter], Ui.FONT_SMALL, Ui.GOLD))
			if lv.chapter + 1 < ladder.chapter_count():
				box.add_child(Ui.label(Strings.CHAPTER_OPENS % Strings.CHAPTER_NAMES[lv.chapter + 1], Ui.FONT_CAPTION, Ui.MUTED))
		_add_shards_line(box, info, true, stars, lv.boss)
		if bool(info.get("first_win", false)) and Save.picked(_level) == "":
			Save.set_offer_pending(_level)
			box.add_child(_offer_picker(_level))
	else:
		box.add_child(Ui.label(text, Ui.FONT, Ui.TEXT))
		_add_shards_line(box, info, false, 0, lv.boss)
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


# --- Cards: rewards and the deck -------------------------------------------------------

## Pays the duel's Shards once and says how many.
func _add_shards_line(box: VBoxContainer, info: Dictionary, won: bool, stars: int, boss: bool) -> void:
	if info.is_empty() or bool(info.get("shards_paid", false)):
		return
	var view: DuelView = _game as DuelView
	if view == null:
		return
	var n: int = CardLevels.pay(won, bool(info.get("first_win", false)), stars, boss)
	view.shards_paid = true
	Save.add_shards(n)
	box.add_child(Ui.label(Strings.SHARDS_EARNED % [n, Save.shards()], Ui.FONT_SMALL, Ui.ECHO))


## Brings old saves into the deck builder and picks the first card of any offer the player
## left without choosing.
func _settle_cards() -> void:
	Save.ensure_cards(ladder)
	var pending: int = Save.offer_pending()
	if pending >= 0 and pending < level_count() and Save.picked(pending) == "":
		Save.pick(ladder, pending, DeckRules.offer(ladder, pending)[0])
	elif pending >= 0:
		Save.set_offer_pending(-1)


func _close_overlay() -> void:
	super()
	var pending: int = Save.offer_pending()
	if pending >= 0:
		_settle_cards()


func _card_row(ids: PackedStringArray, width: float) -> HBoxContainer:
	var row: HBoxContainer = Ui.hbox(Ui.SPACE_S)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for id: String in ids:
		var card: CardWidget = CardWidget.new()
		card.custom_minimum_size = Vector2(width, width * 1.3)
		card.show_face(ladder.book.get_card(CardLevels.tag(id, Save.card_level(id))))
		row.add_child(card)
	return row


## Pick one of three cards after a first win. Leaving the sheet without a pick takes the first.
func _offer_picker(level: int) -> VBoxContainer:
	var box: VBoxContainer = Ui.vbox(Ui.SPACE_XS)
	var head: Label = Ui.label(Strings.PICK_CARD, Ui.FONT_SMALL, Ui.GOLD)
	box.add_child(head)
	var row: HBoxContainer = Ui.hbox(Ui.SPACE_S)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var note: Label = Ui.label(Strings.PICK_NOTE, Ui.FONT_CAPTION, Ui.MUTED)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var cards: Array[CardWidget] = []
	for id: String in DeckRules.offer(ladder, level):
		var card: CardWidget = CardWidget.new()
		card.custom_minimum_size = Vector2(250, 330)
		card.make_hand_card(ladder.book.get_card(CardLevels.tag(id, Save.card_level(id))))
		card.liftable = false
		cards.append(card)
		row.add_child(card)
	for card: CardWidget in cards:
		var pick_id: String = CardLevels.base_id(card.card.id)
		card.tapped.connect(func() -> void:
			if Save.picked(level) != "":
				return
			var out: String = Save.pick(ladder, level, pick_id)
			Sfx.play("star")
			for other: CardWidget in cards:
				other.selected = other == card
				other.modulate.a = 1.0 if other == card else 0.4
				other.mouse_filter = Control.MOUSE_FILTER_IGNORE
				other.focus_mode = Control.FOCUS_NONE
			head.text = Strings.PICKED % card.card.title
			if out != "":
				note.text = Strings.PICKED_SWAP % ladder.book.get_card(out).title
			elif Save.deck(ladder).has(pick_id):
				note.text = Strings.PICKED_DECK
			else:
				note.text = Strings.PICKED_COLLECTION)
	box.add_child(row)
	box.add_child(note)
	return box


## Your deck of 10 to 12 cards, picked from every card you own.
func show_deck(back: Callable) -> void:
	_set_screen("deck")
	_deck_back = back
	var box: VBoxContainer = Ui.vbox(Ui.SPACE_S)
	box.add_child(_top_bar(Strings.DECK, back))
	var cards: PackedStringArray = Save.deck(ladder)
	var have: PackedStringArray = Save.owned(ladder)
	var counts: HBoxContainer = Ui.hbox(Ui.SPACE_M)
	counts.alignment = BoxContainer.ALIGNMENT_CENTER
	counts.add_child(Ui.tag(Strings.DECK_COUNT % [cards.size(), DeckRules.MIN_DECK, DeckRules.MAX_DECK], Ui.FONT, Ui.GOLD, 650))
	counts.add_child(Ui.tag(Strings.SHARDS % Save.shards(), Ui.FONT, Ui.ECHO, 650))
	box.add_child(counts)
	var note: Label = Ui.label(Strings.DECK_NOTE % DeckRules.MAX_COPIES, Ui.FONT_CAPTION, Ui.MUTED)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(note)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list: VBoxContainer = Ui.vbox(Ui.SPACE_XS)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ids: PackedStringArray = PackedStringArray()
	for id: String in have:
		if not ids.has(id):
			ids.append(id)
	var order: Array = Array(ids)
	order.sort_custom(func(a: String, b: String) -> bool:
		var ca: CardDef = ladder.book.get_card(a)
		var cb: CardDef = ladder.book.get_card(b)
		return DuelSummary.ORDER.find(ca.kind) < DuelSummary.ORDER.find(cb.kind) if ca.kind != cb.kind else ca.title < cb.title)
	var first: Button = null
	if EchoPower.is_open(EchoPower.AMPLIFY, Save.rivals_beaten()):
		list.add_child(_powers_panel())
	for id: String in order:
		var row: PanelContainer = _deck_row(id, cards, have)
		list.add_child(row)
		if first == null and row.has_meta("button"):
			first = row.get_meta("button") as Button
	scroll.add_child(list)
	box.add_child(scroll)
	_root.add_child(box)
	if first != null:
		first.grab_focus.call_deferred()


func _deck_row(id: String, cards: PackedStringArray, have: PackedStringArray) -> PanelContainer:
	var lvl: int = Save.card_level(id)
	var card: CardDef = ladder.book.get_card(CardLevels.tag(id, lvl))
	var in_deck: int = DeckRules.count(cards, id)
	var panel: PanelContainer = Ui.panel(Ui.PANEL_HI if in_deck > 0 else Ui.PANEL, Ui.RADIUS_S)
	var row: HBoxContainer = Ui.hbox(Ui.SPACE_S)
	var art: CardArt = CardArt.new()
	art.kind = card.kind
	art.custom_minimum_size = Vector2(REWARD_ART + 20, REWARD_ART + 20)
	art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(art)
	var words: VBoxContainer = Ui.vbox(2)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name_row: HBoxContainer = Ui.hbox(Ui.SPACE_XS)
	name_row.add_child(Ui.tag(card.title, Ui.FONT, KindStyle.color(card.kind).lightened(0.2), 650))
	name_row.add_child(Ui.tag(Strings.CARD_LEVEL % lvl, Ui.FONT_CAPTION, Ui.ECHO if lvl > 1 else Ui.MUTED, 650))
	words.add_child(name_row)
	words.add_child(Ui.label(Strings.CARD_POWERS % [card.play_power, card.echo_power], Ui.FONT_CAPTION, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	var what: Label = Ui.label(card.text, Ui.FONT_CAPTION, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(what)
	words.add_child(Ui.label(Strings.DECK_HAVE % [in_deck, DeckRules.count(have, id)], Ui.FONT_CAPTION, Ui.GOLD if in_deck > 0 else Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT))
	if lvl < CardLevels.MAX:
		var price: int = CardLevels.cost(lvl + 1)
		var nxt: CardDef = ladder.book.get_card(CardLevels.tag(id, lvl + 1))
		var up: Button = Ui.button(Strings.CARD_UPGRADE % [lvl + 1, price], func() -> void:
			if Save.upgrade_card(ladder, id):
				Sfx.play("star")
			show_deck(_deck_back), 0.0, Ui.Style.QUIET)
		up.disabled = Save.shards() < price
		up.custom_minimum_size = Vector2(0, 96)
		up.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		up.accessibility_name = Strings.CARD_UPGRADE_A11Y % [card.title, lvl + 1, price, nxt.play_power, nxt.echo_power]
		words.add_child(up)
	else:
		words.add_child(Ui.label(Strings.CARD_TOP, Ui.FONT_CAPTION, Ui.ECHO, HORIZONTAL_ALIGNMENT_LEFT))
	row.add_child(words)
	var minus: Button = Ui.button("-", func() -> void:
		var now: PackedStringArray = Save.deck(ladder)
		if DeckRules.can_remove(now, id):
			now.remove_at(now.rfind(id))
			Save.set_deck(now)
			Sfx.play("tap")
		show_deck(_deck_back), 130.0, Ui.Style.SECONDARY)
	minus.disabled = not DeckRules.can_remove(cards, id)
	minus.accessibility_name = Strings.DECK_REMOVE % card.title
	minus.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var plus: Button = Ui.button("+", func() -> void:
		var now: PackedStringArray = Save.deck(ladder)
		if DeckRules.can_add(now, Save.owned(ladder), id):
			now.append(id)
			Save.set_deck(now)
			Sfx.play("tap")
		show_deck(_deck_back), 130.0, Ui.Style.SECONDARY)
	plus.disabled = not DeckRules.can_add(cards, have, id)
	plus.accessibility_name = Strings.DECK_ADD % card.title
	plus.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(minus)
	row.add_child(plus)
	panel.add_child(Ui.margin(row, Ui.SPACE_XS))
	if not plus.disabled:
		panel.set_meta("button", plus)
	elif not minus.disabled:
		panel.set_meta("button", minus)
	return panel


## Pick and level the Echo Power you bring into duels.
func _powers_panel() -> PanelContainer:
	var panel: PanelContainer = Ui.panel(Ui.PANEL, Ui.RADIUS_S)
	var box: VBoxContainer = Ui.vbox(Ui.SPACE_XS)
	box.add_child(Ui.tag(Strings.ECHO_POWER, Ui.FONT, Ui.ECHO, 650))
	var note: Label = Ui.label(Strings.POWER_NOTE, Ui.FONT_CAPTION, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(note)
	var beaten: int = Save.rivals_beaten()
	for k: int in EchoPower.COUNT:
		var kind: int = k
		var open: bool = EchoPower.is_open(k, beaten)
		var lvl: int = Save.power_level(k)
		var row: HBoxContainer = Ui.hbox(Ui.SPACE_S)
		var words: VBoxContainer = Ui.vbox(2)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var head: HBoxContainer = Ui.hbox(Ui.SPACE_XS)
		head.add_child(Ui.tag(Strings.POWERS[k], Ui.FONT_SMALL, Ui.TEXT if open else Ui.MUTED, 650))
		if open:
			head.add_child(Ui.tag(Strings.POWER_LEVEL % [lvl, EchoPower.need(lvl)], Ui.FONT_CAPTION, Ui.ECHO, 600))
		words.add_child(head)
		var text: String = Strings.POWER_TEXT[k] if open else Strings.POWER_LOCKED % EchoPower.UNLOCK[k]
		if open:
			text += " " + Strings.POWER_TOP[k]
		var what: Label = Ui.label(text, Ui.FONT_CAPTION, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
		what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.add_child(what)
		if open and lvl < EchoPower.MAX:
			var price: int = EchoPower.cost(lvl + 1)
			var up: Button = Ui.button(Strings.POWER_UPGRADE % [lvl + 1, price], func() -> void:
				if Save.upgrade_power(kind):
					Sfx.play("star")
				show_deck(_deck_back), 0.0, Ui.Style.QUIET)
			up.disabled = Save.shards() < price
			up.custom_minimum_size = Vector2(0, 96)
			up.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			words.add_child(up)
		row.add_child(words)
		var in_use: bool = Save.power_pick() == k
		var pick: Button = Ui.button(Strings.POWER_PICKED if in_use else Strings.POWER_PICK, func() -> void:
			Save.set_power_pick(kind)
			Sfx.play("tap")
			show_deck(_deck_back), 200.0, Ui.Style.PRIMARY if in_use else Ui.Style.SECONDARY)
		pick.disabled = in_use or not open
		pick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(pick)
		box.add_child(row)
	panel.add_child(Ui.margin(box, Ui.SPACE_S))
	return panel


# --- Challenges: daily duel and Gauntlet ----------------------------------------------------

func _newest() -> int:
	var next: int = Save.next_level(level_count())
	return next if next >= 0 else level_count() - 1


## The daily duel and the Gauntlet.
func show_challenges() -> void:
	_mode = "ladder"
	_set_screen("challenges")
	var box: VBoxContainer = Ui.vbox(Ui.SPACE_S)
	box.add_child(_top_bar(Strings.CHALLENGES, show_title))
	box.add_child(Ui.tag(Strings.SHARDS % Save.shards(), Ui.FONT, Ui.ECHO, 650))
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list: VBoxContainer = Ui.vbox(Ui.SPACE_S)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var first: Button = null

	var day: int = DailyDuel.today()
	var daily: PanelContainer = Ui.panel(Ui.PANEL, Ui.RADIUS_S)
	var dbox: VBoxContainer = Ui.vbox(Ui.SPACE_XS)
	dbox.add_child(Ui.tag(Strings.DAILY_DUEL, Ui.FONT, Ui.GOLD, 650))
	var pick: int = Save.daily_pick(day, _newest())
	var rival: DuelistDef = ladder.levels[pick].rival
	var row: HBoxContainer = Ui.hbox(Ui.SPACE_S)
	var portrait: RivalPortrait = RivalPortrait.new()
	portrait.setup(rival.color, rival.look)
	portrait.custom_minimum_size = Vector2(LADDER_PORTRAIT, LADDER_PORTRAIT)
	row.add_child(portrait)
	var words: VBoxContainer = Ui.vbox(4)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(Ui.tag(Strings.DAILY_VS % [pick + 1, rival.title], Ui.FONT_SMALL, rival.color.lightened(0.3), 650))
	var won: bool = Save.daily_won_today(day)
	var next_streak: int = DailyDuel.streak_after(int(Save.get_value("daily_won", -1)), int(Save.get_value("daily_streak", 0)), day)
	var dnote: Label = Ui.label(Strings.DAILY_WON if won else Strings.DAILY_NOTE % DailyDuel.pay(next_streak), Ui.FONT_CAPTION, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	dnote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(dnote)
	words.add_child(Ui.label(Strings.DAILY_STREAK % Save.daily_streak(day), Ui.FONT_CAPTION, Ui.GOLD, HORIZONTAL_ALIGNMENT_LEFT))
	row.add_child(words)
	dbox.add_child(row)
	var play: Button = Ui.button(Strings.DAILY_AGAIN if won else Strings.DAILY_PLAY, func() -> void:
		_mode = "daily"
		start_game(pick), 0.0, Ui.Style.SECONDARY if won else Ui.Style.PRIMARY)
	dbox.add_child(play)
	first = play
	daily.add_child(Ui.margin(dbox, Ui.SPACE_S))
	list.add_child(daily)

	var gaunt: PanelContainer = Ui.panel(Ui.PANEL, Ui.RADIUS_S)
	var gbox: VBoxContainer = Ui.vbox(Ui.SPACE_XS)
	gbox.add_child(Ui.tag(Strings.GAUNTLET, Ui.FONT, Ui.GOLD, 650))
	var run: Dictionary = Save.gauntlet()
	var count: int = (run["rivals"] as Array).size() if run.has("rivals") else Gauntlet.length(Save.gauntlet_best())
	var gnote: Label = Ui.label(Strings.GAUNTLET_NOTE % [count, Gauntlet.REST, Gauntlet.HEAL, Gauntlet.PAY_PER_WIN, Gauntlet.CLEAR_BONUS], Ui.FONT_CAPTION, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	gnote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gbox.add_child(gnote)
	gbox.add_child(Ui.label(Strings.GAUNTLET_BEST % [Save.gauntlet_best(), maxi(count, Save.gauntlet_best())], Ui.FONT_CAPTION, Ui.GOLD, HORIZONTAL_ALIGNMENT_LEFT))
	if not Gauntlet.is_open(Save.rivals_beaten()):
		gbox.add_child(Ui.label(Strings.GAUNTLET_LOCKED % Gauntlet.OPEN_AFTER, Ui.FONT_SMALL, Ui.MUTED))
	else:
		if run.is_empty():
			gbox.add_child(Ui.button(Strings.GAUNTLET_START, _start_gauntlet, 0.0, Ui.Style.SECONDARY))
		elif bool(run.get("boon_pending", false)):
			gbox.add_child(Ui.label(Strings.GAUNTLET_STEP % [int(run["step"]), count, int(run["hp"])], Ui.FONT_SMALL, Ui.TEXT))
			gbox.add_child(_boon_picker(run))
		else:
			gbox.add_child(Ui.label(Strings.GAUNTLET_STEP % [int(run["step"]), count, int(run["hp"])], Ui.FONT_SMALL, Ui.TEXT))
			gbox.add_child(Ui.button(Strings.GAUNTLET_CONTINUE % [int(run["step"]) + 1, count], _next_gauntlet_duel, 0.0, Ui.Style.PRIMARY))
	gaunt.add_child(Ui.margin(gbox, Ui.SPACE_S))
	list.add_child(gaunt)

	scroll.add_child(list)
	box.add_child(scroll)
	_root.add_child(box)
	first.grab_focus.call_deferred()


func _start_gauntlet() -> void:
	var seed_value: int = int(Time.get_unix_time_from_system()) % 1000000
	var picks: PackedInt32Array = Gauntlet.rivals(seed_value, Save.rivals_beaten(), Gauntlet.length(Save.gauntlet_best()))
	Save.set_gauntlet({
		"seed": seed_value,
		"rivals": Array(picks),
		"step": 0,
		"hp": ladder.player_hp,
		"deck": Array(Save.duel_deck(ladder)),
		"boon_pending": false,
	})
	_next_gauntlet_duel()


func _next_gauntlet_duel() -> void:
	var run: Dictionary = Save.gauntlet()
	if run.is_empty():
		show_challenges()
		return
	_mode = "gauntlet"
	start_game(int((run["rivals"] as Array)[int(run["step"])]))


## Three boon buttons. Taking one saves it into the run and starts the next duel.
func _boon_picker(run: Dictionary) -> VBoxContainer:
	var box: VBoxContainer = Ui.vbox(Ui.SPACE_XS)
	box.add_child(Ui.label(Strings.BOON_HEAD, Ui.FONT_SMALL, Ui.GOLD))
	var deck: PackedStringArray = PackedStringArray(run["deck"])
	for boon: Dictionary in Gauntlet.boons(ladder, int(run["seed"]), int(run["step"]), deck, Save.rivals_beaten()):
		var text: String = ""
		match int(boon["boon"]):
			Gauntlet.Boon.CARD:
				text = Strings.BOON_CARD % ladder.book.get_card(str(boon["id"])).title
			Gauntlet.Boon.LEVEL:
				text = Strings.BOON_LEVEL % ladder.book.get_card(str(boon["id"])).title
			Gauntlet.Boon.HEAL:
				text = Strings.BOON_HEAL % Gauntlet.HEAL
		var taken: Dictionary = boon
		box.add_child(Ui.button(text, func() -> void:
			var now: Dictionary = Save.gauntlet()
			if now.is_empty() or not bool(now.get("boon_pending", false)):
				return
			var cards: PackedStringArray = PackedStringArray(now["deck"])
			now["hp"] = Gauntlet.apply(ladder, taken, cards, int(now["hp"]), ladder.player_hp)
			now["deck"] = Array(cards)
			now["boon_pending"] = false
			Save.set_gauntlet(now)
			_close_overlay()
			_next_gauntlet_duel(), 0.0, Ui.Style.SECONDARY))
	return box


## Result sheets for the daily duel and the Gauntlet. Ladder duels use the shell's sheet.
func _on_finished(won: bool, stars: int, text: String) -> void:
	if _mode == "ladder":
		super(won, stars, text)
		return
	Sfx.play("win" if won else "lose")
	Sfx.pattern("win" if won else "lose")
	var view: DuelView = _game as DuelView
	var box: VBoxContainer = Ui.vbox(Ui.SPACE_S)
	box.add_child(Ui.heading(Strings.VICTORY if won else Strings.DEFEAT, Ui.FONT_BIG, Ui.GOOD if won else Ui.BAD))
	var focus: Button = null
	if _mode == "daily":
		box.add_child(Ui.label(Strings.DAILY_DUEL, Ui.FONT_SMALL, Ui.MUTED))
		var day: int = DailyDuel.today()
		var n: int = Save.win_daily(day) if won else CardLevels.LOSS
		if not won:
			Save.add_shards(n)
		if n > 0:
			box.add_child(Ui.label(Strings.SHARDS_EARNED % [n, Save.shards()], Ui.FONT_SMALL, Ui.ECHO))
		if won:
			box.add_child(Ui.label(Strings.DAILY_STREAK % Save.daily_streak(day), Ui.FONT_SMALL, Ui.GOLD))
		focus = Ui.button(Strings.CHALLENGES, func() -> void:
			_close_overlay()
			show_challenges())
		box.add_child(focus)
		box.add_child(Ui.button(Strings.RETRY if won else Strings.TRY_AGAIN, func() -> void:
			_close_overlay()
			start_game(_level), 0.0, Ui.Style.SECONDARY))
	else:
		var run: Dictionary = Save.gauntlet()
		var step: int = int(run.get("step", 0))
		var count: int = (run["rivals"] as Array).size() if run.has("rivals") else Gauntlet.LENGTH
		if won and step + 1 < count:
			run["step"] = step + 1
			run["hp"] = Gauntlet.rest(view.duel.sides[0].hp, ladder.player_hp) if view != null else int(run["hp"])
			run["boon_pending"] = true
			Save.set_gauntlet(run)
			box.add_child(Ui.label(Strings.GAUNTLET_STEP % [step + 1, count, int(run["hp"])], Ui.FONT_SMALL, Ui.TEXT))
			box.add_child(_boon_picker(run))
		else:
			var wins: int = step + (1 if won else 0)
			var longer: bool = Gauntlet.length(Save.gauntlet_best()) < Gauntlet.LENGTH
			var n: int = Save.end_gauntlet(wins, count)
			box.add_child(Ui.label(Strings.GAUNTLET_CLEARED if won else Strings.GAUNTLET_OVER % [wins, count], Ui.FONT, Ui.GOLD if won else Ui.TEXT))
			if longer and Gauntlet.length(Save.gauntlet_best()) == Gauntlet.LENGTH:
				box.add_child(Ui.label(Strings.GAUNTLET_LONGER % Gauntlet.LENGTH, Ui.FONT_SMALL, Ui.TEXT))
			box.add_child(Ui.label(Strings.SHARDS_EARNED % [n, Save.shards()], Ui.FONT_SMALL, Ui.ECHO))
			focus = Ui.button(Strings.CHALLENGES, func() -> void:
				_close_overlay()
				show_challenges())
			box.add_child(focus)
	_show_overlay(box).set_meta("results", true)
	if focus != null:
		focus.grab_focus.call_deferred()
