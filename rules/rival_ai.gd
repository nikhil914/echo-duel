class_name RivalAi
extends RefCounted
## Picks the rival's card each round.


static func choose(duel: Duel, side: int, _rival: DuelistDef, rng: RandomNumberGenerator) -> int:
	return rng.randi_range(0, duel.sides[side].hand.size() - 1)
