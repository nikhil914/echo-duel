class_name DuelView
extends Control
## Duel screen: top bar, rival on top, echo tracks around the clash area, the player's
## hand at the bottom. A round is played in one go by the rules, then replayed here
## event by event from the returned list so the player can follow it.

signal finished(won: bool, stars: int, text: String)
signal pause_requested
signal help_requested

const REVEAL_TIME: float = 0.45
## Largest screen shake, for a hit of BIG_HIT or more; smaller hits shake less.
const SHAKE: float = 18.0
const SHAKE_MIN: float = 0.35
const END_PAUSE: float = 1.3
const COACH_PULSE: float = 1.6
const FORECAST_ICON: float = 52.0
const RIVAL_BUST: float = 190.0
const PLAYER_BUST: float = 150.0
## Damage at which a hit staggers a bust as hard as it goes.
const BIG_HIT: float = 8.0
## Echo ghosts: size against the bust for the newest echo, minus this much per age step.
const GHOST_NEW: float = 1.25
const GHOST_AGE: float = 0.15
const GHOST_ALPHA: float = 0.75
## Ghosts are lit up past white so they read as light, not shadow.
const GHOST_TINT: Color = Color(1.5, 1.35, 2.1)
const INTRO_SLIDE: float = 0.45
const INTRO_TIME: float = 1.2
const FLY_TIME: float = 0.2
## Freeze before a knockout plays out.
const KO_HOLD: float = 0.2
const EMBER: Color = Color("#ff9a3c")

var ladder: LadderDef
var rival: DuelistDef
var level_def: LevelDef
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
var _first_win: bool = false
## Set once the result sheet has paid this duel's Shards.
var shards_paid: bool = false
## False for Gauntlet and daily duels, which save no stars and give no first-win card.
var ladder_duel: bool = true
var _tally: Dictionary = {}
var _coaching: bool = false
var _coach_clock: float = 0.0

# Board numbers as shown while a round replays; synced to the duel afterwards.
var _hp: Array[int] = [0, 0]
var _guard: Array[int] = [0, 0]
var _charge: Array[int] = [0, 0]
var _events: Array[Dictionary] = []
var _slot_of: Array[int] = []
var _hush_queue: Array[Array] = [[], []]
var _round_cards: Array[CardDef] = [null, null]

var _frame: VBoxContainer
var _body: Control
var _main: VBoxContainer
var _stage: Control
var _fx: Control
var _pulses: RingLayer
var _backdrop: RingLayer
var _blocker: Control
var _portrait: RivalPortrait
var _avatar: CharacterBust
var _bars: Array[HpBar] = [null, null]
var _guard_badges: Array[HBoxContainer] = [null, null]
var _charge_badges: Array[HBoxContainer] = [null, null]
var _tracks: Array[EchoTrack] = [null, null]
var _clash_cards: Array[CardWidget] = [null, null]
var _round_label: Label
var _callout: Label
var _forecast: HBoxContainer
var _forecast_row: VBoxContainer
var _coach: PanelContainer
var _coach_label: Label
var _hand_row: HBoxContainer
var _hand: Array[CardWidget] = []
var _play: Button
var _power_btn: Button
var _seq: Tween
var _fx_tweens: Array[Tween] = []
var _battle: FxLayer
var _beats: Array[Dictionary] = []
var _flashes: FxPlan.FlashGate = FxPlan.FlashGate.new()
## Event index to its beat, and to the ghost acting it out, for the round being shown.
var _beat_of: Dictionary = {}
var _ghosts: Dictionary = {}
var _intro: Tween


func setup(ladder_def: LadderDef, level_index: int, seed_value: int, deck: PackedStringArray = PackedStringArray()) -> void:
	ladder = ladder_def
	level = level_index
	level_def = ladder.levels[level]
	rival = level_def.rival
	duel = ladder.new_duel(level, Strings.YOU, seed_value, deck)
	ai_rng.seed = seed_value + 1


## Starts the duel with less health, for a Gauntlet run that carries health over.
func set_start_hp(hp: int) -> void:
	duel.sides[0].hp = clampi(hp, 1, duel.sides[0].max_hp)


func is_busy() -> bool:
	return _busy


