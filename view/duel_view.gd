class_name DuelView
extends Control
## Duel screen: rival on top, echo tracks in the middle, the player's hand at the bottom.

signal finished(won: bool, stars: int, text: String)

var ladder: LadderDef
var rival: DuelistDef
var duel: Duel = Duel.new()
var ai_rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _box: VBoxContainer


func setup(ladder_def: LadderDef, level: int, seed_value: int) -> void:
	ladder = ladder_def
	rival = ladder.rivals[level]
	var decks: Array[PackedStringArray] = [ladder.deck_for_level(level), rival.deck]
	duel.setup(ladder.book, PackedStringArray(["You", rival.title]), PackedInt32Array([ladder.player_hp, rival.hp]), decks, ladder.hand_size, ladder.max_rounds, seed_value)
	ai_rng.seed = seed_value + 1


func _ready() -> void:
	_box = Ui.vbox()
	_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_box)
	_refresh()


func _refresh() -> void:
	Ui.clear(_box)
	for i: int in [1, 0]:
		var s: Side = duel.sides[i]
		_box.add_child(Ui.label("%s  HP %d/%d" % [s.name, s.hp, s.max_hp]))
		_box.add_child(Ui.label("Echoes: " + ", ".join(s.echoes), Ui.FONT_SMALL, Ui.MUTED))
	_box.add_child(Ui.spacer())
	for idx: int in duel.sides[0].hand.size():
		var card: CardDef = ladder.book.get_card(duel.sides[0].hand[idx])
		var i2: int = idx
		_box.add_child(Ui.button("%s  %d / %d" % [card.title, card.play_power, card.echo_power], func() -> void: _play(i2)))


func _play(index: int) -> void:
	if duel.is_over():
		return
	var pick: int = RivalAi.choose(duel, 1, rival, ai_rng)
	duel.play_round(index, pick)
	_refresh()
	if duel.is_over():
		var won: bool = duel.winner == 0
		var stars: int = ladder.stars_for(duel.sides[0].hp, duel.sides[0].max_hp) if won else 0
		finished.emit(won, stars, "")
