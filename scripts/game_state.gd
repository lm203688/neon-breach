extends RefCounted
## Persistent settings + meta progression for NEON BREACH.

const Data = preload("res://scripts/data.gd")
const SAVE_VERSION := 1

var save_path := "user://neon_breach_save.json"
var sound_on := true
var reduce_motion := false
var high_contrast := false
var larger_text := false
var runs_completed := 0
var wins := 0
var best_score := 0
var best_act := 0
var best_threat := 0
var unlocked: Array = ["vex"]
var daily_best_score := 0
var daily_best_date := ""
var daily_streak := 0
var daily_last := ""
var seen_intro := false


func default_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"sound_on": true,
		"reduce_motion": false,
		"high_contrast": false,
		"larger_text": false,
		"runs_completed": 0,
		"wins": 0,
		"best_score": 0,
		"best_act": 0,
		"best_threat": 0,
		"unlocked": ["vex"],
		"daily_best_score": 0,
		"daily_best_date": "",
		"daily_streak": 0,
		"daily_last": "",
		"seen_intro": false,
	}


func reset_all() -> void:
	_apply(default_dict())


func load_state() -> void:
	var d: Dictionary = default_dict()
	if FileAccess.file_exists(save_path):
		var f := FileAccess.open(save_path, FileAccess.READ)
		if f != null:
			var parser := JSON.new()
			if parser.parse(f.get_as_text()) == OK and typeof(parser.data) == TYPE_DICTIONARY:
				var parsed: Dictionary = parser.data
				for k in d.keys():
					if parsed.has(k):
						d[k] = parsed[k]
	_apply(d)


func _apply(d: Dictionary) -> void:
	sound_on = bool(d.get("sound_on", true))
	reduce_motion = bool(d.get("reduce_motion", false))
	high_contrast = bool(d.get("high_contrast", false))
	larger_text = bool(d.get("larger_text", false))
	runs_completed = int(d.get("runs_completed", 0))
	wins = int(d.get("wins", 0))
	best_score = int(d.get("best_score", 0))
	best_act = int(d.get("best_act", 0))
	best_threat = int(d.get("best_threat", 0))
	unlocked = []
	for oid in d.get("unlocked", ["vex"]):
		unlocked.append(str(oid))
	if not unlocked.has("vex"):
		unlocked.append("vex")
	daily_best_score = int(d.get("daily_best_score", 0))
	daily_best_date = str(d.get("daily_best_date", ""))
	daily_streak = int(d.get("daily_streak", 0))
	daily_last = str(d.get("daily_last", ""))
	seen_intro = bool(d.get("seen_intro", false))


func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"sound_on": sound_on,
		"reduce_motion": reduce_motion,
		"high_contrast": high_contrast,
		"larger_text": larger_text,
		"runs_completed": runs_completed,
		"wins": wins,
		"best_score": best_score,
		"best_act": best_act,
		"best_threat": best_threat,
		"unlocked": unlocked,
		"daily_best_score": daily_best_score,
		"daily_best_date": daily_best_date,
		"daily_streak": daily_streak,
		"daily_last": daily_last,
		"seen_intro": seen_intro,
	}


func save_state() -> void:
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(to_dict(), "  "))


func is_operator_unlocked(operator_id: String) -> bool:
	return unlocked.has(operator_id)


func threat_max() -> int:
	if wins <= 0:
		return 0
	return mini(4, wins)


func record_run(run, won: bool, date_str: String = "") -> Dictionary:
	if run.recorded:
		return {}
	run.recorded = true
	runs_completed += 1
	var newly_unlocked: Array = []
	if not unlocked.has("mira"):
		unlocked.append("mira")
		newly_unlocked.append("mira")
	if won:
		wins += 1
		if not unlocked.has("hex"):
			unlocked.append("hex")
			newly_unlocked.append("hex")
		if run.threat > best_threat:
			best_threat = run.threat
	var score: int = run.final_score(won)
	if score > best_score:
		best_score = score
	if run.act > best_act:
		best_act = run.act
	if run.daily and date_str != "":
		if score > daily_best_score or daily_best_date != date_str:
			# Keep the best score for each day; overall best tracks the highest daily score.
			if score > daily_best_score:
				daily_best_score = score
			daily_best_date = date_str
		if daily_last != date_str:
			if _is_next_day(daily_last, date_str):
				daily_streak += 1
			else:
				daily_streak = 1
			daily_last = date_str
	save_state()
	return {"newly_unlocked": newly_unlocked, "score": score}


func _date_to_int(s: String) -> int:
	var parts := s.split("-")
	if parts.size() != 3:
		return 0
	return int(parts[0]) * 372 + int(parts[1]) * 31 + int(parts[2])


func _is_next_day(prev_date: String, cur_date: String) -> bool:
	if prev_date == "":
		return false
	# Allow month/year rollover by comparing against the standard Gregorian delta.
	var a := Time.get_unix_time_from_datetime_string(prev_date + "T00:00:00")
	var b := Time.get_unix_time_from_datetime_string(cur_date + "T00:00:00")
	return int(round(b - a)) == 86400


func snapshot() -> Dictionary:
	return {"runs": runs_completed, "wins": wins, "best_score": best_score, "best_act": best_act,
		"unlocked": unlocked.duplicate(), "best_threat": best_threat,
		"daily_best_score": daily_best_score, "daily_best_date": daily_best_date, "daily_streak": daily_streak}