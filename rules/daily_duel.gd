class_name DailyDuel
extends RefCounted
## One rival a day, picked from the newest rivals the player has reached and the same all day,
## with its own seed. The first win of the day pays Shards and keeps a streak going.

const PAY: int = 50
const STREAK_PAY: int = 10
const STREAK_CAP: int = 5
const REACH: int = 15
## Rivals beaten before the daily duel opens.
const OPEN_AFTER: int = 3


## Days since 1 January 1970 for a date dictionary with year, month and day.
static func day_number(date: Dictionary) -> int:
	var d: Dictionary = {"year": int(date["year"]), "month": int(date["month"]), "day": int(date["day"]), "hour": 12, "minute": 0, "second": 0}
	return int(Time.get_unix_time_from_datetime_dict(d) / 86400)


static func today() -> int:
	return day_number(Time.get_date_dict_from_system())


static func is_open(rivals_beaten: int) -> bool:
	return rivals_beaten >= OPEN_AFTER


static func pick(day: int, newest: int) -> int:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash("echo-daily-%d" % day)
	return rng.randi_range(maxi(0, newest - REACH), maxi(newest, 0))


static func streak_after(last_day: int, streak: int, day: int) -> int:
	if last_day == day:
		return maxi(streak, 1)
	if last_day == day - 1:
		return streak + 1
	return 1


static func streak_now(last_day: int, streak: int, day: int) -> int:
	return streak if last_day >= day - 1 else 0


static func pay(streak: int) -> int:
	return PAY + STREAK_PAY * (clampi(streak, 1, STREAK_CAP) - 1)
