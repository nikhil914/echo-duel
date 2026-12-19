class_name CardBook
extends Resource
## Every card in the game, looked up by id.

@export var cards: Array[CardDef] = []

var _by_id: Dictionary = {}
var _base_count: int = -1


func get_card(id: String) -> CardDef:
	if _base_count != cards.size():
		_base_count = cards.size()
		_by_id.clear()
		for c: CardDef in cards:
			_by_id[c.id] = c
	if _by_id.has(id):
		return _by_id[id]
	var at: int = id.find("@")
	if at < 0:
		return null
	var base: CardDef = _by_id.get(id.substr(0, at), null)
	if base == null:
		return null
	var made: CardDef = CardLevels.levelled(base, int(id.substr(at + 1)))
	made.id = id
	_by_id[id] = made
	return made


func has_card(id: String) -> bool:
	return get_card(id) != null
