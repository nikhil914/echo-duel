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
## With this many landed attacks in a round, the last one gets a bigger beat.
const FINALE_AT: int = 3
const FINALE_HOLD: float = 1.5


## Builds the beats for events. Each beat: {"event", "start", "impact", "hold",
## "resonant", "finale", "ghost"}, times in seconds from the start of the replay.
## Ghost means an echo is acted out by its see-through copy (Normal speed only).
## Instant has no beats.
static func build(events: Array[Dictionary], speed: int, still: bool = false) -> Array[Dictionary]:
	var beats: Array[Dictionary] = []
	if speed == Speed.INSTANT:
		return beats
	var leads: Array[float] = []
	var gaps: Array[float] = []
	var holds: Array[float] = []
	var total: float = 0.0
	var marks: Array[Dictionary] = accents(events)
	for i: int in events.size():
		var e: Dictionary = events[i]
		var lead: float = lead_for(e)
		var gap: float = GAP_CANCELLED if e["cancelled"] else GAP
		var h: float = 0.0 if still else hold_for(e, speed, bool(marks[i]["finale"]))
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
		beats.append({
			"event": i, "start": start, "impact": impact, "hold": holds[i],
			"resonant": marks[i]["resonant"], "finale": marks[i]["finale"],
			"ghost": bool(events[i]["echo"]) and speed == Speed.NORMAL and not still,
		})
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


## Resonance and the finale for each event, as {"resonant", "finale"}. An effect
## resonates when its side's played card and an echo of the same kind both fire this
## round; the later of the two carries it. With FINALE_AT or more landed attacks in the
## round, the last one is the finale.
static func accents(events: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var landed: int = 0
	var last: int = -1
	for i: int in events.size():
		var e: Dictionary = events[i]
		var resonant: bool = false
		if not e["cancelled"]:
			for j: int in i:
				var f: Dictionary = events[j]
				if not f["cancelled"] and f["side"] == e["side"] and f["kind"] == e["kind"] and bool(f["echo"]) != bool(e["echo"]):
					resonant = true
					break
			if is_attack(int(e["kind"])) and int(e["amount"]) > 0:
				landed += 1
				last = i
		out.append({"resonant": resonant, "finale": false})
	if landed >= FINALE_AT:
		out[last]["finale"] = true
	return out


static func is_attack(kind: int) -> bool:
	return kind == CardDef.Kind.STRIKE or kind == CardDef.Kind.PIERCE or kind == CardDef.Kind.DRAIN


## Freeze on impact: only attacks that land damage, longer for bigger hits.
static func hold_for(e: Dictionary, speed: int, finale: bool = false) -> float:
	if e["cancelled"] or int(e["amount"]) <= 0:
		return 0.0
	var kind: int = int(e["kind"])
	if not is_attack(kind):
		return 0.0
	var cap: float = HOLD_MAX * (FINALE_HOLD if finale else 1.0)
	var h: float = minf(cap, HOLD_BASE + HOLD_PER_POINT * float(e["amount"]) * (FINALE_HOLD if finale else 1.0))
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
