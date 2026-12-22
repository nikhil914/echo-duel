class_name UpdateLater
extends RefCounted
## "Later" hides the version it was pressed for, and any older one, for three days.

const WAIT: int = 3 * 24 * 60 * 60


static func make(version: int, now: int) -> Dictionary:
	return {"version": version, "at": now}


## A clock set back to before the press ends the wait.
static func hides(later: Dictionary, version: int, now: int) -> bool:
	var waited: int = now - int(later.get("at", 0))
	return version <= int(later.get("version", 0)) and waited >= 0 and waited < WAIT
