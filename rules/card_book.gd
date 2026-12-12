class_name CardBook
extends Resource
## Every card in the game, looked up by id.

@export var cards: Array[CardDef] = []

var _by_id: Dictionary = {}


func get_card(id: String) -> CardDef:
	if _by_id.size() != cards.size():
		_by_id.clear()
		for c: CardDef in cards:
			_by_id[c.id] = c
	return _by_id.get(id, null)


func has_card(id: String) -> bool:
	return get_card(id) != null
