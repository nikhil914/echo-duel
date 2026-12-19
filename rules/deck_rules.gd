class_name DeckRules
extends RefCounted
## The player's cards between duels. The collection is the starting deck plus one card picked
## after each first win; the deck is 10 to 12 cards chosen from the collection.

const MIN_DECK: int = 10
const MAX_DECK: int = 12
const MAX_COPIES: int = 3
## Cards offered after a first win. The level's own reward, if any, is always one of them.
const OFFER: int = 3


## Every card owned: the starting deck plus each picked reward. picks maps level (as text) to id.
static func collection(ladder: LadderDef, picks: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = ladder.player_deck.duplicate()
	var levels: Array = picks.keys()
	levels.sort_custom(func(a: Variant, b: Variant) -> bool: return int(str(a)) < int(str(b)))
	for key: Variant in levels:
		var id: String = str(picks[key])
		if ladder.book.has_card(id):
			out.append(id)
	return out


static func count(cards: PackedStringArray, id: String) -> int:
	var n: int = 0
	for c: String in cards:
		if c == id:
			n += 1
	return n


## Cards a level can offer: the starting cards and every reward up to and including this level.
static func pool(ladder: LadderDef, level: int) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for id: String in ladder.player_deck:
		if not out.has(id):
			out.append(id)
	for i: int in mini(level + 1, ladder.levels.size()):
		var r: String = ladder.levels[i].reward
		if r != "" and not out.has(r):
			out.append(r)
	return out


## The three cards offered after the first win of a level. The same every time for a level.
static func offer(ladder: LadderDef, level: int) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var own: String = ladder.levels[level].reward
	if own != "":
		out.append(own)
	var rest: PackedStringArray = pool(ladder, level)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash("echo-offer-%d" % level)
	while out.size() < OFFER and not rest.is_empty():
		var id: String = rest[rng.randi_range(0, rest.size() - 1)]
		rest.remove_at(rest.find(id))
		if not out.has(id):
			out.append(id)
	return out


## True when the deck has 10 to 12 cards, all owned, at most three of any one card.
static func is_valid(deck: PackedStringArray, owned: PackedStringArray) -> bool:
	if deck.size() < MIN_DECK or deck.size() > MAX_DECK:
		return false
	for id: String in deck:
		var n: int = count(deck, id)
		if n > MAX_COPIES or n > count(owned, id):
			return false
	return true


static func can_add(deck: PackedStringArray, owned: PackedStringArray, id: String) -> bool:
	var n: int = count(deck, id)
	return deck.size() < MAX_DECK and n < MAX_COPIES and n < count(owned, id)


static func can_remove(deck: PackedStringArray, id: String) -> bool:
	return deck.size() > MIN_DECK and deck.has(id)


## The deck to duel with: the saved one if it is still valid, else the starting deck.
static func playable(ladder: LadderDef, deck: PackedStringArray, owned: PackedStringArray) -> PackedStringArray:
	return deck.duplicate() if is_valid(deck, owned) else ladder.player_deck.duplicate()


## A deck for players from before the deck builder: the starting deck plus their newest
## rewards, up to the deck limit.
static func first_deck(ladder: LadderDef, picks: Dictionary) -> PackedStringArray:
	var deck: PackedStringArray = ladder.player_deck.duplicate()
	var owned: PackedStringArray = collection(ladder, picks)
	var levels: Array = picks.keys()
	levels.sort_custom(func(a: Variant, b: Variant) -> bool: return int(str(a)) > int(str(b)))
	for key: Variant in levels:
		var id: String = str(picks[key])
		if can_add(deck, owned, id):
			deck.append(id)
	return deck


## Puts a newly picked card in an untouched deck: added if there is room, else it takes the
## place of the oldest card of the same kind, else the oldest attack for an attack (or defence for
## a defence), so the deck keeps up with the ladder without losing its mix. Returns the card it
## replaced, or "" if it only added (or could not add, at three copies).
static func auto_add(deck: PackedStringArray, owned: PackedStringArray, id: String, book: CardBook = null) -> String:
	if count(deck, id) >= MAX_COPIES or count(deck, id) >= count(owned, id):
		return ""
	if deck.size() < MAX_DECK:
		deck.append(id)
		return ""
	var at: int = 0
	var fresh: CardDef = book.get_card(id) if book != null else null
	if fresh != null:
		var same_role: int = -1
		var same_kind: int = -1
		for i: int in deck.size():
			var c: CardDef = book.get_card(deck[i])
			if c == null or deck[i] == id:
				continue
			if same_kind < 0 and c.kind == fresh.kind:
				same_kind = i
			if same_role < 0 and c.is_attack() == fresh.is_attack():
				same_role = i
		at = same_kind if same_kind >= 0 else (same_role if same_role >= 0 else 0)
	var out: String = deck[at]
	deck.remove_at(at)
	deck.append(id)
	return out
