class_name EchoPower
extends RefCounted
## One power per duel, picked before it starts. A meter fills by one for each of your echoes
## that fires; once it is full you may use the power once that duel. Powers level 1 to 5 with
## Shards: each level fills the meter a little sooner, and level 5 makes the power stronger.

enum { NONE = -1, AMPLIFY, FREEZE, REWIND }

const COUNT: int = 3
const IDS: Array[String] = ["amplify", "freeze", "rewind"]
const MAX: int = 5
## Beat this many rivals to open each power.
const UNLOCK: Array[int] = [5, 20, 40]
## Shards to reach each level, by level.
const COST: Array[int] = [0, 0, 100, 200, 350, 500]
## Echoes needed to fill the meter, by level.
const NEED: Array[int] = [0, 5, 5, 4, 4, 3]
const AMPLIFY_BONUS: int = 1
const FREEZE_ROUNDS: Array[int] = [1, 2]
const REWIND_HEAL: int = 3


static func need(level: int) -> int:
	return NEED[clampi(level, 1, MAX)]


static func cost(to_level: int) -> int:
	return COST[to_level] if to_level >= 2 and to_level <= MAX else 0


static func is_open(power: int, rivals_beaten: int) -> bool:
	return power >= 0 and power < COUNT and rivals_beaten >= UNLOCK[power]
