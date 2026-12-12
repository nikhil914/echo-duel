class_name Side
extends RefCounted
## One duelist's state during a duel. echoes holds card ids, newest first.

var name: String = ""
var hp: int = 0
var max_hp: int = 0
var guard: int = 0
var charge: int = 0
var echoes: PackedStringArray = PackedStringArray()
var hand: PackedStringArray = PackedStringArray()
var draw_pile: PackedStringArray = PackedStringArray()
var discard: PackedStringArray = PackedStringArray()


func setup(display_name: String, health: int, deck: PackedStringArray, rng: RandomNumberGenerator) -> void:
	name = display_name
	hp = health
	max_hp = health
	draw_pile = deck.duplicate()
	_shuffle(draw_pile, rng)


func draw_to(count: int, rng: RandomNumberGenerator) -> void:
	while hand.size() < count:
		if draw_pile.is_empty():
			if discard.is_empty():
				return
			draw_pile = discard
			discard = PackedStringArray()
			_shuffle(draw_pile, rng)
		hand.append(draw_pile[draw_pile.size() - 1])
		draw_pile.remove_at(draw_pile.size() - 1)


func take_from_hand(index: int) -> String:
	var id: String = hand[index]
	hand.remove_at(index)
	discard.append(id)
	return id


func push_echo(id: String, depth: int) -> void:
	echoes.insert(0, id)
	while echoes.size() > depth:
		echoes.remove_at(echoes.size() - 1)


func is_down() -> bool:
	return hp <= 0


func copy() -> Side:
	var s: Side = Side.new()
	s.name = name
	s.hp = hp
	s.max_hp = max_hp
	s.guard = guard
	s.charge = charge
	s.echoes = echoes.duplicate()
	s.hand = hand.duplicate()
	s.draw_pile = draw_pile.duplicate()
	s.discard = discard.duplicate()
	return s


static func _shuffle(pile: PackedStringArray, rng: RandomNumberGenerator) -> void:
	for i: int in range(pile.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var t: String = pile[i]
		pile[i] = pile[j]
		pile[j] = t
