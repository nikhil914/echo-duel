class_name Shell
extends Control
## Base main scene: title, level list, settings, game host, pause, results and back
## handling. Each app extends this and overrides the hooks in the first block.

const TOP_SAFE: int = 90
const LEVEL_COLUMNS: int = 4
const LEVEL_TILE: int = 210
const SHEET_W: int = 900

var _root: MarginContainer
var _overlay: Control
var _screen: String = ""
var _level: int = 0
var _game: Control
var _backdrop: Control


func app_title() -> String:
	return ""


func tagline() -> String:
	return ""


func accent() -> Color:
	return Ui.ACCENT


func level_count() -> int:
	return 0


func level_name(level: int) -> String:
	return "Level %d" % (level + 1)


## Returns a Control with signal finished(won: bool, stars: int, text: String). It may
## also have signal pause_requested, in which case it draws its own top bar.
func make_game(_level_index: int) -> Control:
	return Control.new()


## Drawn mark shown above the title, or null.
func make_logo() -> Control:
	return null


## Full-screen layer behind every screen, or null for a flat colour.
func make_backdrop() -> Control:
	return null


## Adds lines under the title, for example a best score.
func title_extras(_box: VBoxContainer) -> void:
	pass


## Adds rows to the settings screen above the credits and privacy rows.
func settings_extras(_box: VBoxContainer) -> void:
	pass


## Body of the results sheet between the heading and the buttons.
func results_body(won: bool, stars: int, text: String) -> Control:
	var box: VBoxContainer = Ui.vbox(Ui.GAP)
	if won and stars > 0:
		var row: StarRow = Ui.stars(stars, 110.0)
		row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(row)
	if text != "":
		box.add_child(Ui.label(text, Ui.FONT, Ui.TEXT))
	return box


## Lines for the credits screen.
func credits() -> Array[String]:
	return Strings.CREDITS_LINES


func play_label() -> String:
	return Strings.PLAY


func _ready() -> void:
	theme = Ui.theme(accent())
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg: ColorRect = ColorRect.new()
	bg.color = Ui.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_backdrop = make_backdrop()
	if _backdrop != null:
		_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
		_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_backdrop)
	_root = MarginContainer.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "bottom"]:
		_root.add_theme_constant_override("margin_" + side, Ui.PAD)
	_root.add_theme_constant_override("margin_top", TOP_SAFE)
	add_child(_root)
	show_title()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		go_back()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		go_back()
		get_viewport().set_input_as_handled()


func go_back() -> void:
	if _overlay != null:
		var was_results: bool = _overlay.has_meta("results")
		_close_overlay()
		if was_results:
			_leave_game()
		return
	match _screen:
		"game":
			if _game != null and _game.has_signal("pause_requested"):
				show_pause()
			else:
				_leave_game()
		"credits", "privacy":
			show_settings()
		"levels", "settings":
			show_title()
		_:
			_ask_quit()


func show_title() -> void:
	_set_screen("title")
	var box: VBoxContainer = Ui.vbox(Ui.SPACE_S)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	var top: HBoxContainer = Ui.hbox()
	top.add_child(Ui.spacer())
	top.add_child(Ui.icon_button(Icon.Glyph.GEAR, Strings.SETTINGS, show_settings))
	box.add_child(top)
	box.add_child(Ui.spacer())
	var logo: Control = make_logo()
	if logo != null:
		logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(logo)
	box.add_child(Ui.heading(app_title(), Ui.FONT_HUGE, Ui.TEXT))
	box.add_child(Ui.label(tagline(), Ui.FONT, Ui.MUTED))
	box.add_child(Ui.spacer())
	title_extras(box)
	_root.add_child(box)
	var first: Button = _first_button(box)
	if first != null:
		first.grab_focus.call_deferred()


func _first_button(node: Node) -> Button:
	for c: Node in node.get_children():
		if c is Button and (c as Button).text != "":
			return c
		var inner: Button = _first_button(c)
		if inner != null:
			return inner
	return null


func show_levels() -> void:
	_set_screen("levels")
	var box: VBoxContainer = Ui.vbox()
	box.add_child(_top_bar(Strings.RIVALS, show_title))
	box.add_child(Ui.label(Strings.STARS_TOTAL % [Save.total_stars(), level_count() * 3], Ui.FONT, Ui.GOLD))
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var grid: GridContainer = GridContainer.new()
	grid.columns = LEVEL_COLUMNS
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", Ui.GAP)
	grid.add_theme_constant_override("v_separation", Ui.GAP)
	for i: int in level_count():
		var tile: Button = Button.new()
		tile.custom_minimum_size = Vector2(LEVEL_TILE, LEVEL_TILE)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.disabled = not Save.is_unlocked(i)
		tile.text = str(i + 1)
		var idx: int = i
		tile.pressed.connect(func() -> void:
			Sfx.play("tap")
			start_game(idx))
		grid.add_child(tile)
	scroll.add_child(grid)
	box.add_child(scroll)
	_root.add_child(box)


