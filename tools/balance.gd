extends SceneTree
## Boss balance with and without progression: every boss level, every lead, at step 0 and at the level's chapter
## step (Progression), with real health and damage. The autopilot fights. Prints a markdown table.
##
##   godot --headless --path . -s res://tools/balance.gd -- [--seeds=10] [--levels=a,b] [--leads=a,b] [--play]
##
## --play measures the levels as people play them (Level.load_play), at the chapter step only; without --levels, every
## level that is not a boss room. A win there is the whole level on one life each, with no retry from a checkpoint.
##
## "Lowest HP" is the lead's health at the end of the closest win (0: the lead fell and the partner won it); a fight whose lowest HP more than doubles from
## step 0 to the chapter step is flagged "retune?" for a retune proposal (the creator decides). One that loses a win,
## or whose lowest HP falls below half of step 0's, is flagged "worse?" (an ability that costs, such as Shelter
## spending Seraphine's heal on a ward). "Hit" and "Walled" are the mean times a fight the lead was hit, and Valen's wall
## stopped something, won or lost.
## For Elyra a second table follows: Rewire's uses per fight (turned, jolted, cancelled) and the damage her turned
## machines dealt beside her own.
## For Lira: readings started, finished and lost, Last Words, the share of the fight she was lifted, and how far the
## nearest enemy free to act was when she began to read (the mean, and how many began with nobody free at all).
## For Xaj: Snatch presses (attempted), swings taken (on bosses and on others), misses, held blows lost to the clock
## (expired) or spent on a guard (blocked) or landed, Short Changes, Double Crosses, and the share of the bosses'
## strikes he took.

const BOSSES := ["protocol", "wardens_gate", "lamp_row", "cinder_vault", "cloister_gate", "oracles_terrace",
	"masons_span", "heart"]
const MAX_FRAMES := 60 * 240

static var _play := false


