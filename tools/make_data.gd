extends SceneTree
## Writes data/cards.tres and data/ladder.tres. Run:
## godot --headless --path . -s tools/make_data.gd

const K := CardDef.Kind
const S := DuelistDef.Style

## id, title, kind, play, echo, recoil, text
const CARDS: Array = [
	["jab", "Jab", K.STRIKE, 3, 2, 0, "Quick hit that keeps stinging."],
	["slash", "Slash", K.STRIKE, 5, 1, 0, "Big now, faint later."],
	["slow_fuse", "Slow Fuse", K.STRIKE, 1, 3, 0, "Weak now. Burns hotter as it echoes."],
	["storm", "Gathering Storm", K.STRIKE, 0, 4, 0, "Nothing now. Thunders for three rounds."],
	["wildfire", "Wildfire", K.STRIKE, 7, 3, 1, "Huge hit. Burns you a little each time."],
	["needle", "Needle", K.PIERCE, 2, 2, 0, "Slips past guard."],
	["leech", "Leech", K.DRAIN, 2, 2, 0, "Heals you for the damage it lands."],
	["brace", "Brace", K.GUARD, 5, 2, 0, "Block damage this round."],
	["mirror", "Mirror Ward", K.GUARD, 2, 3, 0, "Light now, sturdy in echo."],
	["bulwark", "Bulwark", K.GUARD, 9, 0, 0, "A wall for one round only."],
	["shatter", "Shatter", K.BREAK, 4, 2, 0, "Strip the rival's guard before attacks land."],
	["focus", "Focus", K.CHARGE, 2, 1, 0, "Every attack this round hits harder."],
	["surge", "Surge", K.CHARGE, 1, 2, 0, "Charge that grows in echo."],
	["patch", "Patch", K.MEND, 4, 1, 0, "Heal now, a little more later."],
	["hush", "Hush", K.HUSH, 1, 1, 0, "Cancel the rival's newest echo."],
	["silence", "Silence", K.HUSH, 2, 0, 0, "Cancel the rival's two newest echoes, once."],
]

## id, title, epithet, hp, style, skill, color, reward, deck
const RIVALS: Array = [
	["pip", "Pip", "the Apprentice", 22, S.BRAWLER, 0.15, "#7fc8f8", "shatter",
		["jab", "jab", "jab", "slash", "slash", "brace", "brace", "patch"]],
	["marrow", "Marrow", "Hedge Knight", 26, S.WARDEN, 0.3, "#9ccf7a", "hush",
		["brace", "brace", "bulwark", "jab", "jab", "slash", "patch", "patch"]],
	["vesper", "Vesper", "of the Twin Blades", 26, S.BRAWLER, 0.45, "#f28aa0", "leech",
		["jab", "jab", "jab", "slash", "focus", "focus", "wildfire", "brace"]],
	["oro", "Oro", "the Patient", 30, S.PLANNER, 0.55, "#f5c26b", "storm",
		["slow_fuse", "slow_fuse", "storm", "mirror", "mirror", "jab", "patch", "brace"]],
	["sable", "Sable", "the Quiet Hand", 30, S.PLANNER, 0.65, "#b39ddb", "surge",
		["hush", "hush", "silence", "needle", "needle", "slow_fuse", "brace", "jab"]],
	["grist", "Grist", "Iron Wall", 36, S.WARDEN, 0.75, "#a1a8b8", "bulwark",
		["bulwark", "brace", "brace", "mirror", "shatter", "leech", "leech", "jab"]],
	["ember", "Ember", "Queen of Cinders", 32, S.BRAWLER, 0.85, "#ff8a50", "wildfire",
		["wildfire", "wildfire", "focus", "surge", "slash", "slash", "jab", "brace"]],
	["last_echo", "The Last Echo", "Keeper of Rounds", 40, S.PLANNER, 0.95, "#e0e0ff", "",
		["storm", "slow_fuse", "surge", "hush", "silence", "shatter", "mirror", "leech", "needle", "wildfire"]],
]

const PLAYER_DECK: Array = ["jab", "jab", "slash", "slow_fuse", "slow_fuse", "brace", "brace", "focus", "patch", "needle"]


func _init() -> void:
	var book: CardBook = CardBook.new()
	for row: Array in CARDS:
		var c: CardDef = CardDef.new()
		c.id = row[0]
		c.title = row[1]
		c.kind = row[2]
		c.play_power = row[3]
		c.echo_power = row[4]
		c.recoil = row[5]
		c.text = row[6]
		book.cards.append(c)
	_save(book, "res://data/cards.tres")
	var ladder: LadderDef = LadderDef.new()
	ladder.book = load("res://data/cards.tres")
	ladder.player_hp = 30
	ladder.player_deck = PackedStringArray(PLAYER_DECK)
	for row: Array in RIVALS:
		var d: DuelistDef = DuelistDef.new()
		d.id = row[0]
		d.title = row[1]
		d.epithet = row[2]
		d.hp = row[3]
		d.style = row[4]
		d.skill = row[5]
		d.color = Color(row[6])
		d.reward = row[7]
		d.deck = PackedStringArray(row[8])
		ladder.rivals.append(d)
	_save(ladder, "res://data/ladder.tres")
	quit()


func _save(res: Resource, path: String) -> void:
	var err: Error = ResourceSaver.save(res, path)
	if err != OK:
		push_error("cannot save %s: %d" % [path, err])
