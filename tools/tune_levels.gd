extends SceneTree
## Picks rival health, deck upgrades and, if needed, AI skill for generated levels so an expert bot
## wins about as often as the difficulty curve asks. Writes JSON for make_data.gd.
## godot --headless --path . -s tools/tune_levels.gd -- from=8 to=99 [levels=9,19] [games=48] [out=tools/level_hp.json]
## Then run tools/make_data.gd to rebuild data/ladder.tres.

const MakeData := preload("res://tools/make_data.gd")
const EXPERT: float = 1.0
const HP_FLOOR: int = 20
## Bosses never drop below this much health plus one per two chapters, so they read
## as bosses.
const BOSS_FLOOR: int = 24
const SKILL_FLOOR: float = 0.6
const SLACK: float = 0.08
## Expert win rate at each chapter slot, from the chapter opener to its boss.
const SLOT_SHAPE: Array[float] = [0.0, 0.15, 0.3, 0.2, 0.4, 0.55, 0.45, 0.65, 0.8, 1.0]


## Target expert win rate for a level: high at a chapter's start, lowest at its boss,
## and a little lower every chapter.
static func target(level: int) -> float:
	var c: int = level / LadderDef.CHAPTER_SIZE
	var p: int = level % LadderDef.CHAPTER_SIZE
	if c == 0:
		return 0.6 if p == 8 else 0.42
	var start: float = 0.85 - 0.035 * (c - 1)
	var boss: float = 0.45 - 0.025 * (c - 1)
	return start - (start - boss) * SLOT_SHAPE[p]


func _init() -> void:
	var from: int = 8
	var to: int = 99
	var games: int = 48
	var out: String = "res://tools/level_hp.json"
	var picked: PackedInt32Array = PackedInt32Array()
	for arg: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = arg.split("=")
		if kv.size() != 2:
			continue
		match kv[0]:
			"from":
				from = int(kv[1])
			"to":
				to = int(kv[1])
			"games":
				games = int(kv[1])
			"out":
				out = kv[1]
			"levels":
				for part: String in kv[1].split(","):
					picked.append(int(part))
	if picked.is_empty():
		for level: int in range(from, to + 1):
			picked.append(level)
	var book: CardBook = load("res://data/cards.tres")
	var ladder: LadderDef = MakeData.build_ladder(book, {})
	var result: Dictionary = {}
	for level: int in picked:
		result[str(level)] = _tune(ladder, level, games)
		var r: Dictionary = result[str(level)]
		print("%3d %-15s hp %2d swaps %d skill %.2f win %.2f target %.2f" % [level + 1, ladder.levels[level].rival.title, r["hp"], r["swaps"], r["skill"], r["win"], target(level)])
	var f: FileAccess = FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify(result, "\t", true))
	f.close()
	quit()


func _tune(ladder: LadderDef, level: int, games: int) -> Dictionary:
	var goal: float = target(level)
	var skill: float = MakeData.default_skill(level)
	var swaps: int = MakeData.default_swaps(level)
	var best: Dictionary = _search_hp(ladder, level, swaps, skill, games, goal)
	# Too easy even at full health: upgrade the deck.
	while float(best["win"]) > goal + SLACK and swaps < MakeData.MAX_SWAPS:
		swaps += 1
		best = _closer(best, _search_hp(ladder, level, swaps, skill, games, goal), goal)
	# Too hard at the lowest health: a plainer deck first, then softer play.
	while float(best["win"]) < goal - SLACK and swaps > 0:
		swaps -= 1
		best = _closer(best, _search_hp(ladder, level, swaps, skill, games, goal), goal)
	while float(best["win"]) < goal - SLACK and skill > SKILL_FLOOR + 0.001:
		skill = maxf(SKILL_FLOOR, snappedf(skill - 0.1, 0.01))
		best = _closer(best, _search_hp(ladder, level, swaps, skill, games, goal), goal)
	return best


## Win rate falls as rival health rises, so binary search for the closest health.
func _search_hp(ladder: LadderDef, level: int, swaps: int, skill: float, games: int, goal: float) -> Dictionary:
	var lo: int = _floor(level)
	var hi: int = maxi(lo, MakeData.hp_cap(level))
	var best: Dictionary = {}
	while lo <= hi:
		var hp: int = (lo + hi) / 2
		var w: float = _rate(ladder, level, hp, skill, swaps, games)
		best = _closer(best, {"hp": hp, "skill": skill, "swaps": swaps, "win": w}, goal)
		if w > goal:
			lo = hp + 1
		else:
			hi = hp - 1
	return best


func _floor(level: int) -> int:
	if level % LadderDef.CHAPTER_SIZE == LadderDef.CHAPTER_SIZE - 1:
		return BOSS_FLOOR + level / LadderDef.CHAPTER_SIZE / 2
	return HP_FLOOR


func _closer(a: Dictionary, b: Dictionary, goal: float) -> Dictionary:
	if a.is_empty() or absf(float(b["win"]) - goal) < absf(float(a["win"]) - goal):
		return b
	return a


func _rate(ladder: LadderDef, level: int, hp: int, skill: float, swaps: int, games: int) -> float:
	ladder.levels[level] = MakeData.make_level(ladder, level, hp, skill, swaps)
	return Sim.win_rate(ladder, level, EXPERT, games)