func show_settings() -> void:
	_set_screen("settings")
	var box: VBoxContainer = Ui.vbox(Ui.SPACE_XS)
	box.add_child(_top_bar(Strings.SETTINGS, show_title))
	box.add_child(Ui.gap(Ui.SPACE_S))
	box.add_child(Ui.toggle_row(Strings.SOUND, "", "sound", true))
	box.add_child(Ui.toggle_row(Strings.VIBRATION, "", "haptics", true, func(on: bool) -> void:
		if on:
			Sfx.buzz(30)))
	box.add_child(Ui.toggle_row(Strings.REDUCE_MOTION, Strings.REDUCE_MOTION_SUB, "reduce_motion", false, func(_on: bool) -> void:
		_on_motion_changed()))
	settings_extras(box)
	box.add_child(_divider())
	box.add_child(_link_row(Strings.CREDITS, show_credits))
	box.add_child(_link_row(Strings.PRIVACY, show_privacy))
	box.add_child(Ui.spacer())
	var version: String = str(ProjectSettings.get_setting("application/config/version", ""))
	box.add_child(Ui.label(Strings.VERSION_LINE % [app_title(), version], Ui.FONT_CAPTION, Ui.MUTED))
	_root.add_child(box)


func show_credits() -> void:
	_text_screen("credits", Strings.CREDITS, credits())


func show_privacy() -> void:
	_text_screen("privacy", Strings.PRIVACY, [Strings.PRIVACY_TEXT])


