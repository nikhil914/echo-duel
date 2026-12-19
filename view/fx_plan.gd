class_name FxPlan
extends RefCounted
## Turns a round's event list into a timeline of beats. Every action winds up, travels,
## lands (with a short freeze on big hits) and settles; the next action starts while
## the last one settles, so busy rounds stay short. Pure data, so it can be tested.

enum Speed { NORMAL, FAST, INSTANT }

## Seconds from the end of the rival's reveal to the end of the round, at Normal speed.
const BUDGET: float = 3.2
## Gaps never shrink below this share of their length to fit the budget.
const MIN_SQUEEZE: float = 0.45
const FAST: float = 0.55
## Wind-up plus travel for actions that fly at the other side.
const LEAD_ATTACK: float = 0.2
const LEAD_PIERCE: float = 0.14
const LEAD_SELF: float = 0.08
## Time between one action landing and the next one starting.
const GAP: float = 0.16
const GAP_CANCELLED: float = 0.1
const SETTLE: float = 0.3
## Hit-stop: a base plus a little per point of damage, capped.
const HOLD_BASE: float = 0.04
const HOLD_PER_POINT: float = 0.008
const HOLD_MAX: float = 0.12
const HOLD_MAX_FAST: float = 0.05
const PIERCE_HOLD: float = 0.6


## Builds the beats for events. Each beat: {"event", "start", "impact", "hold"}, in
## seconds from the start of the replay. Instant has no beats.
static func build(events: Array[Dictionary], speed: int, still: bool = false) -> Array[Dictionary]:
	var beats: Array[Dictionary] = []
	if speed == Speed.INSTANT:
		return beats
	var leads: Array[float] = []
	var gaps: Array[float] = []
	var holds: Array[float] = []
	var total: float = 0.0
	for e: Dictionary in events:
		var lead: float = lead_for(e)
		var gap: float = GAP_CANCELLED if e["cancelled"] else GAP
		var h: float = 0.0 if still else hold_for(e, speed)
		leads.append(lead)
		gaps.append(gap)
		holds.append(h)
		total += lead + gap + h
	var squeeze: float = 1.0
	if total > BUDGET:
		var hold_sum: float = 0.0
		for h: float in holds:
			hold_sum += h
		squeeze = clampf((BUDGET - hold_sum) / maxf(0.001, total - hold_sum), MIN_SQUEEZE, 1.0)
	var scale: float = FAST if speed == Speed.FAST else 1.0
	var t: float = 0.0
	for i: int in events.size():
		var start: float = t
		var impact: float = start + leads[i] * squeeze * scale
		beats.append({"event": i, "start": start, "impact": impact, "hold": holds[i]})
		t = impact + holds[i] + gaps[i] * squeeze * scale
	return beats


## Seconds from the first beat to the moment the round can be wrapped up.
static func length(beats: Array[Dictionary], speed: int) -> float:
	if beats.is_empty():
		return 0.0
	var last: Dictionary = beats[beats.size() - 1]
	return float(last["impact"]) + float(last["hold"]) + SETTLE * (FAST if speed == Speed.FAST else 1.0)


static func lead_for(e: Dictionary) -> float:
	if e["cancelled"]:
		return LEAD_SELF
	match int(e["kind"]):
		CardDef.Kind.STRIKE, CardDef.Kind.DRAIN, CardDef.Kind.BREAK, CardDef.Kind.HUSH:
			return LEAD_ATTACK
		CardDef.Kind.PIERCE:
			return LEAD_PIERCE
	return LEAD_SELF


## Freeze on impact: only attacks that land damage, longer for bigger hits.
static func hold_for(e: Dictionary, speed: int) -> float:
	if e["cancelled"] or int(e["amount"]) <= 0:
		return 0.0
	var kind: int = int(e["kind"])
	if kind != CardDef.Kind.STRIKE and kind != CardDef.Kind.PIERCE and kind != CardDef.Kind.DRAIN:
		return 0.0
	var h: float = minf(HOLD_MAX, HOLD_BASE + HOLD_PER_POINT * float(e["amount"]))
	if kind == CardDef.Kind.PIERCE:
		h *= PIERCE_HOLD
	if speed == Speed.FAST:
		h = minf(h, HOLD_MAX_FAST)
	return h


## The saved speed, with the old "Fast replays" switch carried over.
static func saved_speed() -> int:
	return clampi(int(Save.get_value("battle_speed", Speed.NORMAL)), Speed.NORMAL, Speed.INSTANT)


## Lets at most MAX flashes through in any WINDOW seconds, so effects stay under the
## three-flashes-a-second limit for photosensitive players.
class FlashGate:
	extends RefCounted
	const MAX: int = 3
	const WINDOW: float = 1.0
	var _times: Array[float] = []

	func allow(now: float) -> bool:
		while not _times.is_empty() and now - _times[0] >= WINDOW:
			_times.pop_front()
		if _times.size() >= MAX:
			return false
		_times.append(now)
		return true