func hand_size() -> int:
	return _hand.size()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame = Ui.vbox(Ui.SPACE_XS)
	_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.minimum_size_changed.connect(update_minimum_size)
	add_child(_frame)
	_frame.add_child(_build_top_bar())
	_body = Control.new()
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_frame.add_child(_body)
	_backdrop = RingLayer.new()
	_backdrop.tint = rival.color.lerp(Ui.ACCENT, 0.5)
	_backdrop.ambient = true
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_body.add_child(_backdrop)
	_stage = Control.new()
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_body.add_child(_stage)
	_main = Ui.vbox(14)
	_main.set_anchors_preset(Control.PRESET_FULL_RECT)
	_main.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_main.minimum_size_changed.connect(func() -> void: _body.custom_minimum_size = _main.get_combined_minimum_size())
	_stage.add_child(_main)
	_main.add_child(_build_rival_header())
	_tracks[1] = EchoTrack.new()
	_tracks[1].above_centre = true
	_main.add_child(_tracks[1])
	_main.add_child(_build_clash())
	_tracks[0] = EchoTrack.new()
	_main.add_child(_tracks[0])
	_main.add_child(_build_player_row())
	_main.add_child(_build_forecast())
	_main.add_child(_build_coach())
	_hand_row = Ui.hbox(14)
	_main.add_child(_hand_row)
	_play = Ui.button(Strings.PICK_A_CARD, commit)
	_main.add_child(_play)
	_fx = Control.new()
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	_body.add_child(_fx)
	_battle = FxLayer.new()
	_battle.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fx.add_child(_battle)
	_pulses = RingLayer.new()
	_pulses.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fx.add_child(_pulses)
	_blocker = Control.new()
	_blocker.set_anchors_preset(Control.PRESET_FULL_RECT)
	_blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	_blocker.visible = false
	_blocker.gui_input.connect(_on_blocker_input)
	_body.add_child(_blocker)
	for i: int in 2:
		var s: Side = duel.sides[i]
		_hp[i] = s.hp
		_bars[i].setup(s.hp, s.max_hp)
		_tracks[i].show_ids(ladder.book, s.echoes)
		_set_badges(i)
	_coaching = not bool(Save.get_value("tutorial_done", false))
	_set_round_label()
	var twists: Array[int] = level_def.twists()
	if twists.is_empty():
		_set_callout(Strings.OPENING, Ui.TEXT)
	else:
		_set_callout(TwistInfo.line(level_def, twists[0], ladder.book), Ui.GOLD)
	_rebuild_hand()
	_update_forecast()
	_update_coach()
	_update_power()
	_play_intro.call_deferred()


## Both duelists slide in and rings meet between them. Only for show: picking a card
## cuts it short.
func _play_intro() -> void:
	var mode: int = FxPlan.saved_speed()
	if mode == FxPlan.Speed.INSTANT or _busy or not is_inside_tree():
		return
	var speed: float = FxPlan.FAST if mode == FxPlan.Speed.FAST else 1.0
	_portrait.slide_in(1.0, INTRO_SLIDE * speed)
	_avatar.slide_in(-1.0, INTRO_SLIDE * speed)
	_intro = create_tween()
	_intro.tween_interval(INTRO_SLIDE * 0.8 * speed)
	_intro.tween_callback(_intro_rings)
	_intro.tween_interval((INTRO_TIME - INTRO_SLIDE * 0.8) * speed)
	_intro.tween_callback(func() -> void: _intro = null)


func _intro_rings() -> void:
	var mid: Vector2 = (_centre_of(_clash_cards[0]) + _centre_of(_clash_cards[1])) * 0.5
	_battle.implode(mid, Ui.ECHO, 300.0, 3, 0.5)
	_pulses.pulse(mid, rival.color.lerp(Ui.ECHO, 0.5), 320.0, 0.7, 2, 6.0)


func _end_intro() -> void:
	if _intro == null:
		return
	_intro.kill()
	_intro = null
	_portrait.reset_pose()
	_avatar.reset_pose()


func _get_minimum_size() -> Vector2:
	return _frame.get_combined_minimum_size() if _frame != null else Vector2.ZERO


func _process(delta: float) -> void:
	if not _coaching or _busy or Ui.reduce_motion():
		return
	_coach_clock -= delta
	if _coach_clock <= 0.0:
		_coach_clock = COACH_PULSE
		var target: Control = _coach_target()
		if target != null and target.is_visible_in_tree():
			_pulses.pulse(_centre_of(target), Ui.ECHO, 220.0, 0.9, 2, 5.0)


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode >= KEY_1 and key.keycode <= KEY_9:
		var i: int = key.keycode - KEY_1
		if i < _hand.size():
			select_card(i)
			_hand[i].grab_focus()
			get_viewport().set_input_as_handled()
	elif key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER or key.keycode == KEY_SPACE:
		if _busy:
			skip_animation()
		else:
			commit()
		get_viewport().set_input_as_handled()


# --- Layout -------------------------------------------------------------------------

func _build_top_bar() -> HBoxContainer:
	var bar: HBoxContainer = Ui.hbox(Ui.SPACE_XS)
	bar.add_child(Ui.icon_button(Icon.Glyph.PAUSE, Strings.PAUSE, func() -> void: pause_requested.emit()))
	_round_label = Ui.heading("", Ui.FONT, Ui.MUTED)
	_round_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(_round_label)
	bar.add_child(Ui.icon_button(Icon.Glyph.HELP, Strings.HELP, func() -> void: help_requested.emit()))
	return bar


