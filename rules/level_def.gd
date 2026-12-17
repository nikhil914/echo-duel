class_name LevelDef
extends Resource
## One level of the campaign: the rival to beat and the rules the duel starts with.
## Twists are plain setup changes, so the duel rules themselves stay the same.

enum Twist { HEAD_START, SHORT_FUSE, NARROW_HAND, WIDE_HAND, WORN, KINDLED }

const DEFAULT_HP: int = 30
const DEFAULT_HAND: int = 4
const DEFAULT_ROUNDS: int = 20

@export var rival: DuelistDef
## 0-based chapter on the level map.
@export var chapter: int = 0
@export var boss: bool = false
@export var player_hp: int = DEFAULT_HP
@export var hand_size: int = DEFAULT_HAND
@export var max_rounds: int = DEFAULT_ROUNDS
## Echoes each side already has on its track when the duel starts, newest first.
@export var rival_opening: PackedStringArray = PackedStringArray()
@export var player_opening: PackedStringArray = PackedStringArray()
## Card added to the player's deck after the first win here.
@export var reward: String = ""


## The twists this level uses, in Twist order.
func twists() -> Array[int]:
	var out: Array[int] = []
	if not rival_opening.is_empty():
		out.append(Twist.HEAD_START)
	if max_rounds < DEFAULT_ROUNDS:
		out.append(Twist.SHORT_FUSE)
	if hand_size < DEFAULT_HAND:
		out.append(Twist.NARROW_HAND)
	if hand_size > DEFAULT_HAND:
		out.append(Twist.WIDE_HAND)
	if player_hp < DEFAULT_HP:
		out.append(Twist.WORN)
	if not player_opening.is_empty():
		out.append(Twist.KINDLED)
	return out


func has_twist(t: int) -> bool:
	return twists().has(t)