func _init() -> void:
	var seeds := 10
	var levels: Array = BOSSES
	var leads: Array = ["caelen", "seraphine", "nimue", "valen", "elyra", "lira", "xaj"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seeds="):
			seeds = int(a.trim_prefix("--seeds="))
		elif a.begins_with("--levels="):
			levels = Array(a.trim_prefix("--levels=").split(",", false))
		elif a.begins_with("--leads="):
			leads = Array(a.trim_prefix("--leads=").split(",", false))
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/index.json"))
	_play = OS.get_cmdline_user_args().has("--play")
	if _play and levels == BOSSES:
		levels = (index.levels as Array).filter(func(id: String) -> bool: return not BOSSES.has(id))
	var rewire_rows: Array[String] = []
	var recite_rows: Array[String] = []
	var snatch_rows: Array[String] = []
	print("| Level | Lead | Step | Wins | Lowest HP | Mean frames | Hit | Walled | Flag |")
	print("|---|---|---|---|---|---|---|---|---|")
	for id: String in levels:
		var cs := Progression.chapter_step(id)
		for lead: String in leads:
			if not _in_route(index, lead, id):
				continue
			var base := {}
			for st: int in ([cs] if _play or cs == 0 else [0, cs]):
				var r := _measure(id, lead, st, seeds)
				var flag := ""
				if _play:
					base = r
				if st > 0 and int(base.wins) > 0 and int(r.wins) > 0 and float(r.lowest) > 2.0 * maxf(float(base.lowest), 1.0):
					flag = "retune?"
				elif st > 0 and (int(r.wins) < int(base.wins)
						or (int(base.wins) > 0 and int(r.wins) > 0 and float(r.lowest) < 0.5 * float(base.lowest))):
					flag = "worse?"
				if st == 0:
					base = r
				print("| %s | %s | %d | %d/%d | %.0f | %.0f | %.1f | %.1f | %s |" % [id, lead, st, r.wins, seeds, r.lowest, r.frames, r.hit, r.walled, flag])
				if lead == "lira":
					recite_rows.append("| %s | %d | %.1f | %.1f | %.1f | %.1f | %.0f%% | %.0f | %.1f |" % [id, st, r.reciting, r.recited, r.reading_lost,
						r.last_word, r.lifted, r.read_gap, r.read_free])
				if lead == "xaj":
					snatch_rows.append("| %s | %d | %.1f | %.1f | %.1f | %.1f | %.1f | %.1f | %.1f | %.1f | %.1f | %.0f%% |" % [id, st,
						r.x_attempted, r.x_boss_taken, r.x_small_taken, r.x_missed, r.x_expired, r.x_blocked, r.x_landed,
						r.x_shorted, r.x_doubled, r.x_boss_share])
				if lead == "elyra":
					rewire_rows.append("| %s | %d | %.1f | %.1f | %.1f | %.0f | %.0f |" % [id, st, r.turned, r.jolted, r.cancelled, r.turned_dmg, r.own_dmg])
	if not rewire_rows.is_empty():
		print("")
		print("| Level | Step | Turned | Jolted | Cancelled | Turned machines' damage | Hers |")
		print("|---|---|---|---|---|---|---|")
		for row: String in rewire_rows:
			print(row)
	if not snatch_rows.is_empty():
		print("")
		print("| Level | Step | Presses | Taken (boss) | Taken (others) | Missed | Expired | Blocked | Landed | Short Changes | Double Crosses | Boss strikes taken |")
		print("|---|---|---|---|---|---|---|---|---|---|---|---|")
		for row: String in snatch_rows:
			print(row)
	if not recite_rows.is_empty():
		print("")
		print("| Level | Step | Readings | Finished | Lost | Last Words | Lifted | Nearest free enemy | Nobody free |")
		print("|---|---|---|---|---|---|---|---|---|")
		for row: String in recite_rows:
			print(row)
	quit()


static func _in_route(index: Dictionary, lead: String, id: String) -> bool:
	for c: Dictionary in index.chapters:
		if (c.route[GameScene.route_lead(lead)] as Array).has(id):
			return true
	return false


## Wins, the lead's lowest final health over wins (-1 with none), and mean frames over wins.
static func _measure(id: String, lead: String, step: int, seeds: int) -> Dictionary:
	var wins := 0
	var lowest := INF
	var frames := 0
	var hit := 0
	var walled := 0
	var uses := {"rewired": 0, "jolted": 0, "cancelled": 0, "reciting": 0, "recited": 0, "readingLost": 0, "lastWord": 0}
	var lifted := 0
	var steps := 0
	var gap := 0.0
	var gaps := 0
	var turned_dmg := 0.0
	var own_dmg := 0.0
	var x := {"press": 0, "boss_taken": 0, "small_taken": 0, "missed": 0, "expired": 0, "blocked": 0, "landed": 0,
		"shorted": 0, "doubled": 0, "boss_swings": 0}
	for seed in range(1, seeds + 1):
		var t := Tuning.load_default()
		var w := World.from_level(Level.load_play(id) if _play else Level.load_id(id), lead, t, seed, -1, {}, {lead: step, "orion": step})
		var pilot := Autopilot.new(true)
		var n := 0
		while n < MAX_FRAMES and not w.is_over and not w.is_complete:
			var held := false
			if lead == "xaj":
				for f: Fighter in w.fighters:
					held = held or (f.kind == lead and f.stolen_frames > 0)
			var evs: Array = w.step(pilot.input_for(w))
			if lead == "xaj":
				var kept := false
				for f: Fighter in w.fighters:
					kept = kept or (f.kind == lead and f.stolen_frames > 0)
				_count_snatches(w, evs, lead, held and not kept, x)
			for e: Dictionary in evs:
				if e.case == "walled":
					walled += 1
				elif uses.has(e.case):
					uses[e.case] += 1
					if e.case == "reciting":
						var near := INF
						for f: Fighter in w.fighters:
							if f.team == "enemy" and f.is_alive() and f.awake and not f.state in [Fighter.St.STAGGERED, Fighter.St.PHASE_SHIFT]:
								near = minf(near, absf(f.pos.x - w.fighter(e.id).pos.x))
						if near < INF:
							gap += near
							gaps += 1
				elif e.case == "hit" and w.fighter(e.attacker) != null and w.fighter(e.target) != null \
						and w.fighter(e.target).team == "enemy":
					var by := w.fighter(e.attacker)
					if by.kind == lead:
						own_dmg += float(e.damage)
					elif by.team == "enemy":
						turned_dmg += float(e.damage)
				elif e.case == "hit" and w.fighter(e.target) != null and w.fighter(e.target).kind == lead:
					hit += 1
			n += 1
			steps += 1
			for f: Fighter in w.fighters:
				if f.kind == lead and f.lift_frames > 0:
					lifted += 1
		if w.is_complete:
			wins += 1
			frames += n
			var hp := 0.0
			for f: Fighter in w.fighters:
				if f.kind == lead:
					hp = f.hp
			lowest = minf(lowest, hp)
	return {"wins": wins, "lowest": lowest if wins > 0 else -1.0, "frames": float(frames) / maxf(1.0, float(wins)),
		"hit": float(hit) / float(seeds), "walled": float(walled) / float(seeds),
		"turned": float(uses.rewired) / float(seeds), "jolted": float(uses.jolted) / float(seeds),
		"cancelled": float(uses.cancelled) / float(seeds), "turned_dmg": turned_dmg / float(seeds), "own_dmg": own_dmg / float(seeds),
		"reciting": float(uses.reciting) / float(seeds), "recited": float(uses.recited) / float(seeds),
		"reading_lost": float(uses.readingLost) / float(seeds), "last_word": float(uses.lastWord) / float(seeds),
		"lifted": 100.0 * float(lifted) / maxf(1.0, float(steps)), "read_gap": gap / maxf(1.0, float(gaps)),
		"read_free": float(uses.reciting - gaps) / float(seeds),
		"x_attempted": float(x.press) / float(seeds), "x_boss_taken": float(x.boss_taken) / float(seeds),
		"x_small_taken": float(x.small_taken) / float(seeds), "x_missed": float(x.missed) / float(seeds),
		"x_expired": float(x.expired) / float(seeds), "x_blocked": float(x.blocked) / float(seeds),
		"x_landed": float(x.landed) / float(seeds), "x_shorted": float(x.shorted) / float(seeds),
		"x_doubled": float(x.doubled) / float(seeds),
		"x_boss_share": 100.0 * float(x.boss_taken) / maxf(1.0, float(x.boss_swings))}


## Xaj's Snatch in one step's events. `held`: he held a blow before the step and not after it (it went this step).
static func _count_snatches(w: World, evs: Array, lead: String, held: bool, x: Dictionary) -> void:
	var missed_by := {}
	for e: Dictionary in evs:
		if e.case == "snatchMissed":
			missed_by[int(e.id)] = true
	for e: Dictionary in evs:
		match String(e.case):
			"snatched", "doubleCrossed":
				x.press += 1
				var t := w.fighter(int(e.target))
				if t != null and t.spec.boss:
					x.boss_taken += 1
				else:
					x.small_taken += 1
				if e.case == "doubleCrossed":
					x.doubled += 1
			"snatchMissed":
				x.press += 1
				x.missed += 1
			"shorted":
				x.press += 1
				x.shorted += 1
			"stolenLost":
				# A Double Cross that missed loses the first blow too; that is a miss, not the clock.
				if not missed_by.has(int(e.id)):
					x.expired += 1
			"swing":
				var f := w.fighter(int(e.id))
				if f != null and f.spec.boss and f.current_attack() != null and f.current_attack().is_strike():
					x.boss_swings += 1
			# The held blow went with his hit, or with a cut guarded from the front: once per step.
			"hit", "blocked":
				var by := w.fighter(int(e.attacker))
				if held and by != null and by.kind == lead:
					held = false
					if e.case == "hit":
						x.landed += 1
					else:
						x.blocked += 1
