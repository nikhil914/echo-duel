extends SceneTree
## Plays seeded duels for every ladder level with a bot player and prints win rates.
## godot --headless --path . -s tools/balance_bot.gd -- [games=200] [levels=0,1,..] [skill=0.7]

const PLAYER_STYLE := DuelistDef.Style.PLANNER


func _init() -> void:
	var games: int = 200
	var skill: float = 0.7
	var levels: PackedInt32Array = PackedInt32Array()
	for arg: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = arg.split("=")
		if kv.size() != 2:
			continue
		match kv[0]:
			"games":
				games = int(kv[1])
			"skill":
				skill = float(kv[1])
			"levels":
				for part: String in kv[1].split(","):
					levels.append(int(part))
	var ladder: LadderDef = load("res://data/ladder.tres")
	if levels.is_empty():
		for i: int in ladder.rivals.size():
			levels.append(i)
	var player: DuelistDef = DuelistDef.new()
	player.style = PLAYER_STYLE
	player.skill = skill
	print("level  rival            hp  win%  draw%  rounds  hp_left  ms/pick")
	for level: int in levels:
		_run_level(ladder, level, player, games)
	quit()


func _run_level(ladder: LadderDef, level: int, player: DuelistDef, games: int) -> void:
	var rival: DuelistDef = ladder.rivals[level]
	var decks: Array[PackedStringArray] = [ladder.deck_for_level(level), rival.deck]
	var wins: int = 0
	var draws: int = 0
	var rounds: int = 0
	var hp_left: int = 0
	var picks: int = 0
	var usec: int = 0
	for g: int in games:
		var seed_value: int = level * 100003 + g * 7919 + 1
		var duel: Duel = Duel.new()
		duel.setup(ladder.book, PackedStringArray(["You", rival.title]), PackedInt32Array([ladder.player_hp, rival.hp]), decks, ladder.hand_size, ladder.max_rounds, seed_value)
		var rng_a: RandomNumberGenerator = RandomNumberGenerator.new()
		var rng_b: RandomNumberGenerator = RandomNumberGenerator.new()
		rng_a.seed = seed_value + 2
		rng_b.seed = seed_value + 1
		while not duel.is_over():
			var t: int = Time.get_ticks_usec()
			var a: int = RivalAi.choose(duel, 0, player, rng_a)
			var b: int = RivalAi.choose(duel, 1, rival, rng_b)
			usec += Time.get_ticks_usec() - t
			picks += 2
			duel.play_round(a, b)
		rounds += duel.round
		if duel.winner == 0:
			wins += 1
			hp_left += duel.sides[0].hp
		elif duel.winner == Duel.DRAW:
			draws += 1
	print("%5d  %-15s %3d  %4.1f  %5.1f  %6.1f  %7.1f  %7.2f" % [
		level + 1, rival.title, rival.hp,
		100.0 * wins / games, 100.0 * draws / games,
		float(rounds) / games, float(hp_left) / maxi(1, wins),
		usec / 1000.0 / maxi(1, picks)])
