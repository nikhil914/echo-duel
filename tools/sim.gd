class_name Sim
extends RefCounted
## Bot-vs-rival duels for balance tools and tests. The player side is played by the
## rival AI with the planner style at the given skill.


## Plays one seeded duel of a level to the end and returns it.
static func play(ladder: LadderDef, level: int, skill: float, seed_value: int, deck: PackedStringArray = PackedStringArray()) -> Duel:
	var player: DuelistDef = DuelistDef.new()
	player.style = DuelistDef.Style.PLANNER
	player.skill = skill
	var rival: DuelistDef = ladder.levels[level].rival
	var duel: Duel = ladder.new_duel(level, "You", seed_value, deck)
	var rng_a: RandomNumberGenerator = RandomNumberGenerator.new()
	var rng_b: RandomNumberGenerator = RandomNumberGenerator.new()
	rng_a.seed = seed_value + 2
	rng_b.seed = seed_value + 1
	while not duel.is_over():
		var a: int = RivalAi.choose(duel, 0, player, rng_a)
		var b: int = RivalAi.choose(duel, 1, rival, rng_b)
		duel.play_round(a, b)
	return duel


static func seed_for(level: int, game: int) -> int:
	return level * 100003 + game * 7919 + 1


## Share of games the bot wins, over `games` seeded duels.
static func win_rate(ladder: LadderDef, level: int, skill: float, games: int, deck: PackedStringArray = PackedStringArray()) -> float:
	var wins: int = 0
	for g: int in games:
		if play(ladder, level, skill, seed_for(level, g), deck).winner == 0:
			wins += 1
	return float(wins) / float(maxi(1, games))
