extends Shell

const HOW_TO: PackedStringArray = [
	"Each round you and the rival both pick one card in secret.",
	"Your card fires now at its first number.",
	"Then it echoes: for the next 3 rounds it fires again at its echo number. The dots on an echo show how many times it has left.",
	"All echoes fire every round, so a weak card now can win the next three.",
	"Each round goes Hush, Guard, Break, Charge, attacks, then Mend. Guard and charge last one round.",
]

var ladder: LadderDef = load("res://data/ladder.tres")


func app_title() -> String:
	return "Echo Duel"


func tagline() -> String:
	return "Every card you play comes back for three more rounds."


func accent() -> Color:
	return Color("#7a5af0")


func level_count() -> int:
	return ladder.rivals.size()


func level_name(level: int) -> String:
	return ladder.rivals[level].title


func make_game(level: int) -> Control:
	var view: DuelView = DuelView.new()
	view.setup(ladder, level, int(Time.get_unix_time_from_system() * 1000.0) % 1000000007)
	return view


func title_extras(box: VBoxContainer) -> void:
	var how: Button = Ui.button("How to play", show_how_to)
	how.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	how.custom_minimum_size = Vector2(560, Ui.BUTTON_H)
	for state: String in ["normal", "hover", "pressed"]:
		var sb: StyleBoxFlat = Ui.box(Ui.PANEL_HI if state != "pressed" else Ui.PANEL)
		sb.border_color = accent()
		sb.set_border_width_all(4)
		how.add_theme_stylebox_override(state, sb)
	for key: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		how.add_theme_color_override(key, Ui.TEXT)
	box.add_child(how)


func show_how_to() -> void:
	_set_screen("how_to")
	var box: VBoxContainer = Ui.vbox(Ui.GAP)
	box.add_child(_top_bar("How to play", show_title))
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var body: VBoxContainer = Ui.vbox(Ui.GAP)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i: int in HOW_TO.size():
		var row: HBoxContainer = Ui.hbox(Ui.GAP)
		var num: Label = Ui.label(str(i + 1), Ui.FONT_BIG, accent().lightened(0.3))
		num.custom_minimum_size = Vector2(70, 0)
		num.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(num)
		var line: Label = Ui.label(HOW_TO[i], Ui.FONT, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(line)
		body.add_child(row)
	body.add_child(Ui.label("Card kinds", Ui.FONT_BIG, Ui.MUTED))
	for kind: int in [CardDef.Kind.STRIKE, CardDef.Kind.PIERCE, CardDef.Kind.DRAIN, CardDef.Kind.GUARD, CardDef.Kind.BREAK, CardDef.Kind.CHARGE, CardDef.Kind.MEND, CardDef.Kind.HUSH]:
		var row: HBoxContainer = Ui.hbox(Ui.GAP)
		var art: CardArt = CardArt.new()
		art.kind = kind
		art.custom_minimum_size = Vector2(96, 96)
		row.add_child(art)
		var text: VBoxContainer = Ui.vbox(0)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.add_child(Ui.label(CardDef.kind_name(kind), Ui.FONT, KindStyle.color(kind), HORIZONTAL_ALIGNMENT_LEFT))
		text.add_child(Ui.label(KindStyle.blurb(kind), Ui.FONT_SMALL, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT))
		row.add_child(text)
		body.add_child(row)
	scroll.add_child(body)
	box.add_child(scroll)
	_root.add_child(box)


func show_levels() -> void:
	super.show_levels()
	var grids: Array[Node] = _root.find_children("*", "GridContainer", true, false)
	if grids.is_empty():
		return
	var tiles: Array[Node] = grids[0].get_children()
	for i: int in mini(tiles.size(), level_count()):
		var inner: VBoxContainer = tiles[i].get_child(0) as VBoxContainer
		if inner == null:
			continue
		var open: bool = Save.is_unlocked(i)
		var name_label: Label = Ui.label(level_name(i), 30, Ui.BG if open else Ui.MUTED)
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(name_label)
		inner.move_child(name_label, 1)


func go_back() -> void:
	if _screen == "how_to" and _overlay == null:
		show_title()
		return
	super.go_back()
