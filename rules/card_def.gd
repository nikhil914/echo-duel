class_name CardDef
extends Resource
## One action card. A card fires at play_power on the round it is played and at
## echo_power on each of the next Duel.ECHO_DEPTH rounds.

enum Kind { HUSH, GUARD, BREAK, CHARGE, STRIKE, PIERCE, DRAIN, MEND }

@export var id: String = ""
@export var title: String = ""
@export var kind: Kind = Kind.STRIKE
@export var play_power: int = 0
@export var echo_power: int = 0
## Damage the owner takes whenever the card fires (played or echoed).
@export var recoil: int = 0
@export_multiline var text: String = ""
## A special rule on top of the kind, or "" for none: crescendo, overtone, muffle, feedback
## or resound. Duel applies them.
@export var effect: String = ""
## Card level, 1 to CardLevels.MAX. Levelled copies come from CardBook as "id@level".
@export var level: int = 1


func power(echo: bool) -> int:
	return echo_power if echo else play_power


func is_attack() -> bool:
	return kind == Kind.STRIKE or kind == Kind.PIERCE or kind == Kind.DRAIN


static func kind_name(k: Kind) -> String:
	return str(Kind.keys()[k]).capitalize()