func _build_rival_header() -> HBoxContainer:
	var row: HBoxContainer = Ui.hbox(22)
	_portrait = RivalPortrait.new()
	_portrait.setup(rival.color, rival.look)
	_portrait.custom_minimum_size = Vector2(RIVAL_BUST, RIVAL_BUST)
	_portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_portrait)
	var info: VBoxContainer = Ui.vbox(6)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	var name_row: HBoxContainer = Ui.hbox(14)
	var title: Label = Ui.tag(rival.title, Ui.FONT_TITLE, rival.color.lightened(0.25), 650)
	name_row.add_child(title)
	var epithet: Label = Ui.label(rival.epithet, Ui.FONT_SMALL, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	epithet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	epithet.autowrap_mode = TextServer.AUTOWRAP_OFF
	epithet.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	epithet.custom_minimum_size = Vector2(60, 0)
	name_row.add_child(epithet)
	info.add_child(name_row)
	_bars[1] = HpBar.new()
	_bars[1].who = rival.title
	info.add_child(_bars[1])
	info.add_child(_build_badges(1))
	row.add_child(info)
	return row


func _build_player_row() -> HBoxContainer:
	var row: HBoxContainer = Ui.hbox(22)
	_avatar = CharacterBust.new()
	_avatar.set_look(CharacterLook.saved_avatar())
	_avatar.toward = Vector2(0, -1)
	_avatar.custom_minimum_size = Vector2(PLAYER_BUST, PLAYER_BUST)
	_avatar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_avatar)
	var info: VBoxContainer = Ui.vbox(6)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	var name_row: HBoxContainer = Ui.hbox(18)
	name_row.add_child(Ui.tag(Strings.YOU, Ui.FONT, Ui.TEXT, 650))
	name_row.add_child(_build_badges(0))
	if duel.power[0] != EchoPower.NONE:
		var gap: Control = Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_row.add_child(gap)
		_power_btn = Ui.button("", use_power, 0.0, Ui.Style.SECONDARY)
		_power_btn.custom_minimum_size = Vector2(0, 96)
		_power_btn.add_theme_font_size_override("font_size", Ui.FONT_CAPTION)
		_power_btn.icon = GameArt.POWERS[duel.power[0]]
		_power_btn.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_power_btn.add_theme_constant_override("icon_max_width", 60)
		name_row.add_child(_power_btn)
	info.add_child(name_row)
	_bars[0] = HpBar.new()
	_bars[0].who = Strings.OWNER_YOU
	info.add_child(_bars[0])
	row.add_child(info)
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
	art.custom_minimum_size = Vector2(46, 46)
	art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_child(art)
	var l: Label = Ui.tag("0", 40, KindStyle.color(kind), 650)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.custom_minimum_size = Vector2(44, 0)
	b.add_child(l)
	return b


func _build_clash() -> HBoxContainer:
	var area: HBoxContainer = Ui.hbox(18)
	area.alignment = BoxContainer.ALIGNMENT_CENTER
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	area.add_child(_clash_card(0))
	_callout = Ui.label("", 38, Ui.TEXT)
	_callout.add_theme_font_override("font", Ui.font(550))
	_callout.custom_minimum_size = Vector2(380, 150)
	_callout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_callout.accessibility_live = DisplayServer.LIVE_POLITE
	area.add_child(_callout)
	area.add_child(_clash_card(1))
	return area


func _clash_card(side: int) -> CardWidget:
	var c: CardWidget = CardWidget.new()
	c.compact = true
	c.custom_minimum_size = Vector2(230, 300)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.show_empty()
	_clash_cards[side] = c
	return c


