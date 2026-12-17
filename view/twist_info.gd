class_name TwistInfo
extends RefCounted
## Player-facing names and one-line rules for a level's twists.


static func title(twist: int) -> String:
	return Strings.TWIST_NAMES[twist]


static func line(lv: LevelDef, twist: int, book: CardBook) -> String:
	var text: String = Strings.TWIST_TEXT[twist]
	match twist:
		LevelDef.Twist.SHORT_FUSE:
			return text % lv.max_rounds
		LevelDef.Twist.WORN:
			return text % lv.player_hp
		LevelDef.Twist.KINDLED:
			var names: PackedStringArray = PackedStringArray()
			for id: String in lv.player_opening:
				names.append(book.get_card(id).title)
			return text % ", ".join(names)
	return text


## The twist a chapter brings in: the one its levels use most that no earlier
## chapter used. -1 when the chapter adds none.
static func new_in_chapter(ladder: LadderDef, chapter: int) -> int:
	var seen: Dictionary = {}
	var r: Vector2i = ladder.chapter_range(chapter)
	for i: int in r.x:
		for t: int in ladder.levels[i].twists():
			seen[t] = true
	var counts: Dictionary = {}
	for i: int in range(r.x, r.y):
		for t: int in ladder.levels[i].twists():
			if not seen.has(t):
				counts[t] = int(counts.get(t, 0)) + 1
	var best: int = -1
	for t: int in counts:
		if best < 0 or int(counts[t]) > int(counts[best]):
			best = t
	return best
