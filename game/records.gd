class_name Records
extends RefCounted
## What a lead has done best, kept in user://records.cfg: each level's best time, most shards found and whether it was
## ever cleared "unbroken" (no hero fell), and the furthest wave of the Last Stand. A New Game keeps them.

const FILE := "records.cfg"


static func _load() -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.load(SaveDir.path(FILE))
	return cfg


## {time, found, unbroken}, or empty when this lead never cleared the level.
static func level(lead: String, level_id: String) -> Dictionary:
	return _clean(_load().get_value(lead, level_id, {}))


## An entry as it should be, whatever the file holds: empty unless it has a time.
static func _clean(entry: Variant) -> Dictionary:
	if not entry is Dictionary or not _number(entry.get("time")):
		return {}
	return {"time": float(entry.time), "found": int(entry.found) if _number(entry.get("found")) else 0,
		"unbroken": entry.get("unbroken") is bool and entry.unbroken}


static func _number(v: Variant) -> bool:
	return v is float or v is int


## Keeps the best of each part. Returns which of "time", "found" and "unbroken" beat an earlier clear; a first clear
## beats nothing.
static func beat(lead: String, level_id: String, seconds: float, found: int, unbroken: bool) -> Array[String]:
	var out: Array[String] = []
	var cfg := _load()
	var old := _clean(cfg.get_value(lead, level_id, {}))
	var now := {"time": seconds, "found": found, "unbroken": unbroken}
	if not old.is_empty():
		if seconds < float(old.time):
			out.append("time")
		if found > int(old.found):
			out.append("found")
		if unbroken and not bool(old.unbroken):
			out.append("unbroken")
		now = {"time": minf(seconds, float(old.time)), "found": maxi(found, int(old.found)), "unbroken": unbroken or bool(old.unbroken)}
	cfg.set_value(lead, level_id, now)
	cfg.save(SaveDir.path(FILE))
	return out


## The furthest wave this lead reached in the Last Stand; 0 before the first.
static func stand(lead: String) -> int:
	var wave: Variant = _load().get_value("last_stand", lead, 0)
	return int(wave) if _number(wave) else 0


static func beat_stand(lead: String, wave: int) -> bool:
	if wave <= stand(lead):
		return false
	var cfg := _load()
	cfg.set_value("last_stand", lead, wave)
	cfg.save(SaveDir.path(FILE))
	return true


static func clock(seconds: float) -> String:
	var total := int(round(seconds))
	@warning_ignore("integer_division")
	return "%d:%02d" % [total / 60, total % 60]