func _build_forecast() -> VBoxContainer:
	_forecast_row = Ui.vbox(4)
	var head: Label = Ui.label(Strings.FORECAST, Ui.FONT_CAPTION, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	_forecast_row.add_child(head)
	_forecast = Ui.hbox(Ui.SPACE_M)
	_forecast.custom_minimum_size = Vector2(0, FORECAST_ICON)
	_forecast_row.add_child(_forecast)
	return _forecast_row


func _build_coach() -> PanelContainer:
	_coach = Ui.panel(Ui.PANEL, Ui.RADIUS_S)
	var sb: StyleBoxFlat = _coach.get_theme_stylebox("panel") as StyleBoxFlat
	sb.border_color = Ui.ECHO
	sb.set_border_width_all(4)
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	_coach_label = Ui.label("", Ui.FONT_SMALL, Ui.TEXT)
	_coach_label.accessibility_live = DisplayServer.LIVE_POLITE
	_coach.add_child(_coach_label)
	_coach.visible = false
	return _coach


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
	for i: int in _hand.size():
		_hand[i].focus_neighbor_left = _hand[i - 1].get_path() if i > 0 else NodePath()
		_hand[i].focus_neighbor_right = _hand[i + 1].get_path() if i + 1 < _hand.size() else NodePath()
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


func _set_round_label() -> void:
	_round_label.text = Strings.ROUND_OF % [mini(duel.round + 1, duel.max_rounds), duel.max_rounds]


func _update_play() -> void:
	var can: bool = not _busy and _selected >= 0 and not duel.is_over()
	_play.disabled = not can
	if can:
		_play.text = Strings.PLAY_CARD % ladder.book.get_card(duel.sides[0].hand[_selected]).title
	else:
		_play.text = Strings.SKIP if _busy and not _ending else Strings.PICK_A_CARD


## The Echo Power button: the meter while it fills, the power's name once it is ready.
func _update_power() -> void:
	if _power_btn == null:
		return
	var kind: int = duel.power[0]
	var name: String = Strings.POWERS[kind]
	var need: int = EchoPower.need(duel.power_level[0])
	if duel.power_used[0]:
		_power_btn.text = Strings.POWER_USED % name
		_power_btn.disabled = true
	elif duel.power_ready(0):
		_power_btn.text = Strings.POWER_READY % name
		_power_btn.disabled = _busy
		Ui.restyle(_power_btn, Ui.Style.PRIMARY)
	else:
		_power_btn.text = Strings.POWER_METER % [name, mini(duel.meter[0], need), need]
		_power_btn.disabled = true
	_power_btn.accessibility_name = Strings.POWER_A11Y % [name, Strings.POWER_TEXT[kind]]


## Uses your Echo Power before you play this round's card.
func use_power() -> void:
	if _busy or not duel.power_ready(0):
		return
	var kind: int = duel.power[0]
	if not duel.use_power(0):
		Sfx.play("bad")
		_nudge(_power_btn)
		return
	Sfx.play("charge")
	Sfx.buzz(20)
	_pulses.pulse(_centre_of(_power_btn), Ui.ECHO, 320.0, 0.6, 3, 8.0)
	Ui.restyle(_power_btn, Ui.Style.SECONDARY)
	_set_callout(Strings.POWER_USED_LINE[kind], Ui.ECHO)
	if kind == EchoPower.REWIND:
		_tracks[0].show_ids(ladder.book, duel.sides[0].echoes)
		_bars[0].set_value(duel.sides[0].hp)
		_selected = -1
		_rebuild_hand()
	_update_forecast()
	_update_power()
	_update_play()


func _update_forecast() -> void:
	Ui.clear(_forecast)
	var bonus: int = -1
	if duel.amplified[0] > 0:
		bonus = EchoPower.AMPLIFY_BONUS if duel.power_level[0] >= EchoPower.MAX else 0
	var totals: Array[Array] = DuelSummary.echo_forecast(ladder.book, duel.sides[0].echoes, bonus)
	if totals.is_empty():
		# The wrapping label needs the row's width, or it wraps one letter per line.
		var none: Label = Ui.label(Strings.FORECAST_NONE, Ui.FONT_CAPTION, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
		none.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_forecast.add_child(none)
		return
	var words: PackedStringArray = PackedStringArray()
	for pair: Array in totals:
		var kind: int = pair[0]
		var chip: HBoxContainer = Ui.hbox(6)
		var art: CardArt = CardArt.new()
		art.kind = kind
		art.disc = false
		art.custom_minimum_size = Vector2(FORECAST_ICON, FORECAST_ICON)
		chip.add_child(art)
		chip.add_child(Ui.tag(str(pair[1]), 44, KindStyle.color(kind), 650))
		_forecast.add_child(chip)
		words.append("%s %d" % [CardDef.kind_name(kind), int(pair[1])])
	_forecast_row.accessibility_name = "%s: %s" % [Strings.FORECAST, ", ".join(words)]


# --- Coach --------------------------------------------------------------------------

func _update_coach() -> void:
	var step: int = duel.round
	var on: bool = _coaching and step < Strings.COACH.size() and not duel.is_over()
	_coach.visible = on
	_forecast_row.visible = not on
	if on:
		_coach_label.text = Strings.COACH[step]
		_coach_clock = 0.3
	elif _coaching and duel.round >= Strings.COACH.size():
		_coaching = false
		Save.set_value("tutorial_done", true)


func _coach_target() -> Control:
	match duel.round:
		0:
			return _hand_row
		1, 2:
			return _tracks[0].slot(0)
		_:
			return _tracks[1]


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
	Sfx.buzz(10)
	var card: CardDef = _hand[index].card
	_set_callout("%s\n%s" % [card.title, card.text], KindStyle.color(card.kind).lightened(0.35))
	_update_play()


## Locks in the selected card, lets the rival pick, plays the round and replays it.
func commit() -> void:
	if _busy or duel.is_over():
		return
	_end_intro()
	if _selected < 0:
		Sfx.play("bad")
		Sfx.pattern("invalid")
		_nudge(_hand_row)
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
	_tally = DuelSummary.add_round(_tally, _events)
	_map_slots(before)
	_round_cards = [mine, theirs]
	if _power_btn != null:
		_power_btn.disabled = true
	_animate_round(played)


func _nudge(c: Control) -> void:
	if Ui.reduce_motion():
		return
	var x: float = c.position.x
	var t: Tween = create_tween()
	for k: int in 4:
		t.tween_property(c, "position:x", x + (14.0 if k % 2 == 0 else -14.0), 0.04)
	t.tween_property(c, "position:x", x, 0.04)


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
	_coach.visible = false
	_forecast_row.visible = true
	_update_play()
	for w: CardWidget in _hand:
		w.modulate.a = 0.0 if w == played else 0.45
	for i: int in 2:
		_clash_cards[i].modulate = Color.WHITE
	_clash_cards[0].show_face(_round_cards[0])
	_clash_cards[0].pop(0.15)
	_fly_in(played)
	_clash_cards[1].show_back()
	_set_callout(Strings.PICKS % rival.title, Ui.MUTED)
	Sfx.play("coin")
	var mode: int = FxPlan.saved_speed()
	if mode == FxPlan.Speed.INSTANT:
		_instant_round()
		return
	var speed: float = FxPlan.FAST if mode == FxPlan.Speed.FAST else 1.0
	_beats = FxPlan.build(_events, mode, Ui.reduce_motion())
	for b: Dictionary in _beats:
		_beat_of[int(b["event"])] = b
	_seq = create_tween()
	_seq.tween_interval(0.2 * speed)
	_seq.tween_callback(_reveal_rival)
	_seq.tween_interval(REVEAL_TIME * speed)
	# One parallel step: every beat's launch and landing hangs off its own delay.
	_seq.set_parallel(true)
	_seq.chain().tween_interval(0.0)
	for b: Dictionary in _beats:
		var i: int = int(b["event"])
		_seq.tween_callback(_launch.bind(i, float(b["impact"]) - float(b["start"]))).set_delay(float(b["start"]))
		_seq.tween_callback(_show_event.bind(i)).set_delay(float(b["impact"]))
	_seq.tween_callback(_finish_round).set_delay(FxPlan.length(_beats, mode))


## Your card flies from the hand to its place in the clash.
func _fly_in(from: CardWidget) -> void:
	if Ui.reduce_motion() or from == null or FxPlan.saved_speed() == FxPlan.Speed.INSTANT:
		return
	var card: CardWidget = _clash_cards[0]
	var home: Vector2 = card.position
	var off: Vector2 = from.get_global_rect().get_center() - card.get_global_rect().get_center()
	var t: Tween = create_tween()
	_fx_tweens.append(t)
	t.tween_property(card, "position", home, FLY_TIME).from(home + off).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Instant speed: no replay, the board jumps to the end of the round.
func _instant_round() -> void:
	_clash_cards[1].show_face(_round_cards[1])
	var dealt: int = 0
	var taken: int = 0
	for e: Dictionary in _events:
		if e["cancelled"] or not ladder.book.get_card(e["card"]).is_attack():
			continue
		if int(e["side"]) == 0:
			dealt += int(e["amount"])
		else:
			taken += int(e["amount"])
	_finish_round()
	if not duel.is_over():
		_set_callout(Strings.INSTANT_ROUND % [dealt, taken], Ui.TEXT)
	if taken > 0:
		Sfx.play("bad")
	elif dealt > 0:
		Sfx.play("good")


## The start of a beat: the card or echo lights up, the owner winds up, and anything
## that flies at the other side sets off so it lands `travel` seconds later.
func _launch(i: int, travel: float) -> void:
	var e: Dictionary = _events[i]
	var side: int = int(e["side"])
	var foe: int = 1 - side
	var kind: int = int(e["kind"])
	var echo: bool = e["echo"]
	var beat: Dictionary = _beat_of.get(i, {})
	var ghost: bool = bool(beat.get("ghost", false))
	if e["cancelled"]:
		if ghost:
			_ghost(i, side, false)
		return
	var src: Control = _source(side, echo, _slot_of[i])
	var rings: int = (1 if Ui.reduce_motion() else 2) + (1 if bool(beat.get("resonant", false)) else 0)
	if src is EchoSlot:
		(src as EchoSlot).flash()
		_pulses.pulse(_centre_of(src), Ui.ECHO, 190.0, 0.6, rings + 1, 5.0)
	elif src is CardWidget:
		(src as CardWidget).flash()
		_pulses.pulse(_centre_of(src), KindStyle.color(kind), 260.0, 0.5, rings, 8.0)
	var actor: CharacterBust = _ghost(i, side, true) if ghost else null
	if actor == null:
		actor = _bust(side)
	var from: Vector2 = _centre_of(actor)
	var col: Color = KindStyle.color(kind)
	match kind:
		CardDef.Kind.STRIKE, CardDef.Kind.PIERCE, CardDef.Kind.DRAIN, CardDef.Kind.BREAK:
			actor.attack()
			var charged: bool = FxPlan.is_attack(kind) and _charge[side] > 0
			_battle.shot(from, _centre_of(_bust(foe)), kind, col, travel, echo, charged)
		CardDef.Kind.HUSH:
			actor.hush()
			_battle.shot(from, _hush_target(foe), kind, col, travel, echo)
		CardDef.Kind.CHARGE:
			actor.cast(col)
			_battle.spiral(_centre_of(_bust(side)), col, 10, travel + 0.1)


## Where a hush flies: the foe's echo it will cut off, or their track when there is none.
func _hush_target(foe: int) -> Vector2:
	var q: Array = _hush_queue[foe]
	if not q.is_empty():
		var slot: EchoSlot = _tracks[foe].slot(int(q[0]))
		if slot != null:
			return _centre_of(slot)
	return _centre_of(_tracks[foe])


## A see-through copy of a duelist that steps out of an echo slot to act the echo out,
## smaller for older echoes. The ghost of an echo that gets cut off (act false) only
## half steps out.
func _ghost(i: int, side: int, act: bool) -> CharacterBust:
	var slot: EchoSlot = _tracks[side].slot(_slot_of[i])
	if slot == null:
		return null
	var base: CharacterBust = _bust(side)
	var g: CharacterBust = CharacterBust.new()
	var look: CharacterLook = base.look.copy()
	look.accent = Ui.ECHO
	g.set_look(look)
	g.glow = 0.7
	g.framed = false
	g.alive = false
	g.toward = base.toward
	var s: float = base.size.x * (GHOST_NEW - GHOST_AGE * float(_slot_of[i]))
	g.custom_minimum_size = Vector2(s, s)
	g.size = g.custom_minimum_size
	var at: Vector2 = _centre_of(slot) - g.size * 0.5
	g.position = at
	g.modulate = Color(GHOST_TINT, 0.0)
	_fx.add_child(g)
	_fx.move_child(g, _battle.get_index())
	_ghosts[i] = g
	var t: Tween = create_tween().set_parallel(true)
	_fx_tweens.append(t)
	t.tween_property(g, "modulate:a", GHOST_ALPHA, 0.1)
	t.tween_property(g, "position", at + base.toward * (36.0 if act else 14.0), 0.16).set_ease(Tween.EASE_OUT)
	return g


## Who acts an event out: its ghost when it has one, otherwise the duelist.
func _actor(i: int, side: int) -> CharacterBust:
	var g: CharacterBust = _ghosts.get(i, null)
	return g if is_instance_valid(g) else _bust(side)


func _fade_ghost(i: int, after: float) -> void:
	var g: CharacterBust = _ghosts.get(i, null)
	if not is_instance_valid(g):
		return
	var t: Tween = create_tween()
	_fx_tweens.append(t)
	t.tween_interval(after)
	t.tween_property(g, "modulate:a", 0.0, 0.2)
	t.tween_callback(g.queue_free)


func _reveal_rival() -> void:
	_portrait.cast(KindStyle.color(_round_cards[1].kind))
	_clash_cards[1].flip_to(_round_cards[1], 0.26)
	_set_callout(Strings.PLAYS % [rival.title, _round_cards[1].title], KindStyle.color(_round_cards[1].kind).lightened(0.3))
	Sfx.play("tap")


func _show_event(i: int) -> void:
	var e: Dictionary = _events[i]
	var side: int = int(e["side"])
	var foe: int = 1 - side
	var card: CardDef = ladder.book.get_card(e["card"])
	var echo: bool = e["echo"]
	var label: String = "%s %s%s" % [_owner(side), card.title, Strings.ECHO_SUFFIX if echo else ""]
	var src: Control = _source(side, echo, _slot_of[i])
	if e["cancelled"]:
		var hushed: EchoSlot = src as EchoSlot
		if hushed != null:
			hushed.hushed = true
		var cut: Color = Ui.ECHO if e.get("frozen", false) else KindStyle.color(CardDef.Kind.HUSH)
		var g: CharacterBust = _ghosts.get(i, null)
		if is_instance_valid(g):
			_battle.implode(_centre_of(g), cut, g.size.x * 0.6)
			_fade_ghost(i, 0.0)
		elif src != null:
			_battle.implode(_centre_of(src), cut, 90.0)
		if e.get("frozen", false):
			_set_callout(Strings.EV_FROZEN % label, Ui.ECHO)
		else:
			_set_callout(Strings.EV_HUSHED % label, KindStyle.color(CardDef.Kind.HUSH))
		return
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
						_battle.implode(_centre_of(slot), col, 110.0)
						_battle.stamp(_centre_of(slot), col)
			if amount > 0:
				text += (Strings.EV_HUSHES if amount == 1 else Strings.EV_HUSHES_MANY) % amount
			else:
				text += Strings.EV_HUSH_NONE
			_float(_centre_of(_tracks[foe]), Strings.FLOAT_HUSH if amount > 0 else Strings.FLOAT_NO_ECHO, col)
			Sfx.play("hush")
		CardDef.Kind.GUARD:
			_actor(i, side).block()
			_raise_shield(side, amount)
			_guard[side] += amount
			_set_badges(side)
			text += Strings.EV_GUARDS % amount
			_float(_centre_of(_guard_badges[side]), "+%d" % amount, col)
			Sfx.play("guard")
		CardDef.Kind.BREAK:
			var at: Vector2 = _centre_of(_bust(foe))
			if amount > 0:
				_battle.shards(at, KindStyle.color(CardDef.Kind.GUARD), clampi(6 + amount * 2, 8, 14), 80.0)
				_battle.shield_hit(foe, amount, maxi(0, _guard[foe] - amount))
			else:
				_battle.burst(at, Ui.MUTED, 0.1)
			_guard[foe] -= amount
			_set_badges(foe)
			text += Strings.EV_BREAKS % amount if amount > 0 else Strings.EV_BREAK_NONE
			_float(_centre_of(_guard_badges[foe]), "-%d" % amount if amount > 0 else "0", col)
			Sfx.play("break")
		CardDef.Kind.CHARGE:
			_charge[side] += amount
			_set_badges(side)
			var b: CharacterBust = _bust(side)
			_battle.aura(side, _centre_of(b), b.size.x * 0.56, col, _charge[side])
			text += Strings.EV_CHARGES % amount
			_float(_centre_of(_charge_badges[side]), "+%d" % amount, col)
			Sfx.play("charge")
		CardDef.Kind.STRIKE, CardDef.Kind.PIERCE, CardDef.Kind.DRAIN:
			text += _attack(e, side, foe, amount, col)
		CardDef.Kind.MEND:
			_actor(i, side).heal(Ui.GOOD)
			_battle.motes(_centre_of(_bust(side)), Ui.GOOD, 10 if amount > 0 else 4)
			_hp[side] += amount
			_bars[side].set_value(_hp[side])
			text += Strings.EV_HEALS % amount if amount > 0 else Strings.EV_HEAL_NONE
			_float(_centre_of(_bars[side]), "+%d" % amount if amount > 0 else Strings.FLOAT_FULL, Ui.GOOD)
			Sfx.play("heal")
	var recoil: int = int(e["recoil"])
	if recoil > 0:
		_hp[side] -= recoil
		_bars[side].set_value(_hp[side])
		_float(_centre_of(_bars[side]) + Vector2(220, 30), Strings.FLOAT_RECOIL % recoil, Ui.BAD.lerp(Ui.GOLD, 0.4), 40)
		_pulses.burst(_centre_of(_bust(side)), EMBER, 10, 320.0)
		_bust(side).hit(0.15)
		text += Strings.EV_RECOIL % recoil
	_set_callout(text, col.lightened(0.3))
	_fade_ghost(i, 0.3)


func _attack(e: Dictionary, side: int, foe: int, amount: int, col: Color) -> String:
	var bar: Vector2 = _centre_of(_bars[foe])
	var blocked: int = int(e["blocked"])
	var verb: int = clampi(int(e["kind"]) - CardDef.Kind.STRIKE, 0, Strings.VERBS.size() - 1)
	var text: String = Strings.EV_HIT % [Strings.VERBS[verb], amount]
	var target: Vector2 = _centre_of(_bust(foe))
	var beat: Dictionary = _beat_for(e)
	var resonant: bool = bool(beat.get("resonant", false))
	var finale: bool = bool(beat.get("finale", false))
	if blocked > 0:
		var deflect: Vector2 = Vector2(90.0 if side == 0 else -90.0, 0.0)
		_pulses.burst(target + deflect, KindStyle.color(CardDef.Kind.GUARD), 8, 480.0)
		_battle.shield_hit(foe, blocked, maxi(0, _guard[foe] - blocked))
		_guard[foe] -= blocked
		_set_badges(foe)
		_float(_centre_of(_guard_badges[foe]), Strings.FLOAT_BLOCKED % blocked, KindStyle.color(CardDef.Kind.GUARD), 40)
		text += Strings.EV_BLOCKED % blocked
	if amount > 0:
		_hp[foe] -= amount
		_bars[foe].set_value(_hp[foe])
		_float(bar, "-%d" % amount, col)
		var sparks: int = clampi(amount * 2, 6, 16)
		if resonant:
			sparks = ceili(sparks * 1.2)
			_pulses.pulse(target, col.lerp(Ui.ECHO, 0.5), 240.0, 0.5, 1, 6.0)
		_pulses.burst(bar, col, sparks)
		_battle.burst(target, col, float(amount) / BIG_HIT + (0.4 if finale else 0.0))
		_hit(foe, amount, float(beat.get("hold", 0.0)), 1.0 if finale else 0.85)
		if int(e["kind"]) == CardDef.Kind.DRAIN:
			_battle.orbs(target, _centre_of(_bust(side)), clampi(amount / 2, 3, 6), col)
			var healed: int = mini(duel.sides[side].max_hp, _hp[side] + amount) - _hp[side]
			if healed > 0:
				_hp[side] += healed
				_bars[side].set_value(_hp[side])
				_float(_centre_of(_bars[side]), "+%d" % healed, Ui.GOOD)
	elif blocked == 0:
		_float(bar, "0", Ui.MUTED, 48)
		Sfx.play("tap")
	else:
		_bust(foe).block()
		Sfx.play("guard")
	return text


func _raise_shield(side: int, amount: int) -> void:
	var b: CharacterBust = _bust(side)
	_battle.shield(side, _centre_of(b), b.size.x * 0.62, KindStyle.color(CardDef.Kind.GUARD), amount)


## The planned beat of an event this round (empty when there is no plan).
func _beat_for(e: Dictionary) -> Dictionary:
	for b: Dictionary in _beats:
		if _events[int(b["event"])] == e:
			return b
	return {}


func _hit(side: int, amount: int, hold: float = 0.0, flash_amount: float = 0.85) -> void:
	var strength: float = float(amount) / BIG_HIT
	var now: float = Time.get_ticks_msec() / 1000.0
	_bust(side).impact(strength, hold, _flashes.allow(now), flash_amount)
	if side == 0:
		Sfx.play("bad")
		Sfx.buzz(60 if amount >= 6 else 40)
		if not Save.screen_shake():
			return
		var size: float = SHAKE * clampf(strength, SHAKE_MIN, 1.0)
		var t: Tween = create_tween()
		_fx_tweens.append(t)
		t.tween_interval(hold)
		for k: int in 4:
			var off: Vector2 = Vector2(size if k % 2 == 0 else -size, size * (0.4 if k < 2 else -0.4)) * (1.0 - k * 0.2)
			t.tween_property(_stage, "position", off, 0.035)
		t.tween_property(_stage, "position", Vector2.ZERO, 0.05)
	else:
		Sfx.play("good")
		Sfx.buzz(15)


func _float(at: Vector2, text: String, col: Color, font_size: int = 64) -> void:
	var l: Label = Ui.tag(text, font_size, col, 700)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_constant_override("outline_size", 14)
	l.add_theme_color_override("font_outline_color", Ui.BG)
	_fx.add_child(l)
	l.reset_size()
	l.position = at - l.size * 0.5
	l.pivot_offset = l.size * 0.5
	var t: Tween = create_tween().set_parallel()
	_fx_tweens.append(t)
	if not Ui.reduce_motion():
		l.scale = Vector2(0.5, 0.5)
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


func _bust(side: int) -> CharacterBust:
	return _avatar if side == 0 else _portrait


## The two busts, for tests and screenshots: 0 is you, 1 the rival.
func bust(side: int) -> CharacterBust:
	return _bust(side)


func _owner(side: int) -> String:
	return Strings.OWNER_YOU if side == 0 else Strings.OWNER_RIVAL % rival.title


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
		if c != _pulses and c != _battle:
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
	_portrait.reset_pose()
	_avatar.reset_pose()
	_battle.clear()
	_beats.clear()
	_beat_of.clear()
	_ghosts.clear()
	(_clash_cards[0].get_parent() as Container).queue_sort()
	_busy = false
	_blocker.visible = false
	if duel.is_over():
		_end_duel()
		return
	_rebuild_hand()
	_set_round_label()
	var echoes: int = duel.sides[0].echoes.size()
	_set_callout(Strings.ECHOES_NEXT % echoes if echoes != 1 else Strings.ECHOES_NEXT_ONE, Ui.TEXT)
	_update_forecast()
	_update_coach()
	_update_power()


func _end_duel() -> void:
	_ending = true
	_busy = true
	_blocker.visible = true
	_coach.visible = false
	_won = duel.winner == 0
	_first_win = _won and ladder_duel and Save.stars(level) == 0
	_stars = ladder.stars_for(duel.sides[0].hp, duel.sides[0].max_hp) if _won else 0
	_text = _result_text()
	if _coaching:
		_coaching = false
		Save.set_value("tutorial_done", true)
	for w: CardWidget in _hand:
		w.modulate.a = 0.25
	var head: String = Strings.VICTORY if _won else (Strings.DRAW if duel.winner == Duel.DRAW else Strings.DEFEAT)
	_round_label.text = head
	_round_label.add_theme_color_override("font_color", Ui.GOOD if _won else Ui.BAD)
	_play.disabled = true
	_play.text = Strings.CONTINUE_TAP
	var lines: PackedStringArray = _text.split("\n")
	_set_callout(lines[lines.size() - 1], Ui.TEXT)
	var knockout: bool = duel.sides[0].is_down() or duel.sides[1].is_down()
	_seq = create_tween()
	if knockout and not Ui.reduce_motion():
		_seq.tween_interval(KO_HOLD)
	_seq.tween_callback(_closing_poses)
	_seq.tween_interval(END_PAUSE)
	_seq.tween_callback(_emit_result)


## The winner celebrates; a knocked-out duelist breaks apart into rings.
func _closing_poses() -> void:
	for i: int in 2:
		var b: CharacterBust = _bust(i)
		if duel.sides[i].is_down() and duel.winner != i:
			_pulses.pulse(_centre_of(b), b.look.color.lerp(Ui.ECHO, 0.4), b.size.x * 1.1, 1.0, 4, 8.0)
			_battle.shards(_centre_of(b), b.look.color, 14, b.size.x * 0.3)
		if duel.winner == i:
			b.win()
		else:
			b.lose()
	if _won:
		_pulses.burst(_centre_of(_portrait), Ui.GOLD, 24, 760.0, 1.1)


func _result_text() -> String:
	var me: Side = duel.sides[0]
	var them: Side = duel.sides[1]
	var both_down: bool = me.is_down() and them.is_down()
	if _won and both_down:
		return Strings.WON_CLOSER % [duel.round, rival.title]
	if _won:
		return Strings.WON_IN % [duel.round, me.hp]
	if duel.winner == Duel.DRAW:
		return Strings.DRAW_DOWN % duel.round if me.is_down() else Strings.DRAW_EVEN % duel.round
	if both_down:
		return Strings.LOST_CLOSER % duel.round
	if me.is_down():
		return Strings.LOST_HP % [rival.title, maxi(0, them.hp)]
	return Strings.LOST_ROUNDS % rival.title


## Numbers for the results sheet.
func result_info() -> Dictionary:
	var info: Dictionary = {
		"won": _won,
		"draw": duel.winner == Duel.DRAW,
		"first_win": _first_win,
		"shards_paid": shards_paid,
		"rounds": duel.round,
		"hp": maxi(0, duel.sides[0].hp),
		"max_hp": duel.sides[0].max_hp,
		"dealt": 0 if _tally.is_empty() else int(_tally["dealt"][0]),
		"reward": level_def.reward if _first_win else "",
		"biggest": "",
		"both_down": duel.sides[0].is_down() and duel.sides[1].is_down(),
		"tip": DuelSummary.tip_for(_tally, rival),
	}
	if not _tally.is_empty():
		var best: Dictionary = _tally["biggest"][1]
		if not best.is_empty():
			var card: CardDef = ladder.book.get_card(best["card"])
			var name: String = "%s %s%s" % [Strings.OWNER_RIVAL % rival.title, card.title, Strings.ECHO_SUFFIX if best["echo"] else ""]
			info["biggest"] = Strings.BIGGEST_HIT % [name, int(best["amount"])]
	return info


func _emit_result() -> void:
	if _done:
		return
	_done = true
	if _seq != null:
		_seq.kill()
		_seq = null
	finished.emit(_won, _stars, _text)
