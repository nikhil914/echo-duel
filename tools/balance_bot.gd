extends SceneTree
## Plays seeded duels for ladder levels with a bot player and prints win rates.
## godot --headless --path . -s tools/balance_bot.gd -- [games=200] [levels=0,1,..] [from=0] [to=99] [skill=0.7]


func _init() -> void:
	var games: int = 200
	var skill: float = 0.7
	var levels: PackedInt32Array = PackedInt32Array()
	var ladder: LadderDef = load("res://data/ladder.tres")
	var from: int = 0
	var to: int = ladder.level_count() - 1
	for arg: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = arg.split("=")
		if kv.size() != 2:
			continue
		match kv[0]:
			"games":
				games = int(kv[1])
			"skill":
				skill = float(kv[1])
			"from":
				from = int(kv[1])
			"to":
				to = int(kv[1])
			"levels":
				for part: String in kv[1].split(","):
					levels.append(int(part))
	if levels.is_empty():
		for i: int in range(from, mini(to + 1, ladder.level_count())):
			levels.append(i)
	print("level  rival            hp  win%  draw%  rounds  hp_left  ms/game  twists")
	for level: int in levels:
		_run_level(ladder, level, skill, games)
	quit()


func _run_level(ladder: LadderDef, level: int, skill: float, games: int) -> void:
	var lv: LevelDef = ladder.levels[level]
	var wins: int = 0
	var draws: int = 0
	var rounds: int = 0
	var hp_left: int = 0
	var usec: int = 0
	for g: int in games:
		var t: int = Time.get_ticks_usec()
		var duel: Duel = Sim.play(ladder, level, skill, Sim.seed_for(level, g))
		usec += Time.get_ticks_usec() - t
		rounds += duel.round
		if duel.winner == 0:
			wins += 1
			hp_left += duel.sides[0].hp
		elif duel.winner == Duel.DRAW:
			draws += 1
	var twists: PackedStringArray = PackedStringArray()
	for tw: int in lv.twists():
		twists.append(str(LevelDef.Twist.keys()[tw]).to_lower())
	print("%5d  %-15s %3d  %4.1f  %5.1f  %6.1f  %7.1f  %7.1f  %s" % [
		level + 1, lv.rival.title, lv.rival.hp,
		100.0 * wins / games, 100.0 * draws / games,
		float(rounds) / games, float(hp_left) / maxi(1, wins),
		usec / 1000.0 / maxi(1, games), ",".join(twists)])
