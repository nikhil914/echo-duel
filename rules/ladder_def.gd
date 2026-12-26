class_name LadderDef
extends Resource
## The single-player campaign: the player's starting kit, the eight original rivals
## and the full list of levels, grouped into chapters on the level map.

const CHAPTER_SIZE: int = 10

@export var book: CardBook
@export var player_hp: int = 30
@export var player_deck: PackedStringArray = PackedStringArray()
@export var hand_size: int = 4
@export var max_rounds: int = 20
@export var rivals: Array[DuelistDef] = []
## Every level in play order. The first rivals.size() levels are the original rivals.
@export var levels: Array[LevelDef] = []
## Health share left at the end needed for two and three stars.
@export var two_star_hp: float = 0.2
@export var three_star_hp: float = 0.4


## Player deck for a level: the starting deck plus the rewards of earlier rivals.
func deck_for_level(level: int) -> PackedStringArray:
	var deck: PackedStringArray = player_deck.duplicate()
	for i: int in mini(level, rivals.size()):
		if rivals[i].reward != "":
			deck.append(rivals[i].reward)
	return deck


func level_count() -> int:
	return levels.size()


func chapter_count() -> int:
	return ceili(float(levels.size()) / CHAPTER_SIZE)


func chapter_of(level: int) -> int:
	return level / CHAPTER_SIZE


## First and one past the last level index of a chapter.
func chapter_range(chapter: int) -> Vector2i:
	var start: int = chapter * CHAPTER_SIZE
	return Vector2i(start, mini(start + CHAPTER_SIZE, levels.size()))


## Player deck for a level: the starting deck plus the reward of every earlier level.
func player_deck_for(level: int) -> PackedStringArray:
	var deck: PackedStringArray = player_deck.duplicate()
	for i: int in mini(level, levels.size()):
		if levels[i].reward != "":
			deck.append(levels[i].reward)
	return deck


## A duel set up for a level, opening echoes included. Side 0 is the player.
## The deck the levels are tuned with: what a player who never edits their deck holds by this
## level (each first win's first offered card, pushing out the oldest card of its kind once the
## deck is full),
## at the card level a player is expected to have by then.
func reference_deck(level: int) -> PackedStringArray:
	var deck: PackedStringArray = player_deck.duplicate()
	var owned: PackedStringArray = player_deck.duplicate()
	for i: int in mini(level, levels.size()):
		var id: String = DeckRules.offer(self, i)[0]
		owned.append(id)
		DeckRules.auto_add(deck, owned, id, book)
	var lvl: int = CardLevels.expected(level)
	var out: PackedStringArray = PackedStringArray()
	for id: String in deck:
		out.append(CardLevels.tag(id, lvl))
	return out


## A rival's deck at the card level rivals have reached by this level.
func rival_deck(level: int) -> PackedStringArray:
	var lvl: int = CardLevels.expected(level)
	var out: PackedStringArray = PackedStringArray()
	for id: String in levels[level].rival.deck:
		out.append(CardLevels.tag(id, lvl))
	return out


## Pass the player's chosen deck, or leave it empty for the deck the levels were tuned with.
func new_duel(level: int, player_name: String, seed_value: int, deck: PackedStringArray = PackedStringArray()) -> Duel:
	var lv: LevelDef = levels[level]
	var decks: Array[PackedStringArray] = [deck if not deck.is_empty() else reference_deck(level), rival_deck(level)]
	var duel: Duel = Duel.new()
	duel.setup(book, PackedStringArray([player_name, lv.rival.title]), PackedInt32Array([lv.player_hp, lv.rival.hp]), decks, lv.hand_size, lv.max_rounds, seed_value)
	duel.sides[0].echoes = lv.player_opening.duplicate()
	duel.sides[1].echoes = lv.rival_opening.duplicate()
	return duel


func stars_for(hp_left: int, hp_max: int) -> int:
	var share: float = float(hp_left) / float(maxi(1, hp_max))
	if share >= three_star_hp:
		return 3
	if share >= two_star_hp:
		return 2
	return 1
