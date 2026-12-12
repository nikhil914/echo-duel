class_name LadderDef
extends Resource
## The single-player campaign: the player's starting kit and the rivals in order.

@export var book: CardBook
@export var player_hp: int = 30
@export var player_deck: PackedStringArray = PackedStringArray()
@export var hand_size: int = 4
@export var max_rounds: int = 20
@export var rivals: Array[DuelistDef] = []
## Health share left at the end needed for two and three stars.
@export var two_star_hp: float = 0.3
@export var three_star_hp: float = 0.6


## Player deck for a level: the starting deck plus the rewards of earlier rivals.
func deck_for_level(level: int) -> PackedStringArray:
	var deck: PackedStringArray = player_deck.duplicate()
	for i: int in mini(level, rivals.size()):
		if rivals[i].reward != "":
			deck.append(rivals[i].reward)
	return deck


func stars_for(hp_left: int, hp_max: int) -> int:
	var share: float = float(hp_left) / float(maxi(1, hp_max))
	if share >= three_star_hp:
		return 3
	if share >= two_star_hp:
		return 2
	return 1
