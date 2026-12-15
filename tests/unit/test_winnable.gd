extends GutTest
## Every level can be won: an expert bot beats each rival within a few seeded tries.

const EXPERT: float = 1.0
const TRIES: int = 30

var ladder: LadderDef


func before_all() -> void:
	ladder = load("res://data/ladder.tres")


func test_every_level_is_winnable() -> void:
	for level: int in ladder.level_count():
		var won: bool = false
		for g: int in TRIES:
			if Sim.play(ladder, level, EXPERT, Sim.seed_for(level, 1000 + g)).winner == 0:
				won = true
				break
		assert_true(won, "level %d (%s) never won in %d tries" % [level + 1, ladder.levels[level].rival.title, TRIES])


func test_level_one_is_won_most_of_the_time() -> void:
	assert_gt(Sim.win_rate(ladder, 0, 0.7, 20), 0.75)
