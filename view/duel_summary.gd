class_name DuelSummary
extends RefCounted
## Read-only numbers the duel screen shows: what a side's echoes will fire this round
## and what a round's events added up to. Nothing here changes the duel.

## Kinds in the order the forecast row lists them.
const ORDER: Array[int] = [
	CardDef.Kind.STRIKE, CardDef.Kind.PIERCE, CardDef.Kind.DRAIN, CardDef.Kind.GUARD,
	CardDef.Kind.BREAK, CardDef.Kind.CHARGE, CardDef.Kind.MEND, CardDef.Kind.HUSH,
]


## Echo power per card kind for the echoes on a track, as [[kind, total], ...] in
## ORDER. Kinds with no echo are left out.
static func echo_forecast(book: CardBook, echoes: PackedStringArray, amplify_bonus: int = -1) -> Array[Array]:
	var totals: Dictionary = {}
	for id: String in echoes:
		var card: CardDef = book.get_card(id)
		if card == null:
			continue
		var p: int = card.echo_power if amplify_bonus < 0 else card.play_power + amplify_bonus
		totals[card.kind] = int(totals.get(card.kind, 0)) + p
	var out: Array[Array] = []
	for kind: int in ORDER:
		if totals.has(kind):
			out.append([kind, int(totals[kind])])
	return out


## Adds one round's events into a running tally:
## dealt[side], healed[side], blocked[side] and each side's biggest hit.
static func add_round(tally: Dictionary, events: Array[Dictionary]) -> Dictionary:
	if tally.is_empty():
		tally = {"dealt": [0, 0], "healed": [0, 0], "blocked": [0, 0], "biggest": [{}, {}]}
	for e: Dictionary in events:
		if e["cancelled"]:
			continue
		var side: int = int(e["side"])
		var kind: int = int(e["kind"])
		var amount: int = int(e["amount"])
		if kind == CardDef.Kind.STRIKE or kind == CardDef.Kind.PIERCE or kind == CardDef.Kind.DRAIN:
			tally["dealt"][side] += amount
			tally["blocked"][1 - side] += int(e["blocked"])
			var best: Dictionary = tally["biggest"][side]
			if amount > 0 and (best.is_empty() or amount > int(best["amount"])):
				tally["biggest"][side] = {"card": e["card"], "echo": e["echo"], "amount": amount}
		elif kind == CardDef.Kind.MEND:
			tally["healed"][side] += amount
	return tally


## Index into Strings.TIPS that fits how the player lost.
static func tip_for(tally: Dictionary, rival: DuelistDef) -> int:
	if tally.is_empty():
		return 0
	var best: Dictionary = tally["biggest"][1]
	if not best.is_empty() and bool(best["echo"]):
		return 2
	if rival.style == DuelistDef.Style.WARDEN or int(tally["blocked"][1]) > int(tally["dealt"][0]):
		return 1
	if rival.style == DuelistDef.Style.PLANNER:
		return 3
	return 0