func _text_screen(name: String, title: String, lines: Array[String]) -> void:
	_set_screen(name)
	var box: VBoxContainer = Ui.vbox(Ui.SPACE_M)
	box.add_child(_top_bar(title, show_settings))
	for line: String in lines:
		box.add_child(Ui.label(line, Ui.FONT, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	_root.add_child(box)


func _on_motion_changed() -> void:
	pass


func _link_row(text: String, on_press: Callable) -> Button:
	var b: Button = Ui.button(text, on_press, 0.0, Ui.Style.QUIET)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_color_override("font_color", Ui.TEXT)
	b.add_theme_font_override("font", Ui.font(500))
	return b


func _divider() -> Control:
	var line: ColorRect = ColorRect.new()
	line.color = Ui.LINE
	line.custom_minimum_size = Vector2(0, 3)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


func start_game(level: int) -> void:
	_set_screen("game")
	_level = level
	var box: VBoxContainer = Ui.vbox()
	_game = make_game(level)
	if not _game.has_signal("pause_requested"):
		var title: String = level_name(level) if level_count() > 0 else app_title()
		box.add_child(_top_bar(title, _leave_game))
	else:
		_game.connect("pause_requested", show_pause)
	_game.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_game.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_game.connect("finished", _on_finished)
	box.add_child(_game)
	_root.add_child(box)


func _leave_game() -> void:
	if level_count() > 0:
		show_levels()
	else:
		show_title()


## Pause sheet. Extra rows come from pause_extras().
func show_pause() -> void:
	if _overlay != null:
		return
	var box: VBoxContainer = Ui.vbox(Ui.SPACE_S)
	box.add_child(Ui.heading(Strings.PAUSED, Ui.FONT_BIG))
	var resume: Button = Ui.button(Strings.RESUME, _close_overlay)
	box.add_child(resume)
	pause_extras(box)
	box.add_child(Ui.button(Strings.RESTART_DUEL, func() -> void:
		_close_overlay()
		start_game(_level), 0.0, Ui.Style.SECONDARY))
	box.add_child(Ui.button(Strings.LEAVE_DUEL, _confirm_leave, 0.0, Ui.Style.QUIET))
	_show_overlay(box)
	resume.grab_focus.call_deferred()


func pause_extras(_box: VBoxContainer) -> void:
	pass


func _confirm_leave() -> void:
	var box: VBoxContainer = Ui.vbox(Ui.SPACE_S)
	box.add_child(Ui.label(Strings.LEAVE_CONFIRM, Ui.FONT_TITLE, Ui.TEXT))
	var stay: Button = Ui.button(Strings.STAY, _close_overlay)
	box.add_child(stay)
	box.add_child(Ui.button(Strings.LEAVE, func() -> void:
		_close_overlay()
		_leave_game(), 0.0, Ui.Style.SECONDARY))
	_show_overlay(box)
	stay.grab_focus.call_deferred()


func _on_finished(won: bool, stars: int, text: String) -> void:
	if won and level_count() > 0:
		Save.set_stars(_level, stars)
	Sfx.play("win" if won else "lose")
	Sfx.pattern("win" if won else "lose")
	var box: VBoxContainer = Ui.vbox(Ui.SPACE_S)
	box.add_child(results_body(won, stars, text))
	box.add_child(Ui.gap(Ui.SPACE_XS))
	var has_next: bool = won and level_count() > 0 and _level + 1 < level_count()
	var focus: Button = null
	if has_next:
		focus = Ui.button(Strings.NEXT_RIVAL, func() -> void:
			_close_overlay()
			next_level(_level + 1))
		box.add_child(focus)
	var again: Button = Ui.button(Strings.RETRY if won else Strings.TRY_AGAIN, func() -> void:
		_close_overlay()
		start_game(_level), 0.0, Ui.Style.SECONDARY if has_next else Ui.Style.PRIMARY)
	box.add_child(again)
	box.add_child(Ui.button(Strings.RIVALS, func() -> void:
		_close_overlay()
		_leave_game(), 0.0, Ui.Style.QUIET))
	_show_overlay(box).set_meta("results", true)
	(focus if focus != null else again).grab_focus.call_deferred()


## Opens the next level; games with an intro screen override this.
func next_level(level: int) -> void:
	start_game(level)


func _ask_quit() -> void:
	var box: VBoxContainer = Ui.vbox(Ui.SPACE_S)
	box.add_child(Ui.heading(Strings.QUIT_TITLE % app_title(), Ui.FONT_TITLE))
	var stay: Button = Ui.button(Strings.KEEP_PLAYING, _close_overlay)
	box.add_child(stay)
	box.add_child(Ui.button(Strings.QUIT, func() -> void: get_tree().quit(), 0.0, Ui.Style.SECONDARY))
	_show_overlay(box)
	stay.grab_focus.call_deferred()


func _show_overlay(content: Control) -> Control:
	_close_overlay()
	_hold_game(true)
	var shade: ColorRect = ColorRect.new()
	shade.color = Ui.SHADE
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	var sheet: PanelContainer = Ui.panel(Ui.PANEL, Ui.RADIUS * 2)
	var sb: StyleBoxFlat = sheet.get_theme_stylebox("panel") as StyleBoxFlat
	sb.border_color = Ui.LINE
	sb.set_border_width_all(3)
	sheet.custom_minimum_size = Vector2(SHEET_W, 0)
	sheet.add_child(Ui.margin(content, Ui.SPACE_L))
	center.add_child(sheet)
	shade.add_child(center)
	add_child(shade)
	_overlay = shade
	# Wrapped labels report a tall minimum size until they get their width, which
	# leaves the centre stretched past the screen; refit it whenever that settles.
	center.minimum_size_changed.connect(_refit.bind(center), CONNECT_DEFERRED)
	shade.modulate.a = 0.0
	var t: Tween = create_tween().set_parallel()
	t.tween_property(shade, "modulate:a", 1.0, Ui.FAST)
	if not Ui.reduce_motion():
		center.position.y = 80.0
		t.tween_property(center, "position:y", 0.0, Ui.NORMAL).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	return shade


func _refit(center: Control) -> void:
	if is_instance_valid(center):
		var y: float = center.position.y
		center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		center.position.y = y


func _close_overlay() -> void:
	if _overlay != null:
		_overlay.queue_free()
		_overlay = null
	_hold_game(false)


## Freezes the game's tweens and timers while a sheet covers it.
func _hold_game(on: bool) -> void:
	if _game != null and is_instance_valid(_game):
		_game.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT


func _set_screen(name: String) -> void:
	_close_overlay()
	_screen = name
	_game = null
	Ui.clear(_root)


func _top_bar(title: String, on_back: Callable) -> HBoxContainer:
	var bar: HBoxContainer = Ui.hbox(Ui.SPACE_XS)
	bar.add_child(Ui.icon_button(Icon.Glyph.BACK, Strings.BACK, on_back))
	var l: Label = Ui.heading(title, Ui.FONT_TITLE, Ui.TEXT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(l)
	var pad: Control = Control.new()
	pad.custom_minimum_size = Vector2(Ui.ICON_BUTTON, 0)
	bar.add_child(pad)
	return bar
