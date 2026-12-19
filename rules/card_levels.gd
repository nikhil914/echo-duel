class_name CardLevels
extends RefCounted
## Card levels bought with Shards. Level 2 adds 1 to a card's play power and level 3 adds 1 to
## its echo power. A card with no power at that time (Gathering Storm plays for 0) takes the
## point on its other number instead, so every level does something.

const MAX: int = 3
## Shards to reach each level, by level.
const COST: Dictionary = {2: 60, 3: 150}
## Shards a duel pays.
const FIRST_WIN: int = 30
const PER_STAR: int = 10
const REPLAY_WIN: int = 10
const LOSS: int = 5
const BOSS_BONUS: int = 100


static func cost(to_level: int) -> int:
	return int(COST.get(to_level, 0))


## A copy of a card at a level. Level 1 returns the card's own numbers.
static func levelled(base: CardDef, level: int) -> CardDef:
	var c: CardDef = base.duplicate() as CardDef
	c.level = clampi(level, 1, MAX)
	if c.level >= 2:
		if c.play_power > 0:
			c.play_power += 1
		else:
			c.echo_power += 1
	if c.level >= 3:
		if base.echo_power > 0:
			c.echo_power += 1
		else:
			c.play_power += 1
	return c


## The id a duel uses for a card at a level: the plain id at level 1, else "id@level".
static func tag(id: String, level: int) -> String:
	return id if level <= 1 else "%s@%d" % [id, mini(level, MAX)]


static func base_id(id: String) -> String:
	var at: int = id.find("@")
	return id if at < 0 else id.substr(0, at)


## Shards for a finished duel.
static func pay(won: bool, first_win: bool, stars: int, boss: bool) -> int:
	if not won:
		return LOSS
	if not first_win:
		return REPLAY_WIN
	return FIRST_WIN + PER_STAR * stars + (BOSS_BONUS if boss else 0)


## The card level the rival tuning assumes a player has by a level. It trails what a player
## who spends their Shards will have, so upgrades feel like an edge.
static func expected(level: int) -> int:
	if level < 20:
		return 1
	if level < 50:
		return 2
	return 3
