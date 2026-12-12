extends Shell

var ladder: LadderDef = load("res://data/ladder.tres")


func app_title() -> String:
	return "Echo Duel"


func tagline() -> String:
	return "Every card you play comes back for three more rounds."


func accent() -> Color:
	return Color("#7a5af0")


func level_count() -> int:
	return ladder.rivals.size()


func level_name(level: int) -> String:
	return ladder.rivals[level].title


func make_game(level: int) -> Control:
	var view: DuelView = DuelView.new()
	view.setup(ladder, level, int(Time.get_unix_time_from_system() * 1000.0) % 1000000007)
	return view
