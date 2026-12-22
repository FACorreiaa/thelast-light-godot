class_name World
extends RefCounted
## The whole game state. `step` advances it by one sixtieth of a second and is fully deterministic:
## the same seed and the same inputs always give the same events. A port of the Swift `World`
## (game-proto `swift-final`), checked against it frame by frame by state hash.
##
## Swift's World is a value type full of value types. Every place Swift copies a Fighter, Vec2 or
## Box (`let snapshot = fighters`, `var f = fighters[i]`, `let me = fighters[i]`) copies here too.
## Events are dictionaries keyed like the Swift enum: {"case": "hit", "attacker": 1, ...}.

var tuning: Tuning
var arena_lo: float
var arena_hi: float
## Null in the training room, which is one flat floor.
var level: Level = null

var fighters: Array[Fighter] = []
var controlled_id: int = -1
var frame: int = 0
var hit_stop: int = 0
var is_over: bool = false
var wave_number: int = 0
## Where every platform is on this frame, in the same order as `platforms`.
var platform_boxes: Array[Box] = []
var platforms: Array[Level.Platform] = []
var checkpoint_index: int = -1
## Set of collected pickup ids (keys only).
var collected: Dictionary = {}
var is_complete: bool = false
var boss_id: int = -1
## The boss sworn to the first one, in a level with a pair; -1 for none.
var twin_id: int = -1
## Frames one of a sworn pair has lain down while the other stands.
var vow_frames: int = 0
var boss_down_frames: int = 0
## Set of scene ids already announced (keys only).
var fired_scenes: Dictionary = {}
var strikes: Array[Strike] = []
var platform_deltas: Array[Vec2] = []
## Set of lever and plate ids that are on (keys only).
var signals: Dictionary = {}
## Lever id -> frames until it springs back.
var lever_timers: Dictionary = {}
## Gate id -> how far open, 0.0 (shut) to 1.0.
var gate_open: Dictionary = {}
## Gate id -> index into `platforms` of its block.
var gate_platform: Dictionary = {}
## Port-only: frames the eclipse rhythm has been pulled forward by (a "shift" effect). Read it only through the
## eclipse_* accessors below.
var eclipse_offset: int = 0

## Port-only: the ambush under way (Level.Ambush), -1 for none, its next wave, and the frames until that comes.
var ambush_index: int = -1
var ambush_wave: int = 0
var ambush_delay: int = 0
## Set of ambushes already cleared or behind the checkpoint, by index (keys only).
var ambushes_done: Dictionary = {}
## Ambush index -> the indices into `platforms` of its two walls.
var ambush_walls: Dictionary = {}
## Port-only: the Last Stand, whose waves grow for as long as anyone is standing.
var stand := false

## Each wave is an array of [kind: String, x: float] pairs, x a fraction of the arena width.
var waves: Array = []
var wave_live: bool = false
var wave_delay: int = 0
var switch_cooldown: int = 0
var rng: SeededRandom
var next_id: int = 1
## Port-only: each hero kind's step on its ability track (Progression). Empty is step 0 for all.
var steps: Dictionary = {}


## The training room: one flat floor across the arena.
static func training(p_tuning: Tuning, seed: int, lo: float = 0.0, hi: float = 1400.0) -> World:
	var w := World.new()
	w.tuning = p_tuning
	w.arena_lo = lo
	w.arena_hi = hi
	w.rng = SeededRandom.new(seed)
	w.platforms.append(Level.Platform.make(Box.new(lo - 2000.0, -600.0, hi + 2000.0, 0.0)))
	for p in w.platforms:
		w.platform_boxes.append(p.box.copy())
		w.platform_deltas.append(Vec2.zero())
	return w


## Stage 1: Caelen alone in a grey-box room with a training dummy and looping waves.
static func feel_slice(seed: int, p_tuning: Tuning) -> World:
	var w := World.training(p_tuning, seed)
	w.spawn("dummy", 150.0, 0.0, 1.0)
	w.control(w.spawn("caelen", 380.0, 0.0, 1.0))
	w.set_waves([
		[["scrapDrone", 0.92], ["scrapDrone", 0.99]],
		[["forgedSoldier", 0.95]],
		[["scrapDrone", 0.90], ["scrapDrone", 0.97], ["forgedSoldier", 0.99]],
		[["forgedSoldier", 0.94], ["scrapDrone", 0.02], ["scrapDrone", 0.99], ["scrapDrone", 0.86]],
	], 240)
	return w


## Stage 2: the same room with Orion at Caelen's side. The player can switch between them.
static func partner_slice(seed: int, p_tuning: Tuning, p_steps: Dictionary = {}) -> World:
	var w := feel_slice(seed, p_tuning)
	w.steps = p_steps
	for f in w.fighters:
		if f.team == "hero":
			f.step = int(p_steps.get(f.kind, 0))
	w.spawn("orion", 290.0, 0.0, 1.0)
	return w


## Port-only: the Last Stand. The training room's floor, the lead and Orion, and waves from every region, a boss every
## fifth, for as long as anyone is standing.
static func last_stand(seed: int, p_tuning: Tuning, lead: String, p_steps: Dictionary = {}) -> World:
	var w := World.training(p_tuning, seed)
	w.stand = true
	w.steps = p_steps
	w.control(w.spawn(lead, 700.0, 0.0, 1.0))
	w.spawn("orion", 620.0, 0.0, 1.0)
	w.set_waves(LAST_STAND, 150)
	return w


const LAST_STAND := [
	[["scrapDrone", 0.04], ["scrapDrone", 0.9], ["scrapDrone", 0.97]],
	[["ratborn", 0.03], ["ratborn", 0.08], ["ratborn", 0.95], ["lanternGunner", 0.98]],
	[["zealot", 0.04], ["zealot", 0.96], ["radiantAcolyte", 0.98]],
	[["scaffoldCrawler", 0.25], ["scaffoldCrawler", 0.75], ["forgedSoldier", 0.97]],
	[["lineWarden", 0.9]],
	[["forgedSoldier", 0.03], ["forgedSoldier", 0.97], ["dogmaFrame", 0.93], ["scrapDrone", 0.08]],
	[["smugglerBrute", 0.97], ["ratborn", 0.03], ["ratborn", 0.08], ["ratborn", 0.92]],
	[["solarGuard", 0.96], ["haloDisciple", 0.04], ["zealot", 0.08], ["radiantAcolyte", 0.99]],
	[["standIn", 0.05], ["standIn", 0.3], ["standIn", 0.7], ["standIn", 0.95]],
	[["cinderKing", 0.9]],
	[["nightWeaver", 0.96], ["lanternGunner", 0.03], ["smugglerBrute", 0.9]],
	[["sentryCore", 0.03], ["sentryCore", 0.97], ["forgedSoldier", 0.1], ["dogmaFrame", 0.07]],
	[["solarGuard", 0.03], ["solarGuard", 0.97], ["radiantAcolyte", 0.99], ["zealot", 0.9]],
	[["scaffoldCrawler", 0.2], ["scaffoldCrawler", 0.5], ["scaffoldCrawler", 0.8], ["standIn", 0.04], ["standIn", 0.96]],
	[["lastOracle", 0.9]],
	[["ratborn", 0.02], ["ratborn", 0.06], ["zealot", 0.94], ["zealot", 0.98], ["scrapDrone", 0.1], ["scrapDrone", 0.9]],
	[["smugglerBrute", 0.04], ["solarGuard", 0.96], ["haloDisciple", 0.9]],
	[["nightWeaver", 0.04], ["nightWeaver", 0.96], ["sentryCore", 0.9]],
	[["standIn", 0.04], ["standIn", 0.1], ["standIn", 0.9], ["standIn", 0.96], ["scaffoldCrawler", 0.35], ["scaffoldCrawler", 0.65]],
	[["theProtocol", 0.88]],
]


## Port-only: the Last Stand's wave `n` (from 0). Each time the list comes round, every wave brings one of the first
## four along for each round already survived.
func stand_wave(n: int) -> Array:
	var out: Array = LAST_STAND[n % LAST_STAND.size()].duplicate()
	@warning_ignore("integer_division")
	for r in n / LAST_STAND.size():
		out.append_array(LAST_STAND[(n + r) % 4])
	return out


## A world built from level data. `from_checkpoint` and `p_collected` carry progress across a retry.
static func from_level(p_level: Level, hero: String, p_tuning: Tuning, seed: int,
		from_checkpoint: int = -1, p_collected: Dictionary = {}, p_steps: Dictionary = {}) -> World:
	var w := World.new()
	w.tuning = p_tuning
	w.steps = p_steps
	w.level = p_level
	w.arena_lo = 0.0
	w.arena_hi = p_level.width
	w.rng = SeededRandom.new(seed)
	# Gates are solid blocks that move; they go after the level's own platforms.
	for p in p_level.platforms:
		w.platforms.append(p)
	for g in p_level.gates:
		w.platforms.append(Level.Platform.make(g.box.copy()))
	for n in p_level.gates.size():
		var g := p_level.gates[n]
		w.gate_platform[g.id] = p_level.platforms.size() + n
		# Nothing is on at the start, so an inverted gate starts open.
		w.gate_open[g.id] = 1.0 if g.inverted else 0.0
	# Port-only: an ambush's walls go last, and wait out of the way until it starts.
	for n in p_level.ambushes.size():
		var a := p_level.ambushes[n]
		w.ambush_walls[n] = [w.platforms.size(), w.platforms.size() + 1]
		for x: float in [a.x0 - AMBUSH_WALL, a.x1]:
			w.platforms.append(Level.Platform.make(Box.new(x, a.y - 20.0, x + AMBUSH_WALL, a.y + AMBUSH_HEIGHT)))
	for p in w.platforms:
		w.platform_boxes.append(p.box_at(0) if p_level.eclipse_solid(p, 0) else _eclipsed(p))
	for walls: Array in w.ambush_walls.values():
		for i: int in walls:
			w.platform_boxes[i] = _eclipsed(w.platforms[i])
	for g in p_level.gates:
		if g.inverted and w.gate_platform.has(g.id):
			w.platform_boxes[int(w.gate_platform[g.id])] = g.box.offset(0.0, g.box.max_y - g.box.min_y + 20.0)
	for _p in w.platforms:
		w.platform_deltas.append(Vec2.zero())
	w.collected = p_collected.duplicate()
	w.checkpoint_index = mini(from_checkpoint, p_level.checkpoints.size() - 1)
	var origin: Vec2 = p_level.checkpoints[w.checkpoint_index] if w.checkpoint_index >= 0 else p_level.start
	w.control(w.spawn(hero, origin.x, origin.y, 1.0))
	if w.checkpoint_index >= 0:
		for n in p_level.ambushes.size():
			if origin.x >= p_level.ambushes[n].x1:
				w.ambushes_done[n] = true
	if p_level.partner != null:
		var p := p_level.partner
		var joined := p.pos.x <= origin.x + 130.0
		w.spawn(p.kind, origin.x - 50.0 if joined else p.pos.x, origin.y if joined else p.pos.y, 1.0)
		w.fighters[w.fighters.size() - 1].awake = joined
	# After a retry, what was behind the checkpoint stays gone.
	for e in p_level.enemies:
		if w.checkpoint_index < 0 or e.pos.x > origin.x - 100.0 or p_tuning.spec(e.kind).immortal:
			w.spawn(e.kind, e.pos.x, e.pos.y, -1.0)
			w.fighters[w.fighters.size() - 1].awake = p_tuning.spec(e.kind).brain == ""
	if p_level.boss != null:
		w.boss_id = w.spawn(p_level.boss.kind, p_level.boss.pos.x, p_level.boss.pos.y, -1.0)
		w.fighters[w.fighters.size() - 1].awake = false
	if p_level.twin != null:
		w.twin_id = w.spawn(p_level.twin.kind, p_level.twin.pos.x, p_level.twin.pos.y, -1.0)
		w.fighters[w.fighters.size() - 1].awake = false
	return w


# MARK: Lookup


## The fighter the player controls, or null. A live object: read it, do not change it.
func controlled() -> Fighter:
	return fighter(controlled_id)


func boss() -> Fighter:
	return fighter(boss_id) if boss_id >= 0 else null


func twin() -> Fighter:
	return fighter(twin_id) if twin_id >= 0 else null


## The other one of a sworn pair, for either of them; -1 for anyone else.
func sworn_partner(id: int) -> int:
	if boss_id < 0 or twin_id < 0:
		return -1
	if id == boss_id:
		return twin_id
	return boss_id if id == twin_id else -1


func fighter(id: int) -> Fighter:
	for f in fighters:
		if f.id == id:
			return f
	return null


func index_of(id: int) -> int:
	for i in fighters.size():
		if fighters[i].id == id:
			return i
	return -1


# MARK: Setup


## Adds a fighter and returns its id. `p_facing` null faces it toward the middle of the arena;
## `p_spec` null uses the tuning's spec for the kind.
func spawn(kind: String, x: float, y: float = 0.0, p_facing: Variant = null, p_spec: Specs.FighterSpec = null) -> int:
	var id := next_id
	next_id += 1
	var mid := (arena_lo + arena_hi) / 2.0
	var facing: float = float(p_facing) if p_facing != null else (1.0 if x <= mid else -1.0)
	var spec := p_spec if p_spec != null else tuning.spec(kind)
	var f := Fighter.make(id, kind, Fighter.team_of(kind), spec, Vec2.new(x, y), facing)
	if f.spec.lifetime > 0:
		f.expires = f.spec.lifetime
	if f.team == "hero":
		f.step = int(steps.get(kind, 0))
	fighters.append(f)
	return id


func control(id: int) -> void:
	controlled_id = id


func set_waves(p_waves: Array, first_delay: int) -> void:
	waves = p_waves
	wave_delay = first_delay


# MARK: Step


func step(input: InputFrame) -> Array:
	if is_over:
		return []
	var ci := index_of(controlled_id)
	if ci >= 0:
		_latch(fighters[ci], input)
	if hit_stop > 0:
		hit_stop -= 1
		# Port-only: a press during hit-stop is still fresh for Sunburst (Progression) on the next simulated frame.
		if ci >= 0 and input.attack and fighters[ci].step > 0 and Progression.has(fighters[ci], "sunburst"):
			fighters[ci].stop_press = true
		return []

	var events: Array = []
	var explosions: Array[int] = []
	if switch_cooldown > 0:
		switch_cooldown -= 1
	if input.switch_hero and switch_cooldown == 0:
		var other := _other_hero()
		if other >= 0:
			_pass_control(other, events)
	for i in platforms.size():
		if platforms[i].moves() and platforms[i].eclipse == 0:
			var nb := platforms[i].box_at(frame + 1)
			platform_deltas[i] = Vec2.new(nb.min_x - platform_boxes[i].min_x, nb.min_y - platform_boxes[i].min_y)
			platform_boxes[i] = nb
	if level != null and level.eclipse_period > 0:
		_eclipse_platforms(events)
	var snapshot: Array[Fighter] = []
	for g in fighters:
		snapshot.append(g.copy())
	var lead_snap: Fighter = null
	for g in snapshot:
		if g.id == controlled_id:
			lead_snap = g
			break
	for i in fighters.size():
		var f := fighters[i].copy()
		var inp := InputFrame.neutral()
		if f.id == controlled_id:
			inp = input
		elif f.is_alive() and not f.awake and f.team == "hero":
			# A companion waiting to be found.
			if lead_snap != null and lead_snap.is_alive() and absf(lead_snap.pos.x - f.pos.x) <= tuning.join_range \
					and absf(lead_snap.pos.y - f.pos.y) <= 120.0:
				f.awake = true
				f.facing = lead_snap.facing
				events.append({"case": "joined", "id": f.id})
		elif f.team == "enemy" and ambush_index >= 0 and not in_ambush(f):
			# Port-only: whoever an ambush left outside waits until it opens. Nobody inside could get at them.
			pass
		elif f.is_alive() and not f.awake:
			var noticed := false
			for s in snapshot:
				if s.team == "hero" and s.is_alive() and s.awake and absf(s.pos.x - f.pos.x) <= tuning.wake_range \
						and absf(s.pos.y - f.pos.y) <= tuning.wake_height:
					noticed = true
					break
			# Port-only: the two that do not simply see a hero coming (Stand-in, Scaffold Crawler).
			if f.spec.brain == "StandInBrain":
				noticed = _stand_in_turns(f, snapshot)
			elif f.spec.brain == "CrawlerBrain" and not f.on_ground:
				noticed = _passed_under(f, snapshot)
				if noticed:
					f.ai_aux3 = CRAWLER_STIR
			if noticed:
				f.awake = true
				f.ai_aux = 0
				if f.spec.wake_delay > 0:
					f.ai_cooldown = f.spec.wake_delay
				events.append({"case": "woke", "id": f.id})
			elif f.spec.run_speed > 0.0 and not f.spec.rooted and not f.spec.boss and not _clings(f):
				# Paces back and forth until a hero comes close.
				f.patrol_frames += 1
				if f.patrol_frames >= tuning.patrol_turn_frames:
					f.patrol_frames = 0
					f.facing = -f.facing
				inp = InputFrame.make(f.facing * tuning.patrol_speed)
		elif f.is_alive() and f.holding and f.team == "hero":
			# Holding a plate: stays put, facing the way the lead went.
			if lead_snap != null:
				inp = InputFrame.make((1.0 if lead_snap.pos.x >= f.pos.x else -1.0) * 0.02)
		elif f.is_alive() and f.spec.brain != "":
			# A boss sees the whole room, even from the air.
			var sight: float = tuning.enemy_sight_height if f.team == "enemy" and not f.spec.boss else INF
			var foes: Array[Fighter] = []
			var allies: Array[Fighter] = []
			for s in snapshot:
				if opposed(s, f) and s.is_alive() and not s.spec.immortal and absf(s.pos.y - f.pos.y) <= sight \
						and (s.team == "enemy" or s.awake):
					# Port-only: a Stand-in that has not turned is left alone; whether to strike it is the player's choice.
					if s.spec.brain == "StandInBrain" and not s.awake:
						continue
					foes.append(s)
			# A decoy is nobody's ally: the partner neither follows it nor counts it. A turned machine's allies are
			# the heroes; its own side still counts it as theirs (a boss's help stays its help, Rewire).
			for s in snapshot:
				if (s.team == f.team if f.turned_frames == 0 else not opposed(s, f)) and s.is_alive() and not s.spec.is_decoy:
					allies.append(s)
			inp = Brains.think(f.spec.brain, f, foes, allies, tuning, rng)
			# Port-only (Rewire): a jolted enemy cannot start an attack, nor call on its special.
			if f.jolted_frames > 0:
				inp.attack = false
				inp.special = false
				f.attack_buffer = 0
				f.special_buffer = 0
			# Port-only (Progression): the room-wide calls the partner brain cannot make, before _navigate so its
			# eclipse stripping still applies.
			if f.team == "hero" and f.step > 0 and (shelter_wanted(f) or switchback_wanted(f)):
				inp.special = true
			# Valen under AI: when to hold, and what to do while holding. Step 0 included: the hold is his from the start.
			if f.state == Fighter.St.HOLD_LINE:
				inp = holding_input(f)
			elif f.state == Fighter.St.RECITE:
				# Lira under AI reads to the end: whoever has the stick is guarding her.
				inp = InputFrame.make(0.0, false, false, false, false, read_on_wanted(f))
			elif f.spec.special.get("case", "") == "recite":
				# Step 0 included: Recite is hers from the start.
				var word := last_word_wanted(f)
				if word != 0.0 or recite_wanted(f):
					inp = InputFrame.make(word * Brains.FACING_NUDGE, false, false, false, false, true)
			elif f.spec.special.get("case", "") == "hold":
				var toward := hold_wanted(f)
				if toward != 0.0:
					inp = InputFrame.make(toward * Brains.FACING_NUDGE, false, false, false, false, true)
			elif f.spec.special.get("case", "") == "rewire" and f.is_actionable() and (rewire_wanted(f) or overclock_wanted(f)):
				# Elyra under AI. Step 0 included: Rewire is hers from the start.
				inp.special = true
			elif f.spec.special.get("case", "") == "snatch" and f.is_actionable() and (snatch_wanted(f) or short_change_wanted(f)):
				# Xaj under AI, by the bot's rule; never Double Cross (double_cross_wanted is the player's only).
				inp.special = true
			if f.team == "hero" and level != null:
				_navigate(f, inp, lead_snap)
			_latch(f, inp)
		if _update(f, inp, events):
			explosions.append(f.id)
		_integrate(f, inp, events)
		if f.descending and f.on_ground:
			f.descending = false
			f.enter(Fighter.St.STAGGERED, tuning.protocol_land_open)
			events.append({"case": "bossLanded", "id": f.id})
		fighters[i] = f

	_hold_back(snapshot)
	_shoulder(events)
	_resolve_commands(events)
	_resolve_rewires(events)
	_resolve_specials(events)
	_resolve_lifts(events)
	_resolve_snatches(events)
	_fade_summons(events)
	_resolve_hits(events)
	_apply_effects(events)
	_update_strikes(events)
	for id in explosions:
		_explode(id, events)
	_puzzle_rules(events)
	_level_rules(events)
	_ambush_rules(events)
	_housekeeping(events)
	_lost_readings(events)
	_cue_scenes(events)
	frame += 1
	return events


static func _has_event(events: Array, case_name: String, id: int = -1) -> bool:
	for e: Dictionary in events:
		if e["case"] == case_name and (id < 0 or int(e.get("id", -1)) == id):
			return true
	return false


## Announces each story scene once, when what sets it off happens.
func _cue_scenes(events: Array) -> void:
	if level == null or fired_scenes.size() >= level.scenes.size():
		return
	for trigger in level.scenes:
		if fired_scenes.has(trigger.scene):
			continue
		var due := false
		match String(trigger.cue["case"]):
			"start":
				due = true
			"reach":
				var c := controlled()
				due = (c.pos.x if c != null else -INF) >= float(trigger.cue["_0"])
			"partnerJoins":
				due = _has_event(events, "joined")
			"bossWakes":
				due = boss_id >= 0 and _has_event(events, "woke", boss_id)
			"raised":
				due = _has_event(events, "raised")
			"complete":
				due = _has_event(events, "levelComplete")
		if due:
			fired_scenes[trigger.scene] = true
			events.append({"case": "scene", "id": trigger.scene})


## The living hero the player is not controlling, or -1.
func _other_hero() -> int:
	for f in fighters:
		if f.team == "hero" and f.is_alive() and f.awake and not f.spec.is_decoy and f.id != controlled_id:
			return f.id
	return -1


func _pass_control(id: int, events: Array) -> void:
	# Whoever is left standing on a plate stays to hold it.
	var old := index_of(controlled_id)
	if old >= 0 and fighters[old].is_alive() and plate_under(fighters[old]) != null:
		fighters[old].holding = true
		events.append({"case": "holding", "id": fighters[old].id})
	var nw := index_of(id)
	if nw >= 0:
		fighters[nw].holding = false
	controlled_id = id
	switch_cooldown = tuning.switch_cooldown
	events.append({"case": "controlChanged", "id": id})


## Remembers a press for a few frames, so pressing slightly early still counts.
func _latch(f: Fighter, inp: InputFrame) -> void:
	if inp.attack:
		f.attack_buffer = tuning.attack_buffer
	if inp.jump:
		f.jump_buffer = tuning.jump_buffer
	if inp.dodge:
		f.dodge_buffer = tuning.dodge_buffer
	if inp.special:
		f.special_buffer = tuning.special_buffer


# MARK: State machine


## Returns true when the fighter explodes on this frame.
func _update(f: Fighter, inp: InputFrame, events: Array) -> bool:
	var explodes := false
	f.state_frame += 1
	f.since_hit += 1
	# Port-only: a fresh press this frame, or one made during the hit-stop just ended (Sunburst, Progression).
	var press := inp.attack or f.stop_press
	f.stop_press = false
	if f.dodge_cooldown > 0:
		f.dodge_cooldown -= 1
	if f.invulnerable > 0:
		f.invulnerable -= 1
	if f.special_cooldown > 0:
		f.special_cooldown -= 1
	if f.marked_frames > 0:
		f.marked_frames -= 1
		# Port-only: Break Guard's broken shield (Progression) goes with the mark.
		if f.marked_frames == 0:
			f.mark_breaks_guard = false
	if f.slow_frames > 0:
		f.slow_frames -= 1
	# Port-only: a stolen blow (Snatch, Xaj) runs out; a fallen Xaj's goes quietly.
	if f.stolen_frames > 0 and not f.is_alive():
		f.stolen_frames = 0
		f.stolen_damage = 0.0
	elif f.stolen_frames > 0:
		f.stolen_frames -= 1
		if f.stolen_frames == 0:
			f.stolen_damage = 0.0
			events.append({"case": "stolenLost", "id": f.id})
	if f.shorted_frames > 0:
		f.shorted_frames -= 1
	# Port-only: Rewire's clocks (Elyra). An overclocked machine attacks with no gap, then burns out.
	if f.overclock_frames > 0:
		f.overclock_frames -= 1
		f.ai_cooldown = 0
		if f.overclock_frames == 0 and f.is_alive():
			f.turned_frames = 0
			f.turned_by = -1
			f.hp = 0.0
			f.enter(Fighter.St.DEAD)
			events.append({"case": "burnedOut", "id": f.id})
			events.append({"case": "died", "id": f.id})
	if f.turned_frames > 0:
		f.turned_frames -= 1
		if f.turned_frames == 0:
			f.turned_by = -1
			events.append({"case": "unrewired", "id": f.id})
	if f.jolted_frames > 0:
		f.jolted_frames -= 1
	# Port-only: Recite's lift (Lira).
	if f.lift_frames > 0:
		f.lift_frames -= 1
		if f.lift_frames == 0:
			events.append({"case": "unlifted", "id": f.id})
	# Port-only: the slice-2 ability clocks (Progression).
	if f.shelter_frames > 0:
		f.shelter_frames -= 1
	if f.sunburst_frames > 0:
		f.sunburst_frames -= 1
	if f.backstab_frames > 0:
		f.backstab_frames -= 1
		if f.backstab_frames == 0:
			f.backstab_for = -1

	match f.state:
		Fighter.St.DEAD:
			if f.on_ground:
				f.vel.x = 0.0
		Fighter.St.HITSTUN, Fighter.St.STAGGERED:
			if f.on_ground or f.thrown:
				f.vel.x *= tuning.hitstun_friction
			if f.state_frame >= f.state_duration:
				f.enter(Fighter.St.IDLE)
		Fighter.St.PHASE_SHIFT:
			f.vel.x = 0.0
			if f.state_frame >= f.state_duration:
				f.enter(Fighter.St.IDLE if f.on_ground else Fighter.St.AIR)
		Fighter.St.GUARD_STANCE:
			if f.on_ground:
				f.vel.x = 0.0
			if f.state_frame >= f.state_duration:
				f.enter(Fighter.St.IDLE if f.on_ground else Fighter.St.AIR)
		Fighter.St.HOLD_LINE:
			# Port-only: Valen stands where he is until time, a dodge, a hit or the ground ends it.
			f.vel.x = 0.0
			if not f.on_ground:
				f.enter(Fighter.St.AIR)
			elif _can_dodge(f):
				_start_dodge(f, inp, events)
			elif f.attack_buffer > 0 and Progression.has(f, "answering_light"):
				# Answering Light (Progression): the wall is thrown the way it faces, whatever the stick says.
				_start_slot(f, "answering_light", InputFrame.neutral(), events)
			elif f.state_frame >= f.state_duration:
				f.enter(Fighter.St.IDLE)
			elif inp.move_x * f.facing > 0.1 and Progression.has(f, "advance") and _can_advance(f):
				f.vel.x = f.facing * float(Progression.load_default().ability(f.kind, "advance").speed)
		Fighter.St.SNATCH:
			# Port-only: Xaj's reach. Nothing pressed during it does anything, now or after.
			f.vel.x = 0.0
			f.attack_buffer = 0
			f.jump_buffer = 0
			f.dodge_buffer = 0
			f.special_buffer = 0
			if not f.on_ground:
				f.enter(Fighter.St.AIR)
			elif f.state_frame >= f.state_duration:
				f.enter(Fighter.St.IDLE)
		Fighter.St.RECITE:
			# Port-only: Lira reads where she stands. A dodge or the ground going ends it here, a hit elsewhere; each
			# leaves `reading` set, and _lost_readings settles it. Only the hand on the stick dodges out of it.
			f.vel.x = 0.0
			if f.special_buffer > 0:
				# Read On (Progression). Any other press is used up, so it cannot fire Last Word as the reading ends.
				f.special_buffer = 0
				var on := Progression.load_default().ability(f.kind, "read_on") if Progression.has(f, "read_on") else {}
				if not on.is_empty() and not f.read_on and f.state_frame >= int(on["from"]):
					f.read_on = true
					f.state_duration += int(on["frames"])
					events.append({"case": "readOn", "id": f.id})
			if not f.on_ground:
				f.enter(Fighter.St.AIR)
			elif f.id == controlled_id and _can_dodge(f):
				_start_dodge(f, inp, events)
			elif f.state_frame >= f.state_duration:
				var sp := f.spec.special
				f.reading = false
				f.special_cooldown = int(sp["cooldown"])
				f.lift_order = int(Progression.load_default().ability(f.kind, "read_on")["liftFrames"] if f.read_on else sp["liftFrames"])
				f.enter(Fighter.St.IDLE)
				events.append({"case": "recited", "id": f.id, "frames": f.lift_order})
		Fighter.St.FUSE:
			var sd := f.spec.self_destruct
			f.vel.x = inp.move_x * f.spec.run_speed * sd.speed_factor
			if absf(inp.move_x) > 0.01:
				f.facing = 1.0 if inp.move_x > 0.0 else -1.0
			if f.state_frame >= sd.fuse:
				explodes = true
		Fighter.St.DODGE:
			var d := f.spec.dodge
			f.vel.x = f.facing * d.speed
			# Port-only: Shadowstep (Progression) remembers the first enemy this dodge passes through.
			if f.step > 0 and f.passed_id < 0 and Progression.has(f, "shadowstep"):
				f.passed_id = _overlapping_foe(f)
			if f.step > 0 and press and Progression.has(f, "sunburst") \
					and f.state_frame >= d.duration - int(Progression.load_default().ability(f.kind, "sunburst").late):
				# Port-only: Sunburst (Progression). A fresh press late in the dodge bursts out of it.
				f.dodge_cooldown = d.cooldown
				f.vel.x = 0.0
				_start_slot(f, "sunburst", inp, events)
			elif f.interpose_for >= 0 and not _interpose_ahead(f):
				# Port-only: Interpose (Progression) stops at the partner's side, however close it started; refused
				# there, it runs on as a whole plain dodge.
				if _interpose_refused(f):
					f.interpose_for = -1
				else:
					_end_dodge(f, events)
			elif f.state_frame >= d.duration:
				_end_dodge(f, events)
		Fighter.St.ATTACK:
			var i := f.attack_index
			var a := f.current_attack()
			if f.on_ground:
				var moving := f.state_frame < a.windup + a.active and not (a.holds_still and f.state_frame < a.windup)
				f.vel.x = f.facing * a.lunge if moving else 0.0
			elif f.flying:
				f.vel.x = 0.0
			if f.state_frame == a.windup and not a.is_strike():
				f.pending_effect = i
			if not f.spec.boss and f.state_frame >= a.chain_from() and f.attack_buffer > 0 and f.on_ground \
					and f.slot == "" and (f.riposte_frames > 0 or i + 1 < f.spec.attacks.size() or _finisher_id(f) != ""):
				# Port-only: just after a parry, a Riposte; past the kit's last swing, an unlocked finisher
				# (Progression). Ability swings never chain.
				if f.riposte_frames > 0:
					f.riposte_frames = 0
					_start_slot(f, "riposte", inp, events)
				elif i + 1 < f.spec.attacks.size():
					_start_attack(f, i + 1, inp, events)
				else:
					_start_slot(f, _finisher_id(f), inp, events)
			elif f.state_frame >= a.windup + a.active and _can_dodge(f):
				_start_dodge(f, inp, events)
			elif f.state_frame >= swing_total(f, a):
				f.enter(Fighter.St.IDLE if f.on_ground else Fighter.St.AIR)
		Fighter.St.IDLE, Fighter.St.RUN, Fighter.St.AIR:
			if absf(inp.move_x) > 0.01:
				f.facing = 1.0 if inp.move_x > 0.0 else -1.0
			var target := inp.move_x * f.spec.run_speed \
				* (1.0 if f.on_ground or f.spec.hovers or f.flying else tuning.air_control) \
				* (tuning.slow_factor if f.slow_frames > 0 else 1.0)
			var rate: float
			if absf(inp.move_x) <= 0.01:
				rate = tuning.ground_decel if f.on_ground else tuning.air_decel
			elif target * f.vel.x < 0.0:
				rate = tuning.turn_accel
			else:
				rate = tuning.ground_accel if f.on_ground else tuning.air_accel
			# Momentum is for the hand on the stick. Brains steer in small corrections and get exact speed.
			var change: float = rate / Tuning.FRAMES_PER_SECOND if f.id == controlled_id else INF
			f.vel.x += Sw.max_d(-change, Sw.min_d(change, target - f.vel.x))
			if f.step > 0 and f.special_buffer > 0 and Progression.has(f, "switchback") and standing_decoy(f) >= 0:
				# Port-only: Switchback (Progression). Special while her decoy stands swaps them, cooldown or not;
				# the world does it with the decoys.
				f.special_buffer = 0
				f.wants_switch = true
			elif f.step > 0 and f.special_buffer > 0 and Progression.has(f, "overclock") and overclockable(f):
				# Port-only: Overclock (Progression). Special while a machine she turned, or a person she jolted, stands;
				# cooldown or not. The world does it.
				f.special_buffer = 0
				f.wants_overclock = true
			elif f.step > 0 and f.special_buffer > 0 and f.lift_frames > 0 and Progression.has(f, "last_word"):
				# Port-only: Last Word (Progression). Special while the lift holds spends what is left of it, cooldown or
				# not; the world ends it on both. This frame's tick is already off the clock, hence the 1.
				f.special_buffer = 0
				var left := f.lift_frames + 1
				_start_slot(f, "last_word", inp, events)
				@warning_ignore("integer_division")
				f.swing_scale = (f.slot_attack.damage + float(left / int(Progression.load_default().ability(f.kind, "last_word")["framesPerDamage"]))) / f.slot_attack.damage
				f.special_cooldown = int(f.spec.special["cooldown"])
				f.lift_order = -1
				events.append({"case": "lastWord", "id": f.id, "frames": left})
			elif f.step > 0 and f.special_buffer > 0 and f.stolen_frames > 0 and not f.doubled and f.on_ground \
					and Progression.has(f, "double_cross"):
				# Port-only: Double Cross (Progression). Special while a stolen blow is held snatches again, cooldown or
				# not; the world finds what he takes.
				f.special_buffer = 0
				f.vel.x = 0.0
				f.attack_buffer = 0
				f.jump_buffer = 0
				f.dodge_buffer = 0
				f.enter(Fighter.St.SNATCH, int(f.spec.special["reachFrames"]))
				f.wants_snatch = true
			elif f.special_buffer > 0 and f.special_cooldown == 0 and not f.spec.special.is_empty():
				f.special_buffer = 0
				var sp := f.spec.special
				match String(sp["case"]):
					"command":
						# Marking needs the other fighters, so the world does it after everyone has moved.
						f.wants_command = true
					"adapt":
						if absf(inp.move_x) > 0.01:
							f.facing = 1.0 if inp.move_x > 0.0 else -1.0
						f.special_cooldown = int(sp["cooldown"])
						f.enter(Fighter.St.GUARD_STANCE, int(sp["window"]))
						events.append({"case": "guarded", "id": f.id})
					"heal", "decoy":
						f.wants_special = true
					"rewire":
						# Port-only: Elyra's Rewire needs the other fighters; the world does it after everyone has moved.
						f.wants_rewire = true
					"hold":
						# Port-only: Hold the Line. A press in the air is used up and costs nothing.
						if f.on_ground:
							f.vel.x = 0.0
							f.special_cooldown = int(sp["cooldown"])
							# An attack or dodge pressed before the hold must not throw the wall or end the hold.
							f.attack_buffer = 0
							f.dodge_buffer = 0
							f.enter(Fighter.St.HOLD_LINE, int(sp["frames"]))
							events.append({"case": "heldLine", "id": f.id})
					"recite":
						# Port-only: Recite. In the air, or with nobody awake near, a press is used up and costs nothing.
						if recite_open(f):
							f.vel.x = 0.0
							f.attack_buffer = 0
							f.dodge_buffer = 0
							f.reading = true
							f.read_on = false
							f.enter(Fighter.St.RECITE, int(sp["frames"]))
							events.append({"case": "reciting", "id": f.id})
					"snatch":
						# Port-only: Snatch. A press in the air, or while a stolen blow is held, is used up and costs
						# nothing. On the ground he reaches; the world finds what he takes after everyone has moved.
						if f.on_ground and f.stolen_frames == 0:
							f.vel.x = 0.0
							f.attack_buffer = 0
							f.jump_buffer = 0
							f.dodge_buffer = 0
							f.enter(Fighter.St.SNATCH, int(sp["reachFrames"]))
							f.wants_snatch = true
			elif _can_dodge(f):
				_start_dodge(f, inp, events)
			elif f.attack_buffer > 0 and f.riposte_frames > 0:
				f.riposte_frames = 0
				_start_slot(f, "riposte", inp, events)
			elif press and f.sunburst_frames > 0:
				f.sunburst_frames = 0
				_start_slot(f, "sunburst", inp, events)
			elif f.attack_buffer > 0 and f.backstab_frames > 0 and _backstab_ready(f):
				var foe := fighter(f.backstab_for)
				f.backstab_frames = 0
				f.backstab_for = -1
				_start_slot(f, "shadowstep", inp, events)
				f.facing = 1.0 if foe.pos.x >= f.pos.x else -1.0
			elif f.attack_buffer > 0 and not f.spec.attacks.is_empty():
				var idx := mini(f.next_attack, f.spec.attacks.size() - 1) if f.spec.boss or f.spec.chooses_attacks else 0
				_start_attack(f, idx, inp, events)
			else:
				if f.jump_buffer > 0 and f.spec.jump_speed > 0.0 and (f.on_ground or f.coyote > 0):
					f.jump_buffer = 0
					f.coyote = 0
					f.vel.y = f.spec.jump_speed
					f.on_ground = false
					events.append({"case": "jumped", "id": f.id})
				var nxt: Fighter.St = Fighter.St.AIR if not f.on_ground \
					else (Fighter.St.RUN if absf(inp.move_x) > 0.1 else Fighter.St.IDLE)
				if nxt != f.state:
					f.enter(nxt)

	if f.attack_buffer > 0:
		f.attack_buffer -= 1
	if f.jump_buffer > 0:
		f.jump_buffer -= 1
	if f.dodge_buffer > 0:
		f.dodge_buffer -= 1
	if f.special_buffer > 0:
		f.special_buffer -= 1
	if f.riposte_frames > 0:
		f.riposte_frames -= 1
	return explodes


## Port-only: whether Lira may start a reading: on the ground, with an awake enemy as near as enemies wake (a boss at
## any height).
func recite_open(f: Fighter) -> bool:
	if not f.on_ground:
		return false
	for e in fighters:
		if opposed(e, f) and e.is_alive() and e.awake and absf(e.pos.x - f.pos.x) <= tuning.wake_range \
				and (e.spec.boss or absf(e.pos.y - f.pos.y) <= tuning.wake_height):
			return true
	return false


## Port-only: Turn the Page (Progression) throws whoever it hurt, whatever they were doing: staggered, mid-swing or in
## the air. Not a boss, nor what is rooted or armored; a lit drone still goes off. A longer stagger is kept.
func _throw(a: int, t: int, effect: Dictionary, events: Array) -> void:
	var me := fighters[a]
	var g := fighters[t]
	if not g.is_alive() or g.spec.boss or g.spec.rooted or g.spec.armored \
			or g.state in [Fighter.St.FUSE, Fighter.St.PHASE_SHIFT]:
		return
	var frames := int(effect["throwFrames"])
	if not (g.state == Fighter.St.STAGGERED and g.state_duration - g.state_frame > frames):
		g.enter(Fighter.St.HITSTUN, frames)
	var way := me.facing if g.pos.x == me.pos.x else (1.0 if g.pos.x > me.pos.x else -1.0)
	g.vel.x = way * float(effect["throw"])
	g.thrown = true
	events.append({"case": "thrown", "id": g.id, "by": me.id})


## Port-only: a finished reading lifts every hero standing with her, however far; Last Word ends it on both.
func _resolve_lifts(events: Array) -> void:
	for by in fighters:
		if by.lift_order == 0:
			continue
		for f in fighters:
			if by.lift_order < 0:
				if f.lift_frames > 0:
					f.lift_frames = 0
					events.append({"case": "unlifted", "id": f.id})
			elif f.team == "hero" and f.is_alive() and f.awake and not f.spec.is_decoy:
				f.lift_frames = by.lift_order
				events.append({"case": "lifted", "id": f.id, "by": by.id})
		by.lift_order = 0


## Port-only: how much harder a lifted hero hits.
func lift_scale(f: Fighter) -> float:
	return float(tuning.lira.special["damageScale"]) if f.lift_frames > 0 else 1.0


## Port-only: how long `f`'s swing `a` lasts: a lifted hero recovers sooner.
func swing_total(f: Fighter, a: Specs.AttackSpec) -> int:
	if f.lift_frames <= 0:
		return a.total()
	@warning_ignore("integer_division")
	return a.total() - a.recovery / int(tuning.lira.special["recoveryCut"])


## Port-only: a reading that ended before its time, however it did, is lost and costs the short cooldown.
func _lost_readings(events: Array) -> void:
	for f in fighters:
		if f.reading and f.state != Fighter.St.RECITE:
			f.reading = false
			f.special_cooldown = int(f.spec.special["lostCooldown"])
			events.append({"case": "readingLost", "id": f.id})


func _can_dodge(f: Fighter) -> bool:
	return f.dodge_buffer > 0 and f.spec.dodge != null and f.dodge_cooldown == 0 and f.on_ground


func _start_attack(f: Fighter, index: int, inp: InputFrame, events: Array) -> void:
	if absf(inp.move_x) > 0.01:
		f.facing = 1.0 if inp.move_x > 0.0 else -1.0
	f.attack_buffer = 0
	f.hit_ids = {}
	f.swing_scale = 1.0
	f.enter_attack(index)
	events.append({"case": "swing", "id": f.id, "index": index})


## Port-only: starts ability `id`'s own swing (Progression), drawn like the kit swing its `pose` names.
func _start_slot(f: Fighter, id: String, inp: InputFrame, events: Array) -> void:
	var p := Progression.load_default()
	var pose := int(p.ability(f.kind, id).get("pose", 0))
	if absf(inp.move_x) > 0.01:
		f.facing = 1.0 if inp.move_x > 0.0 else -1.0
	f.attack_buffer = 0
	f.hit_ids = {}
	f.swing_scale = 1.0
	f.enter_attack(pose)
	f.slot = id
	f.slot_attack = p.slot(f.kind, id)
	events.append({"case": "swing", "id": f.id, "index": pose, "slot": id})


## Port-only: the unlocked swing that ends `f`'s chain, or "".
static func _finisher_id(f: Fighter) -> String:
	if f.step <= 0:
		return ""
	match f.kind:
		"caelen":
			return "full_arc" if Progression.has(f, "full_arc") else ""
		"orion":
			return "follow_through" if Progression.has(f, "follow_through") else ""
		"seraphine":
			return "binding_bolt" if Progression.has(f, "binding_bolt") else ""
		"elyra":
			return "tether" if Progression.has(f, "tether") else ""
		"lira":
			return "turn_page" if Progression.has(f, "turn_page") else ""
		"xaj":
			return "closing_cut" if Progression.has(f, "closing_cut") else ""
	return ""


## Port-only: the swing a press would chain `f`'s current one into (the ATTACK branch's order), or null.
func _next_link(f: Fighter) -> Specs.AttackSpec:
	if f.spec.boss or f.slot != "":
		return null
	if f.riposte_frames > 0:
		return Progression.load_default().slot(f.kind, "riposte")
	if f.attack_index + 1 < f.spec.attacks.size():
		return f.spec.attacks[f.attack_index + 1]
	var fin := _finisher_id(f)
	return Progression.load_default().slot(f.kind, fin) if fin != "" else null


## Port-only (Progression): on eclipse ground, whether an attack pressed now would start a next link (a chain's,
## or an ability window's) that outlasts the ground under `f`.
func link_outlasts_ground(f: Fighter) -> bool:
	if level == null or level.eclipse_period <= 0 or f.step <= 0 or not f.on_ground:
		return false
	var next := _next_link(f) if f.state == Fighter.St.ATTACK else window_slot(f)
	var rest := f.current_attack().total() - f.state_frame if f.state == Fighter.St.ATTACK else 0
	return next != null and eclipse_escape(f, float(rest + next.total())) != 0.0


## Port-only: the slot a fresh attack press would start out of an ability window (Sunburst, Shadowstep), or null.
func window_slot(f: Fighter) -> Specs.AttackSpec:
	if f.step <= 0:
		return null
	# Read before the step, whose clocks run first: a window with one frame left is gone when the press is read.
	if f.backstab_frames > 1:
		return Progression.load_default().slot(f.kind, "shadowstep")
	if Brains.sunburst_open(f):
		return Progression.load_default().slot(f.kind, "sunburst")
	return null


## Port-only (Progression, bots): Shelter is worth casting now. The heal is ready and a hero it would reach, not yet
## warded, has an enemy strike about to land on them.
func shelter_wanted(f: Fighter) -> bool:
	if f.step <= 0 or not Progression.has(f, "shelter") or f.special_cooldown != 0 or not f.is_actionable():
		return false
	var reach := float(f.spec.special["range"])
	for g in fighters:
		if g.team != f.team or not g.is_alive() or not g.awake or g.spec.is_decoy or g.shelter_frames > 0 \
				or absf(g.pos.x - f.pos.x) > reach or absf(g.pos.y - f.pos.y) > 220.0:
			continue
		for e in fighters:
			var a := e.current_attack()
			if e.team == f.team or not e.is_alive() or not e.awake or a == null or not a.is_strike() \
					or e.attack_phase() != Fighter.Phase.WINDUP:
				continue
			if a.windup - e.state_frame <= 12 \
					and absf(e.pos.x - g.pos.x) <= g.spec.width / 2.0 + e.spec.width / 2.0 + a.reach + 40.0:
				return true
	return false


## Port-only (Progression, bots): Switchback is worth it now. Her decoy stands, unswapped, with an enemy between
## them, or enemies close on both her sides.
func switchback_wanted(f: Fighter) -> bool:
	if f.step <= 0 or not Progression.has(f, "switchback"):
		return false
	var di := standing_decoy(f)
	if di < 0 or _switch_refused(f, fighters[di]):
		return false
	var d := fighters[di]
	var left := false
	var right := false
	for e in fighters:
		if e.team == f.team or not e.is_alive() or not e.awake or e.spec.is_decoy:
			continue
		if absf(d.pos.x - f.pos.x) > 80.0 and (e.pos.x - f.pos.x) * (e.pos.x - d.pos.x) < 0.0:
			return true
		if absf(e.pos.x - f.pos.x) <= 150.0 and absf(e.pos.y - f.pos.y) <= 120.0:
			if e.pos.x < f.pos.x:
				left = true
			else:
				right = true
	return left and right


func _start_dodge(f: Fighter, inp: InputFrame, events: Array) -> void:
	if absf(inp.move_x) > 0.01:
		f.facing = 1.0 if inp.move_x > 0.0 else -1.0
	f.dodge_buffer = 0
	f.enter(Fighter.St.DODGE)
	# Port-only: Shadowstep (Progression) counts only enemies this dodge passes; a dodge cut short forgets.
	f.passed_id = -1
	if Progression.has(f, "shoulder"):
		f.hit_ids = {}
	if f.step > 0 and f.special_cooldown == 0 and Progression.has(f, "interpose"):
		f.interpose_for = _interpose_target(f)
	events.append({"case": "dodged", "id": f.id})


## Port-only: the living hero `f` is dodging toward, within Interpose's reach (Progression); -1 for none.
func _interpose_target(f: Fighter) -> int:
	var reach := float(Progression.load_default().ability(f.kind, "interpose").reach)
	for g in fighters:
		if g.id != f.id and g.team == f.team and g.is_alive() and not g.spec.is_decoy:
			var dx := g.pos.x - f.pos.x
			# At about the same height: a partner on a ledge above or below cannot be guarded from here.
			if dx * f.facing > 0.0 and absf(dx) <= reach and absf(g.pos.y - f.pos.y) <= INTERPOSE_HEIGHT:
				return g.id
	return -1


func _end_dodge(f: Fighter, events: Array) -> void:
	f.dodge_cooldown = f.spec.dodge.cooldown
	f.vel.x = 0.0
	if f.interpose_for >= 0 and _interpose_refused(f):
		f.interpose_for = -1
	if f.interpose_for >= 0:
		# Port-only: Interpose (Progression) ends in Adapt's guard at the partner's side.
		var sp := f.spec.special
		f.special_cooldown = int(sp["cooldown"])
		f.enter(Fighter.St.GUARD_STANCE, int(sp["window"]))
		events.append({"case": "guarded", "id": f.id})
	else:
		f.enter(Fighter.St.IDLE if f.on_ground else Fighter.St.AIR)
	# Port-only: Shadowstep (Progression). Through an enemy and out behind it: its back is open for a while.
	if f.passed_id >= 0:
		var foe := fighter(f.passed_id)
		f.passed_id = -1
		if foe != null and foe.is_alive() and (foe.pos.x - f.pos.x) * f.facing < 0.0:
			f.backstab_for = foe.id
			f.backstab_frames = int(Progression.load_default().ability(f.kind, "shadowstep").window)
			events.append({"case": "shadowed", "id": f.id, "target": foe.id})
	# Port-only: Sunburst (Progression) stays open for a fresh press just after the dodge.
	if f.step > 0 and Progression.has(f, "sunburst"):
		f.sunburst_frames = int(Progression.load_default().ability(f.kind, "sunburst").after)


## Port-only: the first living enemy whose body `f`'s overlaps (Shadowstep); -1 for none.
func _overlapping_foe(f: Fighter) -> int:
	var me := f.hurtbox()
	for g in fighters:
		if opposed(g, f) and g.is_alive() and not g.spec.is_decoy and g.hurtbox().intersects(me):
			return g.id
	return -1


## Port-only: whether Shadowstep's target is still there to strike; when it is not, the window closes and the press
## is a plain swing.
func _backstab_ready(f: Fighter) -> bool:
	var foe := fighter(f.backstab_for)
	if foe != null and foe.is_alive():
		return true
	f.backstab_frames = 0
	f.backstab_for = -1
	return false


## Port-only: whether `attacker`'s swing goes through `target`'s frontal shield (Shadowstep); never a boss's.
static func _pierces(attacker: Fighter, target: Fighter) -> bool:
	return attacker.slot != "" and not target.spec.boss \
		and bool(Progression.load_default().ability(attacker.kind, attacker.slot).get("ignoresShield", false))


## Port-only: no Interpose guard in the air, or on eclipse ground that goes (or should form) before it ends: the
## dodge stays plain and Adapt stays ready.
func _interpose_refused(f: Fighter) -> bool:
	return not f.on_ground or eclipse_clear(f) != 0.0 or eclipse_escape(f, float(f.spec.special["window"])) != 0.0


## Port-only: whether an Interpose dodge still has ground to cover to its partner. A partner gone or fallen
## drops the Interpose, and the dodge runs on as a plain one.
func _interpose_ahead(f: Fighter) -> bool:
	var g := fighter(f.interpose_for)
	if g == null or not g.is_alive():
		f.interpose_for = -1
		return true
	return (g.pos.x - f.pos.x) * f.facing > (f.spec.width + g.spec.width) / 2.0


## Port-only: index of a hero guarding for `target_id` (Interpose) close enough to take its hits; -1 for none.
## Keyed on the interposer's own track (only a hero at step 3 ever has `interpose_for` set), and at about the
## target's height.
func _interposer(target_id: int, target_x: float, target_y: float) -> int:
	for i in fighters.size():
		var g := fighters[i]
		if g.interpose_for == target_id and g.state == Fighter.St.GUARD_STANCE and g.is_alive():
			var redirect := float(Progression.load_default().ability(g.kind, "interpose").redirect)
			if absf(g.pos.x - target_x) <= redirect and absf(g.pos.y - target_y) <= INTERPOSE_HEIGHT:
				return i
	return -1


func _integrate(f: Fighter, inp: InputFrame, events: Array) -> void:
	var dt := 1.0 / Tuning.FRAMES_PER_SECOND
	var half := f.spec.width / 2.0
	var height := f.spec.height

	# A moving platform carries whoever stands on it.
	if f.on_ground and f.ground_index >= 0:
		f.pos.x += platform_deltas[f.ground_index].x
		f.pos.y += platform_deltas[f.ground_index].y
	if f.flying and f.is_alive():
		f.vel.y = Sw.max_d(-320.0, Sw.min_d(320.0, (tuning.protocol_flight_height - f.pos.y) * 4.0))
	elif f.state == Fighter.St.DODGE or (f.spec.hovers and f.is_alive()) or _clings(f):
		f.vel.y = 0.0
	elif not f.on_ground:
		var cut := f.vel.y > 0.0 and f.id == controlled_id and not inp.jump_held
		f.vel.y = Sw.max_d(f.vel.y - tuning.gravity * (tuning.jump_cut_gravity if cut else 1.0) * dt, -tuning.max_fall_speed)

	# Machines do not walk off an edge by themselves. A hit can still knock them off.
	var blocked := false
	if f.team == "enemy" and f.on_ground and f.vel.x != 0.0 and f.state != Fighter.St.HITSTUN and f.state != Fighter.St.DEAD:
		var probe := f.pos.x + (1.0 if f.vel.x > 0.0 else -1.0) * (half + 6.0)
		if not has_ground(probe, f.pos.y):
			f.vel.x = 0.0
			blocked = true

	# Port-only: a hero's lunge or dodge on the ground stops at the edge of eclipse ground that is gone or about to
	# go, instead of carrying them over the gap. In the air a swing keeps the jump's carry. Ordinary pits keep
	# Swift's rule.
	if f.team == "hero" and f.on_ground and f.vel.x != 0.0 and (f.state == Fighter.St.ATTACK or f.state == Fighter.St.DODGE) \
			and level != null and level.eclipse_period > 0:
		var edge := f.pos.x + (1.0 if f.vel.x > 0.0 else -1.0) * (half + 6.0)
		if _eclipse_edge_unsafe(f, edge):
			f.vel.x = 0.0

	# Sideways, stopped by walls.
	var from_x := f.pos.x
	f.pos.x += f.vel.x * dt
	for i in platform_boxes.size():
		if platforms[i].one_way:
			continue
		var b := platform_boxes[i]
		if not (f.pos.y < b.max_y - 0.5 and f.pos.y + height > b.min_y + 0.5 and f.pos.x + half > b.min_x and f.pos.x - half < b.max_x):
			continue
		var from_left := from_x <= b.min_x or (from_x < b.max_x and from_x < (b.min_x + b.max_x) / 2.0)
		f.pos.x = b.min_x - half if from_left else b.max_x + half
		f.vel.x = 0.0
		blocked = true
	var clamped := Sw.min_d(Sw.max_d(f.pos.x, arena_lo + half), arena_hi - half)
	if clamped != f.pos.x:
		f.pos.x = clamped
		blocked = true
	if blocked and not f.awake:
		f.facing = -f.facing
		f.patrol_frames = 0

	# Up and down: land on the highest surface crossed, bump the head on solid undersides.
	var from_y := f.pos.y
	f.pos.y += f.vel.y * dt
	var support := -1
	var support_top := -INF
	for i in platform_boxes.size():
		var b := platform_boxes[i]
		if not (f.pos.x + half > b.min_x + 0.5 and f.pos.x - half < b.max_x - 0.5):
			continue
		# Port-only: a Crawler that lets go falls past the ledges, down to where its prey walks.
		if platforms[i].one_way and f.spec.brain == "CrawlerBrain":
			continue
		if f.vel.y <= 0.0 and from_y >= b.max_y - 0.5 and f.pos.y <= b.max_y + 0.01:
			if b.max_y > support_top or (b.max_y == support_top and platforms[i].moves()):
				support = i
				support_top = b.max_y
		elif not platforms[i].one_way and f.vel.y > 0.0 and from_y + height <= b.min_y + 0.5 and f.pos.y + height >= b.min_y:
			f.pos.y = b.min_y - height
			f.vel.y = 0.0
	if support >= 0:
		f.pos.y = support_top
		f.vel.y = 0.0
		f.ground_index = support
		if not f.on_ground:
			f.on_ground = true
			events.append({"case": "landed", "id": f.id})
		# Eclipse ground is not safe: a respawn there could land on nothing (port-only; Swift has none).
		if f.team == "hero" and f.is_alive() and not platforms[support].moves() and not _over_eclipse(f):
			f.last_safe = f.pos.copy()
	else:
		f.on_ground = false
		f.ground_index = -1
	if f.on_ground:
		f.coyote = tuning.coyote_frames
	elif f.coyote > 0:
		f.coyote -= 1


## Gets the AI partner over the level: it jumps the walls and gaps it can clear, waits for hazards,
## and does not step into a pit. What it cannot cross it skips by regrouping.
func _navigate(f: Fighter, inp: InputFrame, leader: Fighter) -> void:
	# Port-only: in the air over an eclipse level, do not steer from above floor to above none.
	if level != null and level.eclipse_period > 0 and not f.on_ground:
		if eclipse_air_unsafe(f, inp.move_x):
			inp.move_x = 0.0
		return
	# Port-only: once a finisher is unlocked (Progression) the brain carries a started chain, which keeps the
	# partner swinging in place; on eclipse ground, the next link is not pressed when it would outlast the ground.
	if link_outlasts_ground(f):
		inp.attack = false
		f.attack_buffer = 0
	if level == null or not f.on_ground or not f.is_actionable():
		return
	var half := f.spec.width / 2.0
	var y := f.pos.y

	# Port-only: standing on eclipse ground that is about to go, get off it first; standing where eclipse ground
	# should form, get out of its way.
	var way_out := eclipse_clear(f)
	if way_out == 0.0:
		way_out = eclipse_escape(f)
	if way_out != 0.0:
		inp.move_x = way_out
		inp.attack = false
		inp.dodge = false
		inp.jump = false
		inp.special = false
		return
	# Port-only: no jumping or standing guard on eclipse ground when the time it takes would eat the time to get
	# off it.
	var grounded_jump_risky := eclipse_escape(f, ECLIPSE_JUMP_FRAMES) != 0.0
	if grounded_jump_risky:
		inp.jump = false
		inp.special = false

	# The leader is on a floor just above: try to jump up to it.
	# (Port-only: not across eclipse ground that is gone or going.)
	if leader != null and leader.on_ground and leader.pos.y - y > 40.0 and absf(leader.pos.x - f.pos.x) < 140.0 \
			and f.spec.jump_speed > 0.0 and not eclipse_blocks(f, 1.0 if leader.pos.x >= f.pos.x else -1.0) \
			and not grounded_jump_risky:
		inp.jump = true
		return
	if not absf(inp.move_x) > 0.1:
		return
	var dir := 1.0 if inp.move_x > 0.0 else -1.0

	for h in level.hazards:
		var near := h.box.min_x - (f.pos.x + half) if dir > 0.0 else (f.pos.x - half) - h.box.max_x
		if not (near > -(h.box.max_x - h.box.min_x) - f.spec.width and near < 50.0):
			continue
		if h.is_on(frame) or h.frames_until_on(frame) < 45:
			inp.move_x = 0.0
			return

	# Port-only: eclipse ground that is gone or will go before the partner is across, or that is waiting to form.
	if eclipse_blocks(f, dir) or eclipse_held(f, dir):
		inp.move_x = 0.0
		return

	for i in platform_boxes.size():
		var b := platform_boxes[i]
		if platforms[i].one_way or not (b.max_y > y + 1.0) or not (b.min_y < y + f.spec.height):
			continue
		var gap := b.min_x - (f.pos.x + half) if dir > 0.0 else (f.pos.x - half) - b.max_x
		if not (gap >= -1.0 and gap < 34.0):
			continue
		if b.max_y - y <= 105.0 and f.spec.jump_speed > 0.0 and not grounded_jump_risky:
			inp.jump = true
		else:
			inp.move_x = 0.0
		return

	if not has_ground(f.pos.x + dir * (half + 26.0), y):
		if _surface(f, dir, y, 70.0, 165.0, 60.0, 200.0) and f.spec.jump_speed > 0.0 and not grounded_jump_risky:
			inp.jump = true
		elif not _surface(f, dir, y, half, 60.0, 1.0, 400.0):
			inp.move_x = 0.0


func _surface(f: Fighter, dir: float, y: float, near: float, far: float, above: float, below: float) -> bool:
	var x0 := Sw.min_d(f.pos.x + dir * near, f.pos.x + dir * far)
	var x1 := Sw.max_d(f.pos.x + dir * near, f.pos.x + dir * far)
	for b in platform_boxes:
		if b.max_x > x0 and b.min_x < x1 and b.max_y <= y + above and b.max_y >= y - below:
			return true
	return false


## Puts a partner that was left behind next to the leader.
func _regroup_partner(events: Array) -> void:
	var lc := controlled()
	if lc == null or not lc.is_alive() or not lc.on_ground or lc.last_safe == null:
		return
	var lead := lc.copy()
	var spot := lead.last_safe
	for i in fighters.size():
		if not (fighters[i].team == "hero" and fighters[i].id != controlled_id and fighters[i].is_alive()
				and fighters[i].awake and not fighters[i].spec.is_decoy):
			continue
		var f := fighters[i].copy()
		var apart := absf(f.pos.y - lead.pos.y) > tuning.partner_stranded_height and f.on_ground
		f.stranded_frames = f.stranded_frames + 1 if apart else 0
		# A partner holding a plate is only fetched once the lead has gone well on.
		var kill := level.kill_y if level != null else -INF
		var lost := absf(f.pos.x - lead.pos.x) > tuning.partner_regroup_distance \
			or (not f.holding and f.stranded_frames >= tuning.partner_stranded_frames) or f.pos.y < kill + 40.0
		if lost:
			f.holding = false
			f.pos = spot.copy()
			f.vel = Vec2.zero()
			f.on_ground = false
			f.ground_index = -1
			f.stranded_frames = 0
			if f.state != Fighter.St.HITSTUN:
				f.enter(Fighter.St.IDLE)
			f.invulnerable = maxi(f.invulnerable, 30)
			events.append({"case": "regrouped", "id": f.id, "at": Vec2.new(spot.x, spot.y + f.spec.height / 2.0)})
		fighters[i] = f


# MARK: Puzzles


## Levers thrown by heroes' swings and springing back; plates under heroes; gates sliding toward what
## their inputs ask. A gate will not shut on someone standing in its way.
func _puzzle_rules(events: Array) -> void:
	if level == null:
		return
	for lever in level.levers:
		if lever_timers.has(lever.id):
			var left: int = lever_timers[lever.id]
			if left <= 1:
				lever_timers.erase(lever.id)
				signals.erase(lever.id)
				events.append({"case": "lever", "id": lever.id, "on": false})
			else:
				lever_timers[lever.id] = left - 1
		var tag := -1000 - lever.id
		var bells: Array[Level.Gate] = []
		for g in level.gates:
			if g.in_order and g.opens_with.has(lever.id):
				bells.append(g)
		for i in fighters.size():
			if not (fighters[i].team == "hero" and fighters[i].is_alive() and not fighters[i].spec.is_decoy):
				continue
			var box := fighters[i].hitbox()
			if box == null or not box.intersects(lever.box()) or fighters[i].hit_ids.has(tag):
				continue
			# Only the lead rings a bell.
			if not bells.is_empty() and fighters[i].id != controlled_id:
				continue
			fighters[i].hit_ids[tag] = true
			if not signals.has(lever.id):
				var out_of_order: Level.Gate = null
				for g in bells:
					var at := g.opens_with.find(lever.id)
					if at >= 0 and at > 0 and not signals.has(g.opens_with[at - 1]):
						out_of_order = g
						break
				if out_of_order != null:
					# Out of order: the bells of that gate fall silent.
					for id in out_of_order.opens_with:
						if signals.has(id):
							signals.erase(id)
							lever_timers.erase(id)
							events.append({"case": "lever", "id": id, "on": false})
					events.append({"case": "discord", "gate": out_of_order.id})
					continue
				signals[lever.id] = true
				events.append({"case": "lever", "id": lever.id, "on": true})
			if lever.hold_frames > 0:
				lever_timers[lever.id] = lever.hold_frames
	for i in fighters.size():
		if fighters[i].spec.needs_light:
			fighters[i].in_light = is_lit(fighters[i])
	for plate in level.plates:
		var down := false
		for f in fighters:
			if f.team == "hero" and f.is_alive():
				var p := plate_under(f)
				if p != null and p.id == plate.id:
					down = true
					break
		if down != signals.has(plate.id):
			if down:
				signals[plate.id] = true
			else:
				signals.erase(plate.id)
			events.append({"case": "plate", "id": plate.id, "down": down})
	for gate in level.gates:
		if not gate_platform.has(gate.id) or not gate_open.has(gate.id):
			continue
		var p: int = gate_platform[gate.id]
		var open: float = gate_open[gate.id]
		var target := 1.0 if wants_open(gate) else 0.0
		if open == target:
			platform_deltas[p] = Vec2.zero()
			continue
		# Someone under it holds a closing gate up.
		if target < open:
			var under := false
			for f in fighters:
				if f.is_alive() and f.hurtbox().intersects(gate.box):
					under = true
					break
			if under:
				platform_deltas[p] = Vec2.zero()
				continue
		if open == 0.0 or open == 1.0:
			events.append({"case": "gate", "id": gate.id, "opening": target > open})
		var nxt := Sw.min_d(1.0, open + tuning.gate_speed) if target > open else Sw.max_d(0.0, open - tuning.gate_speed)
		gate_open[gate.id] = nxt
		var lift := nxt * (gate.box.max_y - gate.box.min_y + 20.0)
		var moved := gate.box.offset(0.0, lift)
		platform_deltas[p] = Vec2.new(0.0, moved.min_y - platform_boxes[p].min_y)
		platform_boxes[p] = moved


# MARK: Boss effects


## Summons and light called down by attacks whose active frames began this frame.
func _apply_effects(events: Array) -> void:
	var count := fighters.size()
	for i in count:
		if fighters[i].pending_effect < 0:
			continue
		var index := fighters[i].pending_effect
		fighters[i].pending_effect = -1
		var me := fighters[i].copy()
		var e := me.spec.attacks[index].effect
		match String(e["case"]):
			"summon":
				var kind: String = e["_0"]
				# Port-only: in play, one of another kind may join what a boss calls. It is outside the boss's count.
				var joins := String(level.joins.get(kind, "")) if level != null else ""
				# A boss counts everyone fighting beside it; anyone else counts only what it calls.
				var living := 0
				for f in fighters:
					if me.spec.boss:
						if f.team == me.team and f.is_alive() and not f.spec.boss and not f.spec.immortal and (joins == "" or f.kind != joins):
							living += 1
					elif f.kind == kind and f.is_alive() and absf(f.pos.x - me.pos.x) < 800.0:
						living += 1
				var cap := tuning.protocol_max_minions if me.spec.boss else tuning.max_summoned
				for n in maxi(0, mini(int(e["count"]), cap - living)):
					var side := -1.0 if n % 2 == 0 else 1.0
					@warning_ignore("integer_division")
					var x := me.pos.x + side * (me.spec.width / 2.0 + 60.0 + float(n / 2) * 60.0)
					# Boss rooms have their floor at 0; elsewhere they appear on the summoner's floor.
					var y := 0.0 if me.spec.boss else me.pos.y
					var id := spawn(kind, Sw.min_d(Sw.max_d(x, arena_lo + 40.0), arena_hi - 40.0), y, -side)
					var s := index_of(id)
					if s >= 0:
						fighters[s].on_ground = me.on_ground
					events.append({"case": "spawned", "id": id, "kind": kind})
				if joins != "" and not fighters.any(func(f: Fighter) -> bool: return f.kind == joins and f.is_alive()):
					_send_in(joins, Sw.min_d(Sw.max_d(me.pos.x + me.facing * 200.0, arena_lo + 40.0), arena_hi - 40.0), 0.0, events)
			"lob":
				_lobbed(e["_0"], me, events)
			"eruption":
				for x in _strike_columns(me, int(e["columns"]), float(e["width"])):
					var w := float(e["width"])
					var strike := Strike.make(Box.new(x - w / 2.0, -4.0, x + w / 2.0, float(e["height"])),
						int(e["warning"]), int(e["active"]), float(e["damage"]))
					strike.kind = e["kind"]
					strikes.append(strike)
			"mend":
				var amount := float(e["amount"])
				var rng_x := float(e["range"])
				for t in fighters.size():
					var g := fighters[t]
					if t != i and g.team == me.team and g.is_alive() and not g.spec.immortal \
							and absf(g.pos.x - me.pos.x) <= rng_x and absf(g.pos.y - me.pos.y) <= 220.0:
						var gained := Sw.min_d(amount, g.spec.max_hp - g.hp)
						if not gained > 0.0:
							continue
						g.hp += gained
						events.append({"case": "healed", "id": g.id, "amount": gained})
			"flare":
				_dazzle(me, float(e["radius"]), int(e["daze"]), true, events)
			"eclipse":
				_dazzle(me, float(e["radius"]), int(e["daze"]), false, events)
			"shift":
				_shift_eclipse(int(e["warning"]), events)
			"douse":
				var reach := float(e["range"])
				if level != null:
					for lamp in level.levers:
						if lamp.glow > 0.0 and signals.has(lamp.id) and absf(lamp.pos.x - me.pos.x) <= reach:
							signals.erase(lamp.id)
							lever_timers.erase(lamp.id)
							events.append({"case": "lever", "id": lamp.id, "on": false})
			"prophecy":
				var w := float(e["width"])
				var warning := int(e["warning"])
				for h in fighters:
					if opposed(h, me) and h.is_alive() and h.awake and not h.spec.is_decoy:
						# Where they will be when it lands, if they keep going.
						var ahead := h.pos.x + h.vel.x * float(warning) / Tuning.FRAMES_PER_SECOND
						var x := Sw.min_d(Sw.max_d(ahead, arena_lo + w / 2.0), arena_hi - w / 2.0)
						var strike := Strike.make(Box.new(x - w / 2.0, -4.0, x + w / 2.0, float(e["height"])),
							warning, int(e["active"]), float(e["damage"]))
						strike.kind = "light"
						strikes.append(strike)
			"rain":
				var w := float(e["width"])
				for x in _strike_columns(me, int(e["columns"]), w):
					strikes.append(Strike.make(Box.new(x - w / 2.0, -50.0, x + w / 2.0, 600.0),
						int(e["warning"]), int(e["active"]), float(e["damage"])))


## Column positions for rain and eruptions: one over each foe, the rest spread over the room.
## Draws from the RNG exactly as Swift's loop does, and returns at most `columns` of them.
func _strike_columns(me: Fighter, columns: int, width: float) -> Array[float]:
	var xs: Array[float] = []
	for f in fighters:
		if opposed(f, me) and f.is_alive() and f.awake:
			xs.append(f.pos.x)
	var tries := 0
	while xs.size() < columns and tries < 40:
		tries += 1
		var x := rng.double_closed(arena_lo + width, arena_hi - width)
		var clear := true
		for o in xs:
			if not absf(o - x) > width * 1.5:
				clear = false
				break
		if clear:
			xs.append(x)
	return xs.slice(0, columns)


## A flare (dazes those looking at it) or an eclipse (dazes those looking away).
func _dazzle(me: Fighter, radius: float, frames: int, looking_at: bool, events: Array) -> void:
	var centre := Vec2.new(me.pos.x, me.pos.y + me.spec.height / 2.0)
	events.append({"case": "flared" if looking_at else "eclipsed", "id": me.id, "at": centre, "radius": radius})
	for t in fighters.size():
		var h := fighters[t]
		if not (opposed(h, me) and h.is_alive() and not h.spec.is_decoy and not h.is_dodge_invulnerable()):
			continue
		var dx := me.pos.x - h.pos.x
		var dy := centre.y - (h.pos.y + h.spec.height / 2.0)
		if not dx * dx + dy * dy <= radius * radius:
			continue
		# Standing right on it counts as looking at it.
		var facing := dx * h.facing > 0.0 or absf(dx) < 8.0
		if facing != looking_at:
			continue
		h.vel.x = 0.0
		h.enter(Fighter.St.HITSTUN, frames)
		events.append({"case": "dazed", "id": h.id})


## Lands a thrown thing under the nearest hero in range, or as far as it carries toward them.
func _lobbed(lob: Dictionary, me: Fighter, events: Array) -> void:
	var target: Fighter = null
	for f in fighters:
		if opposed(f, me) and f.is_alive() and f.awake:
			if target == null or absf(f.pos.x - me.pos.x) < absf(target.pos.x - me.pos.x):
				target = f
	# Port-only: a thrower close enough is drawn by the hero holding the line (Valen).
	var holder := Brains.holding_near(fighters, me)
	if holder != null and holder.awake:
		target = holder
	var reach := float(lob["range"])
	var x := me.pos.x + me.facing * reach
	var y := me.pos.y
	if target != null and absf(target.pos.x - me.pos.x) <= reach:
		x = target.pos.x
		y = target.pos.y
	# The highest floor at or below that point.
	var found := false
	var floor_y := 0.0
	for b in platform_boxes:
		if b.min_x <= x and x <= b.max_x and b.max_y <= y + 1.0:
			if not found or floor_y < b.max_y:
				floor_y = b.max_y
				found = true
	if not found:
		return
	var w := float(lob["width"])
	var strike := Strike.make(Box.new(x - w / 2.0, floor_y - 4.0, x + w / 2.0, floor_y + float(lob["height"])),
		int(lob["warning"]), int(lob["active"]), float(lob["damage"]))
	strike.kind = lob["kind"]
	strike.slow_frames = int(lob["slowFrames"])
	strikes.append(strike)
	events.append({"case": "lobbed", "id": me.id, "kind": lob["kind"], "at": Vec2.new(x, floor_y)})


func _update_strikes(events: Array) -> void:
	if strikes.is_empty():
		return
	for s in strikes:
		s.age += 1
		if s.age == s.warning:
			events.append({"case": "struck", "at": Vec2.new(s.box.center().x, s.box.min_y + 4.0),
				"width": s.box.width(), "kind": s.kind})
		if not s.is_active():
			continue
		for t in fighters.size():
			if not (fighters[t].team == "hero" and fighters[t].is_alive() and fighters[t].awake and not s.hit.has(fighters[t].id)):
				continue
			var f := fighters[t].copy()
			if not s.box.intersects(f.hurtbox()):
				continue
			s.hit[f.id] = true
			if f.is_dodge_invulnerable():
				events.append({"case": "evaded", "id": f.id})
				continue
			if f.invulnerable > 0:
				continue
			if f.state == Fighter.St.GUARD_STANCE:
				events.append({"case": "absorbed", "by": f.id, "attacker": boss_id, "at": f.hurtbox().center()})
				continue
			# Port-only: a strike that hurts is taken by Shelter's ward; one that only slows leaves it.
			if s.damage > 0.0 and _sheltered(t, events):
				continue
			if s.slow_frames > 0:
				fighters[t].slow_frames = s.slow_frames
				events.append({"case": "slowed", "id": f.id})
			if not s.damage > 0.0:
				continue
			var push := 1.0 if f.pos.x >= s.box.center().x else -1.0
			_hurt(t, s.damage, boss_id, f.hurtbox().center(), push * 220.0, 16, events)
			hit_stop = maxi(hit_stop, tuning.hero_hurt_hit_stop)
	var kept: Array[Strike] = []
	for s in strikes:
		if not s.is_done():
			kept.append(s)
	strikes = kept


# MARK: Specials


## Caelen's Command: marks the nearest enemy in front, or the nearest at all when none is in front.
## Port-only: Snatch (Xaj). He takes the nearest swing in reach: it lands on nobody, and he holds its blow.
func _resolve_snatches(events: Array) -> void:
	for i in fighters.size():
		if not fighters[i].wants_snatch:
			continue
		fighters[i].wants_snatch = false
		var me := fighters[i]
		var sp := me.spec.special
		# A press while a blow is held is a Double Cross (Progression).
		var second := me.stolen_frames > 0
		var t := snatch_target(me)
		if t < 0:
			var standing := snatch_target(me, false) if not second and me.step > 0 and Progression.has(me, "short_change") else -1
			if standing >= 0:
				# Short Change (Progression): the next strike it starts lands on nobody.
				fighters[standing].shorted_frames = int(sp["shortFrames"])
				me.special_cooldown = int(sp["cooldown"])
				events.append({"case": "shorted", "id": me.id, "target": fighters[standing].id})
				continue
			me.special_cooldown = maxi(me.special_cooldown, int(sp["missCooldown"]))
			events.append({"case": "snatchMissed", "id": me.id})
			if second:
				me.stolen_frames = 0
				me.stolen_damage = 0.0
				events.append({"case": "stolenLost", "id": me.id})
			continue
		var damage := fighters[t].current_attack().damage
		fighters[t].emptied = true
		if second:
			me.stolen_damage += damage * float(sp["doubleScale"]) / float(sp["stealScale"])
			me.doubled = true
			# The second take starts a fresh hold, so a late Double Cross does not run out in its own reach.
			me.stolen_frames = int(sp["heldFrames"])
			events.append({"case": "doubleCrossed", "id": me.id, "target": fighters[t].id, "damage": damage})
			continue
		me.stolen_frames = int(sp["heldFrames"])
		me.stolen_damage = damage
		me.doubled = false
		me.special_cooldown = int(sp["cooldown"])
		events.append({"case": "snatched", "id": me.id, "target": fighters[t].id, "damage": damage})


## Port-only: the index of the swing Xaj's Snatch would take: the nearest opposed fighter in front of him, within the
## special's range of his front edge and level with him, that is in a strike's windup or active frames and not taken
## yet; -1 for none. With `swinging` false, the nearest such fighter whatever it is doing (Short Change).
func snatch_target(me: Fighter, swinging := true) -> int:
	var reach := float(me.spec.special.get("range", 0.0))
	var mine := me.hurtbox()
	var front := me.pos.x + me.facing * me.spec.width / 2.0
	var best := -1
	var best_gap := INF
	for t in fighters.size():
		var g := fighters[t]
		if not (opposed(g, me) and g.is_alive() and not g.spec.is_decoy and not g.emptied):
			continue
		if swinging:
			var a := g.current_attack()
			if a == null or not a.is_strike() or g.state_frame >= a.windup + a.active:
				continue
		if (g.pos.x - me.pos.x) * me.facing <= 0.0:
			continue
		var hb := g.hurtbox()
		if hb.max_y < mine.min_y or hb.min_y > mine.max_y:
			continue
		var gap := ((hb.min_x if me.facing > 0.0 else hb.max_x) - front) * me.facing
		if gap > reach or gap >= best_gap:
			continue
		best = t
		best_gap = gap
	return best


## Port-only (Xaj's bots): Snatch a swing in reach with at least 6 frames left of its windup and active frames.
func snatch_wanted(f: Fighter) -> bool:
	if f.spec.special.get("case", "") != "snatch" or f.special_cooldown != 0 or f.stolen_frames > 0 or not f.on_ground \
			or not f.is_actionable():
		return false
	var t := snatch_target(f)
	if t < 0:
		return false
	var a := fighters[t].current_attack()
	return a.windup + a.active - fighters[t].state_frame >= 6


## Port-only (Xaj's bots): Short Change (Progression) when no swing is in reach, on the standing enemy Snatch would
## take, if it faces Orion or stands within 80 of Xaj.
func short_change_wanted(f: Fighter) -> bool:
	if f.spec.special.get("case", "") != "snatch" or f.step <= 0 or not Progression.has(f, "short_change") \
			or f.special_cooldown != 0 or f.stolen_frames > 0 or not f.on_ground or not f.is_actionable():
		return false
	if snatch_target(f) >= 0:
		return false
	var t := snatch_target(f, false)
	if t < 0:
		return false
	var e := fighters[t]
	if absf(e.pos.x - f.pos.x) <= 80.0:
		return true
	for g in fighters:
		if g.kind == "orion" and g.team == f.team and g.is_alive() and (g.pos.x - e.pos.x) * e.facing > 0.0:
			return true
	return false


## Port-only (Xaj's bots): Double Cross (Progression) while holding a blow, on a boss swing in reach with 20 or more
## frames left of its windup and active frames. The player's Xaj only: an AI Xaj never doubles.
func double_cross_wanted(f: Fighter) -> bool:
	if f.id != controlled_id or f.spec.special.get("case", "") != "snatch" or f.step <= 0 \
			or not Progression.has(f, "double_cross") or f.stolen_frames <= 0 or f.doubled or not f.on_ground \
			or not f.is_actionable():
		return false
	var t := snatch_target(f)
	if t < 0 or not fighters[t].spec.boss:
		return false
	var a := fighters[t].current_attack()
	return a.windup + a.active - fighters[t].state_frame >= 20


func _resolve_commands(events: Array) -> void:
	for i in fighters.size():
		if not fighters[i].wants_command:
			continue
		fighters[i].wants_command = false
		var me := fighters[i].copy()
		if me.spec.special.get("case", "") != "command":
			continue
		var sp := me.spec.special
		var pick := command_pick(me)
		# With nobody to mark the ability is not spent.
		if pick < 0:
			continue
		for t in fighters.size():
			if fighters[t].team != me.team:
				fighters[t].marked_frames = 0
				fighters[t].mark_breaks_guard = false
		fighters[pick].marked_frames = int(sp["frames"])
		# Port-only: Break Guard (Progression). A boss keeps its shield: there, the shield is the fight.
		fighters[pick].mark_breaks_guard = me.step > 0 and Progression.has(me, "break_guard") and not fighters[pick].spec.boss
		fighters[pick].mark_scale = float(sp["damageScale"])
		fighters[i].special_cooldown = int(sp["cooldown"])
		events.append({"case": "commanded", "by": me.id, "target": fighters[pick].id})


## Port-only: Tether (Elyra). Fighter `t` ends `gap` units in front of fighter `a`'s front edge; over a gap in the floor it
## stops short, with its whole width on ground. Bosses, rooted and armored enemies stay where they are.
func _pull(a: int, t: int, gap: float, events: Array) -> void:
	var me := fighters[a]
	var g := fighters[t]
	if g.spec.boss or g.spec.rooted or g.spec.armored or not g.is_alive():
		return
	var from := g.pos.x
	var x := me.pos.x + me.facing * (me.spec.width / 2.0 + g.spec.width / 2.0 + gap)
	var back := 1.0 if from > x else -1.0
	# Walk back toward where it stood until there is floor under it (a hoverer needs none).
	var half := g.spec.width / 2.0
	while not g.spec.hovers and not (has_ground(x - half, g.pos.y) and has_ground(x + half, g.pos.y)) and (from - x) * back > 0.0:
		x += back * 4.0
	if (from - x) * back <= 0.0:
		return
	g.pos.x = x
	g.vel.x = 0.0
	events.append({"case": "pulled", "id": g.id, "by": me.id, "to": x})


## Port-only: Elyra's Rewire. Turns a machine, jolts a person, or cancels a boss's wind-up; spent only when it does one.
## A turned machine whose hero is gone goes back.
func _resolve_rewires(events: Array) -> void:
	for t in fighters.size():
		var g := fighters[t]
		if g.turned_frames > 0 and (g.turned_by < 0 or not fighter(g.turned_by).is_alive() or not g.is_alive()):
			g.turned_frames = 0
			g.turned_by = -1
			events.append({"case": "unrewired", "id": g.id})
	for i in fighters.size():
		if fighters[i].wants_overclock:
			fighters[i].wants_overclock = false
			_overclock(i, events)
		if not fighters[i].wants_rewire:
			continue
		fighters[i].wants_rewire = false
		var me := fighters[i]
		if me.spec.special.get("case", "") != "rewire":
			continue
		var t := rewire_target(me)
		if t < 0:
			continue
		_rewire(me, t, events)
		# Port-only: Relay (Progression) takes a second non-boss enemy near the first.
		if not fighters[t].spec.boss and me.step > 0 and Progression.has(me, "relay"):
			var second := relay_target(me, t)
			if second >= 0:
				_rewire(me, second, events)
		me.special_cooldown = int(me.spec.special["cooldown"])


## Rewire lands on fighter `t`: a boss's wind-up is cancelled, a machine turned, anyone else jolted.
func _rewire(me: Fighter, t: int, events: Array) -> void:
	var g := fighters[t]
	var sp := me.spec.special
	if g.spec.boss:
		g.enter(Fighter.St.IDLE if g.on_ground else Fighter.St.AIR)
		events.append({"case": "cancelled", "id": g.id, "by": me.id})
	elif is_machine(me, g):
		g.turned_frames = int(sp["turnFrames"])
		g.awake = true
		g.turned_by = me.id
		events.append({"case": "rewired", "id": g.id, "by": me.id})
	else:
		g.jolted_frames = int(sp["joltFrames"])
		events.append({"case": "jolted", "id": g.id, "by": me.id})


## Port-only (Rewire): the side `f` fights on. A turned machine fights for the heroes; a swing or a lit fuse keeps the
## side it was started on. With nothing turned this is the team.
static func side(f: Fighter) -> String:
	if f.team == "hero":
		return "hero"
	var turned := f.turned_swing if f.state == Fighter.St.ATTACK or f.state == Fighter.St.FUSE else f.turned_frames > 0
	return "hero" if turned else "enemy"


## Whether `a` and `b` fight each other: with nothing turned, whether their teams differ.
static func opposed(a: Fighter, b: Fighter) -> bool:
	return side(a) != side(b)


## Enemies still standing; a turned machine still counts.
func enemies_left() -> int:
	var n := 0
	for f in fighters:
		if f.team == "enemy" and f.is_alive() and not f.spec.immortal:
			n += 1
	return n


## Whether `g` is one of the machines `me`'s Rewire turns (the list is in her special).
static func is_machine(me: Fighter, g: Fighter) -> bool:
	return g.kind in Array(me.spec.special.get("machines", []))


static func _winding_up(g: Fighter) -> bool:
	var a := g.current_attack()
	return a != null and g.state_frame < a.windup


## The index of the fighter `me`'s Rewire takes now, -1 for none: the nearest non-boss enemy in reach, in front first;
## otherwise a boss winding up an attack. `exclude` is skipped (Relay's first target).
func rewire_target(me: Fighter, exclude: int = -1) -> int:
	var sp := me.spec.special
	var reach := float(sp["reach"])
	var height := float(sp["reachHeight"])
	var pick := -1
	var pick_ahead := false
	var boss := -1
	for t in fighters.size():
		var g := fighters[t]
		if t == exclude or g.team == me.team or not g.is_alive() or g.spec.immortal or g.spec.is_decoy \
				or g.turned_frames > 0 or absf(g.pos.x - me.pos.x) > reach or absf(g.pos.y - me.pos.y) > height:
			continue
		if g.spec.boss:
			if _winding_up(g) and (boss < 0 or absf(g.pos.x - me.pos.x) < absf(fighters[boss].pos.x - me.pos.x)):
				boss = t
			continue
		var ahead := (g.pos.x - me.pos.x) * me.facing >= 0.0
		if pick < 0 or (ahead and not pick_ahead) or (ahead == pick_ahead
				and absf(g.pos.x - me.pos.x) < absf(fighters[pick].pos.x - me.pos.x)):
			pick = t
			pick_ahead = ahead
	return pick if pick >= 0 else boss


## Whether `me` has something to Overclock: a machine she turned, or a jolted enemy, standing.
func overclockable(me: Fighter) -> bool:
	for g in fighters:
		if g.is_alive() and g.team != me.team and ((g.turned_frames > 0 and g.turned_by == me.id and g.overclock_frames == 0)
				or g.jolted_frames > 0):
			return true
	return false


## Port-only: Overclock (Progression). Every machine fighter `i` turned fights twice as hard for the ability's frames,
## then burns out; every jolted enemy takes a second shock instead. The cooldown starts over.
func _overclock(i: int, events: Array) -> void:
	var me := fighters[i]
	var ab := Progression.load_default().ability(me.kind, "overclock")
	var any := false
	for t in fighters.size():
		var g := fighters[t]
		if not g.is_alive() or g.team == me.team:
			continue
		if g.turned_frames > 0 and g.turned_by == me.id and g.overclock_frames == 0:
			g.overclock_frames = int(ab["frames"])
			g.turned_frames = g.overclock_frames + 1
			g.ai_cooldown = 0
			events.append({"case": "overclocked", "id": g.id, "by": me.id})
			any = true
		elif g.jolted_frames > 0:
			g.jolted_frames = 0
			_hurt(t, float(ab["backfireDamage"]), me.id, g.hurtbox().center(), 0.0, int(ab["backfireStagger"]), events)
			if fighters[t].is_alive() and not fighters[t].spec.boss:
				fighters[t].enter(Fighter.St.STAGGERED, int(ab["backfireStagger"]))
			events.append({"case": "backfired", "id": g.id, "by": me.id})
			any = true
	if any:
		me.special_cooldown = int(me.spec.special["cooldown"])


## The damage scale of an overclocked machine's swings: its rewirer's Overclock.
func _overclock_scale(f: Fighter) -> float:
	var by := fighter(f.turned_by)
	if by == null:
		return 1.0
	return float(Progression.load_default().ability(by.kind, "overclock").get("damageScale", 1.0))


## Port-only (Elyra's bots): Rewire is worth it when what it takes is a boss winding up, or anyone with a second enemy
## within 320 of her. A press with nothing to take is never wanted.
func rewire_wanted(f: Fighter) -> bool:
	if f.spec.special.get("case", "") != "rewire" or f.special_cooldown > 0 or not f.is_alive():
		return false
	var t := rewire_target(f)
	if t < 0:
		return false
	if fighters[t].spec.boss:
		return true
	var near := 0
	for g in fighters:
		if opposed(g, f) and g.is_alive() and g.awake and not g.spec.immortal and not g.spec.is_decoy \
				and absf(g.pos.x - f.pos.x) <= 320.0 and absf(g.pos.y - f.pos.y) <= 120.0:
			near += 1
	return near >= 2


## Port-only (Elyra's bots): Overclock when a machine she turned is fighting (an enemy within 200 of it) with under
## 120 frames left.
func overclock_wanted(f: Fighter) -> bool:
	if f.step <= 0 or not Progression.has(f, "overclock"):
		return false
	for g in fighters:
		if g.is_alive() and g.turned_by == f.id and g.turned_frames > 0 and g.turned_frames < 120 and g.overclock_frames == 0:
			for e in fighters:
				if opposed(e, g) and e.team == "enemy" and e.is_alive() and absf(e.pos.x - g.pos.x) <= 200.0:
					return true
	return false


## Relay's second target: the nearest non-boss enemy within the ability's range of fighter `first`, or -1.
func relay_target(me: Fighter, first: int) -> int:
	var range_x := float(Progression.load_default().ability(me.kind, "relay")["range"])
	var height := float(me.spec.special["reachHeight"])
	var c := fighters[first]
	var pick := -1
	for t in fighters.size():
		var g := fighters[t]
		if t == first or g.team == me.team or not g.is_alive() or g.spec.immortal or g.spec.is_decoy or g.spec.boss \
				or g.turned_frames > 0 or g.jolted_frames > 0 or absf(g.pos.x - c.pos.x) > range_x or absf(g.pos.y - c.pos.y) > height:
			continue
		if pick < 0 or absf(g.pos.x - c.pos.x) < absf(fighters[pick].pos.x - c.pos.x):
			pick = t
	return pick


## The index of the fighter `me`'s Command would mark now: the nearest foe in range, ahead if any is; -1 for none.
func command_pick(me: Fighter) -> int:
	var reach := float(me.spec.special["range"])
	var near: Array[int] = []
	for t in fighters.size():
		var f := fighters[t]
		if f.team != me.team and f.is_alive() and not f.spec.immortal and absf(f.pos.x - me.pos.x) <= reach \
				and absf(f.pos.y - me.pos.y) <= 220.0:
			near.append(t)
	var ahead: Array[int] = []
	for t in near:
		if (fighters[t].pos.x - me.pos.x) * me.facing >= 0.0:
			ahead.append(t)
	var pool := near if ahead.is_empty() else ahead
	var pick := -1
	for t in pool:
		if pick < 0 or absf(fighters[t].pos.x - me.pos.x) < absf(fighters[pick].pos.x - me.pos.x):
			pick = t
	return pick


## Seraphine's heal and Nimue's decoy, and the decoys' clocks.
func _resolve_specials(events: Array) -> void:
	for i in fighters.size():
		if fighters[i].wants_switch:
			fighters[i].wants_switch = false
			_switchback(i, events)
	var new_decoys: Array = []
	for i in fighters.size():
		if not fighters[i].wants_special:
			continue
		fighters[i].wants_special = false
		var me := fighters[i].copy()
		var sp := me.spec.special
		match String(sp.get("case", "")):
			"heal":
				fighters[i].special_cooldown = int(sp["cooldown"])
				var amount := float(sp["amount"])
				var reach := float(sp["range"])
				for t in fighters.size():
					var g := fighters[t]
					if g.team == me.team and g.is_alive() and g.awake and not g.spec.is_decoy \
							and absf(g.pos.x - me.pos.x) <= reach and absf(g.pos.y - me.pos.y) <= 220.0:
						var gained := Sw.min_d(amount, g.spec.max_hp - g.hp)
						if not gained > 0.0:
							continue
						g.hp += gained
						events.append({"case": "healed", "id": g.id, "amount": gained})
				# Port-only: Light Listens: Shelter (Progression). Everyone the heal reaches, hurt or not, is warded
				# against the next enemy hit.
				if me.step > 0 and Progression.has(me, "shelter"):
					var frames := int(Progression.load_default().ability(me.kind, "shelter").frames)
					for g in fighters:
						if g.team == me.team and g.is_alive() and g.awake and not g.spec.is_decoy \
								and absf(g.pos.x - me.pos.x) <= reach and absf(g.pos.y - me.pos.y) <= 220.0:
							g.shelter_frames = frames
							events.append({"case": "warded", "id": g.id, "by": me.id})
			"decoy":
				fighters[i].special_cooldown = int(sp["cooldown"])
				new_decoys.append([i, int(sp["frames"])])
	for pair: Array in new_decoys:
		var me := fighters[int(pair[0])].copy()
		# One at a time: a new decoy replaces the old one.
		for d in fighters:
			if d.spec.is_decoy:
				d.expires = 1
		var id := spawn("decoy", me.pos.x, me.pos.y, me.facing)
		var di := index_of(id)
		if di >= 0:
			fighters[di].expires = int(pair[1]) + 1
			fighters[di].awake = true
			fighters[di].on_ground = me.on_ground
			# Port-only (Progression): a decoy placed on Nimue's track knows whose it is, and bursts with Flare.
			if me.step > 0 and Progression.has(me, "flare"):
				fighters[di].owner = me.id
				fighters[di].flare = true
				if Progression.has(me, "switchback"):
					events.append({"case": "switchReady", "by": me.id})
		events.append({"case": "decoyPlaced", "id": id, "at": me.pos.copy()})
	for di in fighters.size():
		var d := fighters[di]
		if d.spec.is_decoy:
			d.expires -= 1
			if d.expires <= 0 or not d.is_alive():
				events.append({"case": "decoyGone", "id": d.id, "at": d.hurtbox().center()})
				if d.flare:
					_flare(di, events)
	var kept: Array[Fighter] = []
	for f in fighters:
		if not (f.spec.is_decoy and (f.expires <= 0 or not f.is_alive())):
			kept.append(f)
	fighters = kept


## Things that last only a while, such as a Night Weaver's images, fade when their time is up.
func _fade_summons(events: Array) -> void:
	for f in fighters:
		if f.spec.lifetime > 0 and not f.spec.is_decoy and f.is_alive():
			f.expires -= 1
			if f.expires <= 0:
				events.append({"case": "faded", "id": f.id, "at": f.hurtbox().center()})
	var kept: Array[Fighter] = []
	for f in fighters:
		if not (f.spec.lifetime > 0 and not f.spec.is_decoy and f.is_alive() and f.expires <= 0):
			kept.append(f)
	fighters = kept


# MARK: Hold the Line (port-only)


## Where the wall of a holding fighter stands: its front edge. Everything that asks about the wall asks here, so an
## enemy stopped by it stands exactly on the line its hits are judged by.
static func wall_x(h: Fighter) -> float:
	return h.pos.x + h.facing * h.spec.width / 2.0


## Whether `f` is at the height of `h`'s wall.
static func _at_wall_height(h: Fighter, f: Fighter) -> bool:
	return f.pos.y < h.pos.y + float(h.spec.special["wallHeight"]) and f.pos.y + f.spec.height > h.pos.y


## Index of the fighter whose wall stops a hit on fighter `t` coming from `source_x`; -1 for none. The wall covers the
## one holding it, and a hero behind it at its height, however far behind.
func wall_for(t: int, source_x: float) -> int:
	if fighters[t].team != "hero":
		return -1
	for i in fighters.size():
		var h := fighters[i]
		if h.state != Fighter.St.HOLD_LINE or (source_x - wall_x(h)) * h.facing < 0.0:
			continue
		if i == t or ((fighters[t].pos.x - wall_x(h)) * h.facing < 0.0 and _at_wall_height(h, fighters[t])):
			return i
	return -1


func _walled(t: int, source_x: float, attacker_id: int, y: float, events: Array) -> bool:
	var i := wall_for(t, source_x)
	if i < 0:
		return false
	events.append({"case": "walled", "by": fighters[i].id, "attacker": attacker_id, "target": fighters[t].id,
		"at": Vec2.new(wall_x(fighters[i]), y)})
	return true


## The wall is solid to enemies: one that was beyond it and at its height does not get past it this frame. It is never
## pushed back further than it started, so a wall that moves shoves no one into rock or off a ledge.
func _hold_back(before: Array[Fighter]) -> void:
	for i in fighters.size():
		var h := fighters[i]
		if h.state != Fighter.St.HOLD_LINE:
			continue
		var line := wall_x(h)
		for k in fighters.size():
			var e := fighters[k]
			if e.team == h.team or not e.is_alive() or k >= before.size() or not _at_wall_height(h, e):
				continue
			var from_x := before[k].pos.x
			if (from_x - wall_x(before[i])) * h.facing >= 0.0 and (e.pos.x - line) * h.facing < 0.0:
				e.pos.x = line if (from_x - line) * h.facing >= 0.0 else from_x
				e.vel.x = 0.0


## Whether `e`'s swing is `frames` or less from landing and would reach `g`.
static func _about_to_hit(e: Fighter, g: Fighter, frames: int) -> bool:
	var a := e.current_attack()
	if a == null or not a.is_strike() or e.attack_phase() != Fighter.Phase.WINDUP or a.windup - e.state_frame > frames:
		return false
	var dx := g.pos.x - e.pos.x
	return (a.both_sides or dx * e.facing >= 0.0) \
		and absf(dx) <= (e.spec.width + g.spec.width) / 2.0 + a.reach + a.lunge * float(a.windup + a.active) / Tuning.FRAMES_PER_SECOND \
		and g.pos.y < e.pos.y + a.y_offset + a.height and g.pos.y + g.spec.height > e.pos.y + a.y_offset


## Bots: the way `f` should hold the line now (-1 or 1), or 0 for not now. For a swing about to land on him, or on a hero
## who would be behind the wall, or for two enemies close on one side; never with an enemy at his back, under a marked
## strike, or on ground that would go first.
func hold_wanted(f: Fighter) -> float:
	if f.spec.special.get("case", "") != "hold" or f.special_cooldown != 0 or not f.is_actionable() or not f.on_ground:
		return 0.0
	if eclipse_clear(f) != 0.0 or eclipse_escape(f, float(f.spec.special["frames"])) != 0.0:
		return 0.0
	for s in strikes:
		if not s.is_done() and s.box.min_x < f.pos.x + f.spec.width / 2.0 and s.box.max_x > f.pos.x - f.spec.width / 2.0:
			return 0.0
	if _hazard_near(f, f.pos.x - f.spec.width / 2.0 - 8.0, f.pos.x + f.spec.width / 2.0 + 8.0, int(f.spec.special["frames"])):
		return 0.0
	for dir: float in [f.facing, -f.facing]:
		var near := 0
		var at_back := false
		var coming := false
		for e in fighters:
			if e.team == f.team or not e.is_alive() or not e.awake or e.spec.immortal \
					or absf(e.pos.y - f.pos.y) > float(f.spec.special["lureHeight"]):
				continue
			var ahead := (e.pos.x - f.pos.x) * dir
			if ahead < f.spec.width / 2.0:
				at_back = at_back or ahead > -HOLD_BACK
				continue
			# Rock between does not stop a swing, but what stands behind it is no crowd.
			if ahead <= HOLD_CROWD and not _rock_between(f, e):
				near += 1
			for g in fighters:
				if g.team == f.team and g.is_alive() and g.awake and (g.id == f.id or (g.pos.x - f.pos.x) * dir < 0.0) \
						and _about_to_hit(e, g, HOLD_LEAD):
					coming = true
		if not at_back and (coming or near >= 2):
			return dir
	return 0.0


## Port-only (Lira's bots): whether `f` can stand and read for `frames` more: nobody free to act within READ_CLEAR, no
## swing on its way to her, and no strike, hazard or going ground under her.
func _quiet_for(f: Fighter, frames: int) -> bool:
	if eclipse_clear(f) != 0.0 or eclipse_escape(f, float(frames)) != 0.0:
		return false
	var half := f.spec.width / 2.0
	for s in strikes:
		if not s.is_done() and s.box.min_x < f.pos.x + half and s.box.max_x > f.pos.x - half:
			return false
	if _hazard_near(f, f.pos.x - half - 8.0, f.pos.x + half + 8.0, frames):
		return false
	for e in fighters:
		if not opposed(e, f) or not e.is_alive() or not e.awake or e.spec.immortal:
			continue
		var busy := e.state in [Fighter.St.STAGGERED, Fighter.St.PHASE_SHIFT] and e.state_duration - e.state_frame >= frames
		if not busy and (_about_to_hit(e, f, frames) or (absf(e.pos.x - f.pos.x) <= READ_CLEAR and absf(e.pos.y - f.pos.y) <= tuning.wake_height)):
			return false
	return true


const READ_CLEAR := 220.0


## Port-only (Lira's bots): whether to start a reading now: someone awake to read for, whom she could fight from
## where she stands (not only a training dummy, nor someone a step above, who would take the edge of it meanwhile), and
## the quiet to finish it.
func recite_wanted(f: Fighter) -> bool:
	if f.spec.special.get("case", "") != "recite" or f.special_cooldown != 0 or f.lift_frames > 0 or not f.is_actionable() \
			or not recite_open(f):
		return false
	var someone := false
	for e in fighters:
		someone = someone or (opposed(e, f) and e.is_alive() and e.awake and not e.spec.immortal \
			and absf(e.pos.x - f.pos.x) <= tuning.wake_range and (e.spec.boss or absf(e.pos.y - f.pos.y) < 70.0))
	return someone and _quiet_for(f, int(f.spec.special["frames"]))


## Port-only (Lira's bots): whether to read on: decided as the reading is about to end, when most is known.
func read_on_wanted(f: Fighter) -> bool:
	if f.state != Fighter.St.RECITE or f.read_on or not Progression.has(f, "read_on"):
		return false
	var left := f.state_duration - f.state_frame
	return left <= 8 and _quiet_for(f, left + int(Progression.load_default().ability(f.kind, "read_on")["frames"]))


## Port-only (Lira's bots): the way to turn for Last Word now (-1 or 1), or 0 for not now. With someone in its reach: a
## staggered boss, the last enemy near, or the lift in its last second. Under AI only the last: the lift is the
## player's too.
func last_word_wanted(f: Fighter) -> float:
	if f.lift_frames <= 0 or not f.is_actionable() or not Progression.has(f, "last_word"):
		return 0.0
	var reach := Progression.load_default().slot(f.kind, "last_word").reach
	var near := 0
	var target: Fighter = null
	for e in fighters:
		if not opposed(e, f) or not e.is_alive() or not e.awake or e.spec.immortal or absf(e.pos.y - f.pos.y) > 70.0:
			continue
		var dx := absf(e.pos.x - f.pos.x)
		if dx <= tuning.partner_engage_range:
			near += 1
		if dx <= (e.spec.width + f.spec.width) / 2.0 + reach and (target == null or dx < absf(target.pos.x - f.pos.x)):
			target = e
	if target == null:
		return 0.0
	var now := f.lift_frames < 60
	if f.id == controlled_id:
		now = now or (target.state == Fighter.St.STAGGERED if target.spec.boss else near == 1)
	if not now:
		return 0.0
	return 1.0 if target.pos.x >= f.pos.x else -1.0


## Port-only (Lira's bots): what the hand on the stick does while she reads: out of it when something is about to land,
## on with it when it stays quiet.
func reciting_input(f: Fighter) -> InputFrame:
	var half := f.spec.width / 2.0
	for s in strikes:
		if not s.is_done() and s.warning - s.age <= HOLD_LEAD and s.box.min_x < f.pos.x + half and s.box.max_x > f.pos.x - half:
			return InputFrame.make(1.0 if f.pos.x >= s.box.center().x else -1.0, false, false, false, true)
	for e in fighters:
		if opposed(e, f) and e.is_alive() and e.awake and _about_to_hit(e, f, 6):
			return InputFrame.make(1.0 if e.pos.x >= f.pos.x else -1.0, false, false, false, true)
	return InputFrame.make(0.0, false, false, false, false, read_on_wanted(f))


const HOLD_BACK := 110.0
const HOLD_CROWD := 160.0
const HOLD_LEAD := 12


## Bots: what `f` does while holding. Out from under a strike, or from a swing at his back; the wall thrown at a boss or
## two enemies in reach, late in the hold; otherwise forward, while nobody is near (Advance).
func holding_input(f: Fighter) -> InputFrame:
	var half := f.spec.width / 2.0
	for s in strikes:
		if not s.is_done() and s.warning - s.age <= HOLD_LEAD and s.box.min_x < f.pos.x + half and s.box.max_x > f.pos.x - half:
			return InputFrame.make(1.0 if f.pos.x >= s.box.center().x else -1.0, false, false, false, true)
	var slot := Progression.load_default().slot(f.kind, "answering_light") if Progression.has(f, "answering_light") else null
	var in_reach := 0
	var near := false
	for e in fighters:
		if e.team == f.team or not e.is_alive() or not e.awake:
			continue
		var ahead := (e.pos.x - wall_x(f)) * f.facing
		if ahead < 0.0:
			if _about_to_hit(e, f, 6):
				return InputFrame.make(f.facing, false, false, false, true)
			continue
		near = near or ahead < HOLD_CROWD
		if slot != null and ahead <= slot.reach and _at_wall_height(f, e):
			in_reach += 2 if e.spec.boss else 1
	if in_reach >= 2 and f.state_frame >= f.state_duration / 2:
		return InputFrame.make(0.0, false, false, true)
	var on := not near and Progression.has(f, "advance")
	if on:
		# Not into a hazard that is on or soon will be, nor onto eclipse ground that goes before the hold ends.
		var edge := f.pos.x + f.facing * (f.spec.width / 2.0 + 6.0)
		on = not _hazard_near(f, Sw.min_d(edge, edge + f.facing * 40.0), Sw.max_d(edge, edge + f.facing * 40.0), 45) \
			and not _eclipse_ground_ends(f, edge, f.state_duration - f.state_frame + HOLD_GET_OFF)
	return InputFrame.make(f.facing if on else 0.0)


## Bots: frames allowed to get off eclipse ground after a hold.
const HOLD_GET_OFF := 60


## A level hazard overlapping `x0`..`x1` at `f`'s height that is on, or comes on within `frames`.
func _hazard_near(f: Fighter, x0: float, x1: float, frames: int) -> bool:
	if level == null:
		return false
	var probe := Box.new(x0, f.pos.y, x1, f.pos.y + f.spec.height)
	for h in level.hazards:
		if h.box.intersects(probe) and (h.is_on(frame) or h.frames_until_on(frame) <= frames):
			return true
	return false


## Eclipse ground at `x`, under `f`'s feet, that will go within `frames`.
func _eclipse_ground_ends(f: Fighter, x: float, frames: int) -> bool:
	if level == null or level.eclipse_period <= 0:
		return false
	for i in platforms.size():
		var b := platform_boxes[i]
		if platforms[i].eclipse != 0 and eclipse_there(i) and b.min_x <= x and x <= b.max_x and absf(b.max_y - f.pos.y) < 2.0:
			return eclipse_swap_in() < frames
	return false


## Solid rock between `f` and `e` at body height: what stands behind it cannot reach him this hold.
func _rock_between(f: Fighter, e: Fighter) -> bool:
	var lo := Sw.min_d(f.pos.x, e.pos.x)
	var hi := Sw.max_d(f.pos.x, e.pos.x)
	var y := f.pos.y + f.spec.height / 2.0
	for i in mini(platforms.size(), platform_boxes.size()):
		var b := platform_boxes[i]
		if not platforms[i].one_way and platforms[i].eclipse == 0 and b.min_x > lo and b.max_x < hi \
				and b.min_y < y and b.max_y > y:
			return true
	return false


## Whether a holding `f` may take the next step forward (Advance): not off a ledge, nor onto eclipse ground that is gone
## or going, nor into an enemy on the wall's line, which it would otherwise push.
func _can_advance(f: Fighter) -> bool:
	var edge := f.pos.x + f.facing * (f.spec.width / 2.0 + 6.0)
	if not has_ground(edge, f.pos.y):
		return false
	if level != null and level.eclipse_period > 0 and _eclipse_edge_unsafe(f, edge):
		return false
	for e in fighters:
		var ahead := (e.pos.x - wall_x(f)) * f.facing
		if e.team != f.team and e.is_alive() and ahead >= 0.0 and ahead < 3.0 and _at_wall_height(f, e):
			return false
	return true


## Port-only: Shoulder Through (Progression). Whoever a dodge meets in its safe frames is knocked off their feet, once a
## dodge; bosses and what is rooted or armored are not.
func _shoulder(events: Array) -> void:
	for f in fighters:
		if f.state != Fighter.St.DODGE or not f.is_dodge_invulnerable() or not Progression.has(f, "shoulder"):
			continue
		var me := f.hurtbox()
		var a := Progression.load_default().ability(f.kind, "shoulder")
		for e in fighters:
			# A lit drone still goes off, and a boss changing form is not interrupted (as with a flare).
			if e.team == f.team or not e.is_alive() or e.spec.boss or e.spec.rooted or e.spec.armored \
					or e.state in [Fighter.St.FUSE, Fighter.St.PHASE_SHIFT] \
					or f.hit_ids.has(e.id) or not e.hurtbox().intersects(me):
				continue
			f.hit_ids[e.id] = true
			# A longer stagger already running (a parry's) is kept.
			if not (e.state == Fighter.St.STAGGERED and e.state_duration - e.state_frame > int(a.stagger)):
				e.enter(Fighter.St.STAGGERED, int(a.stagger))
			e.vel.x = f.facing * float(a.push)
			events.append({"case": "shouldered", "id": f.id, "target": e.id, "at": e.hurtbox().center()})


# MARK: Hits


func _resolve_hits(events: Array) -> void:
	for a in fighters.size():
		var box := fighters[a].hitbox()
		var attack := fighters[a].current_attack()
		# Port-only: a swing Xaj took (Snatch) lands on nobody.
		if box == null or attack == null or fighters[a].emptied:
			continue
		# Port-only: Tether (Elyra) pulls the first enemy its line hits, on the frame it first hits.
		var pulls := attack.effect.has("pull") and fighters[a].hit_ids.is_empty()
		for t in fighters.size():
			if t == a:
				continue
			var tf := fighters[t]
			if not (opposed(tf, fighters[a]) and tf.is_alive() and (tf.awake or tf.team == "enemy")
					and not fighters[a].hit_ids.has(tf.id) and box.intersects(tf.hurtbox())):
				continue
			# Port-only: no blow crosses the wall of an ambush.
			if ambush_index >= 0 and in_ambush(tf) != in_ambush(fighters[a]):
				continue
			fighters[a].hit_ids[tf.id] = true
			var hb := fighters[t].hurtbox()
			var contact := Vec2.new(
				(Sw.max_d(box.min_x, hb.min_x) + Sw.min_d(box.max_x, hb.max_x)) / 2.0,
				(Sw.max_d(box.min_y, hb.min_y) + Sw.min_d(box.max_y, hb.max_y)) / 2.0)
			# Port-only: a hero guarding for this one (Interpose) takes the hit instead, once; not one the target
			# evades, is invulnerable to or parries itself.
			var guard := _interposer(tf.id, tf.pos.x, tf.pos.y) \
				if tf.team == "hero" and not _meets_hit_itself(tf, fighters[a]) and wall_for(t, fighters[a].pos.x) < 0 else -1
			if guard >= 0 and guard != a:
				fighters[a].hit_ids[fighters[guard].id] = true
				_land(attack, a, guard, contact, events)
			else:
				var before := events.size()
				_land(attack, a, t, contact, events)
				if attack.effect.has("throw") and events.slice(before).any(func(e: Dictionary) -> bool: return e.case == "hit" and int(e.target) == tf.id):
					_throw(a, t, attack.effect, events)
				if pulls and events.slice(before).any(func(e: Dictionary) -> bool: return e.case == "hit" and int(e.target) == tf.id):
					pulls = false
					_pull(a, t, float(attack.effect["pull"]), events)
			# A parry staggers the attacker and ends its swing.
			if fighters[a].hitbox() == null:
				break


## Port-only: whether `target` deals with `attacker`'s hit on its own, in _land's order: a dodge's i-frames,
## invulnerability, or a parry.
static func _meets_hit_itself(target: Fighter, attacker: Fighter) -> bool:
	return target.is_dodge_invulnerable() or target.invulnerable > 0 \
		or (target.is_parrying() and side(attacker) == "enemy")


func _land(attack: Specs.AttackSpec, a: int, t: int, contact: Vec2, events: Array) -> void:
	var attacker := fighters[a].copy()
	var target := fighters[t].copy()

	if target.is_dodge_invulnerable():
		events.append({"case": "evaded", "id": target.id})
		return
	if target.invulnerable > 0:
		return
	if not target.is_parrying() and _walled(t, attacker.pos.x, attacker.id, contact.y, events):
		return

	if target.state == Fighter.St.GUARD_STANCE and target.spec.special.get("case", "") == "adapt":
		# The hit is taken on the guard: the attacker reels and the counter starts at once.
		var sp := target.spec.special
		fighters[a].enter(Fighter.St.STAGGERED, int(sp["stagger"]))
		fighters[a].vel.x = -attacker.facing * 120.0
		var me := target.copy()
		me.facing = 1.0 if attacker.pos.x >= me.pos.x else -1.0
		me.hit_ids = {}
		me.attack_buffer = 0
		me.enter_attack(me.spec.attacks.size() - 1)
		# Port-only: once Orion's track has started (Progression), the counter is a slot of its own, so it never
		# chains into Follow-Through; with Answer for Both it cuts both ways.
		if me.step > 0 and not me.spec.attacks.is_empty():
			me.slot = "counter"
			me.slot_attack = Progression.load_default().slot(me.kind, "answer_for_both") \
				if Progression.has(me, "answer_for_both") else me.spec.attacks[me.spec.attacks.size() - 1]
		me.swing_scale = float(sp["counterScale"])
		me.invulnerable = maxi(me.invulnerable, me.current_attack().total() if not me.spec.attacks.is_empty() else 0)
		fighters[t] = me
		hit_stop = maxi(hit_stop, tuning.parry_hit_stop)
		events.append({"case": "absorbed", "by": target.id, "attacker": attacker.id, "at": contact})
		if me.slot != "":
			events.append({"case": "swing", "id": target.id, "index": target.spec.attacks.size() - 1, "slot": me.slot})
		else:
			events.append({"case": "swing", "id": target.id, "index": target.spec.attacks.size() - 1})
		return

	if target.is_parrying() and side(attacker) == "enemy":
		fighters[a].enter(Fighter.St.STAGGERED, tuning.parry_stagger)
		fighters[a].vel.x = -attacker.facing * 120.0
		hit_stop = maxi(hit_stop, tuning.parry_hit_stop)
		events.append({"case": "parried", "by": target.id, "attacker": attacker.id, "at": contact})
		# Port-only: Caelen's Riposte (Progression) opens a window for a heavy counter-cut.
		if target.step > 0 and Progression.has(target, "riposte"):
			fighters[t].riposte_frames = int(Progression.load_default().ability(target.kind, "riposte").window)
		return

	var from_front := (attacker.pos.x - target.pos.x) * target.facing >= 0.0
	if not target.is_open() or (target.is_guarding() and from_front and not _pierces(attacker, target)) \
			or is_warded(target.id):
		events.append({"case": "blocked", "attacker": attacker.id, "target": target.id, "at": contact})
		# Port-only: a stolen blow (Snatch) is lost on a block from the front; armour or a ward keeps it.
		if attacker.stolen_frames > 0 and target.is_open() and target.is_guarding() and from_front \
				and not _pierces(attacker, target) and not is_warded(target.id):
			fighters[a].stolen_frames = 0
			fighters[a].stolen_damage = 0.0
		if target.spec.riposte >= 0 and target.is_guarding() and from_front and target.is_actionable():
			var g := fighters[t].copy()
			_start_attack(g, target.spec.riposte, InputFrame.neutral(), events)
			fighters[t] = g
		return

	if side(attacker) == "enemy" and _sheltered(t, events):
		return

	var push: float = attacker.facing if attacker.pos.x == target.pos.x else (1.0 if target.pos.x > attacker.pos.x else -1.0)
	var ai := attacker.team == "hero" and attacker.id != controlled_id
	# Port-only: a stolen blow (Snatch) is spent on the first hit that lands.
	var base := attack.damage
	# Port-only: Closing Cut (Progression) bites deeper the more of its target's health is gone.
	if attack.effect.has("closing"):
		base = attack.damage + float(attack.effect["closing"]) * (1.0 - target.hp / target.spec.max_hp)
	if attacker.stolen_frames > 0:
		base = base + attacker.stolen_damage * float(attacker.spec.special["stealScale"])
		fighters[a].stolen_frames = 0
		fighters[a].stolen_damage = 0.0
	_hurt(t, base * attacker.swing_scale * (tuning.partner_damage_scale if ai else 1.0)
		* (_overclock_scale(attacker) if attacker.overclock_frames > 0 else 1.0) * lift_scale(attacker), attacker.id, contact,
		push * attack.knockback, attack.hitstun, events)
	hit_stop = maxi(hit_stop, tuning.hero_hurt_hit_stop if target.team == "hero" else attack.hit_stop)
	# Port-only: an ability swing's slow (Binding Bolt) leaves a boss its pace; the fight is the boss's.
	if attack.slow_frames > 0 and fighters[t].is_alive() and not (attacker.slot != "" and target.spec.boss):
		fighters[t].slow_frames = attack.slow_frames
		events.append({"case": "slowed", "id": target.id})


## Port-only: the index of `f`'s own standing decoy that has not been swapped with yet (Switchback); -1 for none.
func standing_decoy(f: Fighter) -> int:
	for i in fighters.size():
		var d := fighters[i]
		if d.spec.is_decoy and d.is_alive() and d.hp > 0.0 and d.owner == f.id and not d.swapped:
			return i
	return -1


## Port-only: Switchback (Progression). The hero at `i` and her decoy trade places, once per decoy. Refused, with
## nothing changed, when the decoy is in the air or on eclipse ground that is gone, going, or due to form there.
func _switchback(i: int, events: Array) -> void:
	var di := standing_decoy(fighters[i])
	if di < 0:
		return
	var d := fighters[di]
	var me := fighters[i]
	if _switch_refused(me, d):
		return
	var from := me.pos.copy()
	var was_grounded := me.on_ground
	var my_ground := me.ground_index
	me.pos = d.pos.copy()
	me.vel.x = 0.0
	me.vel.y = 0.0
	me.on_ground = true
	me.ground_index = d.ground_index
	if me.state == Fighter.St.AIR:
		me.enter(Fighter.St.IDLE)
	d.pos = from
	d.vel.x = 0.0
	d.on_ground = was_grounded
	d.ground_index = my_ground if was_grounded else -1
	d.swapped = true
	events.append({"case": "switched", "id": me.id, "decoy": d.id, "from": from, "to": me.pos.copy()})


## Port-only: whether a Switchback to decoy `d` is refused: the decoy in the air, in a live hazard, or on eclipse
## ground that is gone, going or due to form (the rules applied to `me` at the decoy's spot).
func _switch_refused(me: Fighter, d: Fighter) -> bool:
	if not d.on_ground:
		return true
	# Not out of an ambush, nor into one: she would be shut out of the fight for good.
	if ambush_index >= 0 and in_ambush(me) != in_ambush(d):
		return true
	var probe := me.copy()
	probe.pos = d.pos.copy()
	probe.on_ground = true
	if level != null:
		for hazard in level.hazards:
			if hazard.is_on(frame) and hazard.box.intersects(probe.hurtbox()):
				return true
	return eclipse_clear(probe) != 0.0 or eclipse_escape(probe) != 0.0


## Port-only: Lantern Trick: Flare (Progression). The decoy at `di` bursts, once: every non-boss enemy within reach
## reels, except one lit or falling or changing phase (a lit drone must still go off).
func _flare(di: int, events: Array) -> void:
	var d := fighters[di]
	d.flare = false
	var owner_f := fighter(d.owner)
	var ab := Progression.load_default().ability(owner_f.kind if owner_f != null else "nimue", "flare")
	var reach := float(ab.reach)
	var centre := d.hurtbox().center()
	for g in fighters:
		if not opposed(g, d) or not g.is_alive() or not g.awake or g.spec.boss \
				or g.state in [Fighter.St.FUSE, Fighter.St.DEAD, Fighter.St.PHASE_SHIFT]:
			continue
		if absf(g.pos.x - d.pos.x) <= reach and absf(g.pos.y - d.pos.y) <= 220.0:
			g.enter(Fighter.St.STAGGERED, int(ab.stagger))
			g.vel.x = (1.0 if g.pos.x >= d.pos.x else -1.0) * 220.0
	events.append({"case": "decoyBurst", "id": d.id, "by": d.owner, "at": centre, "radius": reach})


## Port-only: Shelter's ward (Progression) takes a hit that would land: used up, and the hit is gone. Called only
## for enemy hits past every other defence; hazards and falls never ask it.
func _sheltered(t: int, events: Array) -> bool:
	if fighters[t].shelter_frames <= 0:
		return false
	fighters[t].shelter_frames = 0
	events.append({"case": "sheltered", "id": fighters[t].id})
	return true


func _hurt(t: int, base: float, attacker_id: int, contact: Vec2, push: float, hitstun: int, events: Array) -> void:
	var f := fighters[t].copy()
	var damage := base * (tuning.stagger_damage_bonus if f.state == Fighter.St.STAGGERED else 1.0) \
		* (f.mark_scale if f.marked_frames > 0 else 1.0) * (tuning.hero_damage_scale if f.team == "hero" else 1.0)
	f.hp = Sw.max_d(1.0, f.hp - damage) if f.spec.immortal else f.hp - damage
	f.since_hit = 0
	events.append({"case": "hit", "attacker": attacker_id, "target": f.id, "damage": damage, "at": contact})

	# A boss cannot be hurt past a phase threshold: it stops there and changes phase.
	if f.spec.boss and f.phase <= f.spec.phase_thresholds.size():
		var floor_hp := f.spec.max_hp * f.spec.phase_thresholds[f.phase - 1]
		if f.hp <= floor_hp:
			f.hp = floor_hp
			f.phase += 1
			f.flying = f.spec.flight_phase > 0 and f.phase == f.spec.flight_phase
			f.descending = false
			f.ai_aux2 = 0
			f.ai_cooldown = 0
			f.vel.x = 0.0
			f.enter(Fighter.St.PHASE_SHIFT, tuning.boss_phase_shift_frames)
			f.invulnerable = tuning.boss_phase_shift_frames
			events.append({"case": "bossPhase", "id": f.id, "phase": f.phase})
			fighters[t] = f
			return

	if f.hp <= 0.0:
		f.hp = 0.0
		f.vel.x = push
		f.enter(Fighter.St.DEAD)
		events.append({"case": "died", "id": f.id})
		var partner_stands := false
		var pid := sworn_partner(f.id)
		if pid >= 0:
			var pf := fighter(pid)
			partner_stands = pf != null and pf.is_alive()
		if f.spec.boss and not partner_stands:
			events.append({"case": "bossDefeated", "id": f.id})
	else:
		if f.spec.self_destruct != null and f.state != Fighter.St.FUSE and f.hp <= f.spec.max_hp * f.spec.self_destruct.threshold:
			f.enter(Fighter.St.FUSE)
			events.append({"case": "fuseLit", "id": f.id})
		elif f.state == Fighter.St.FUSE or f.state == Fighter.St.STAGGERED or f.spec.rooted or f.spec.armored \
				or f.spec.unflinching:
			pass  # Keeps doing what it was doing.
		elif f.spec.poise and f.state == Fighter.St.ATTACK:
			pass  # Finishes its swing.
		else:
			f.vel.x = push
			f.enter(Fighter.St.HITSTUN, hitstun)
		f.invulnerable = f.spec.hurt_invulnerable
	fighters[t] = f
	# Port-only: a Flare decoy (Progression) bursts the first time it is struck.
	if f.flare:
		_flare(t, events)


func _explode(id: int, events: Array) -> void:
	var i := index_of(id)
	if i < 0 or fighters[i].state != Fighter.St.FUSE or fighters[i].spec.self_destruct == null:
		return
	var sd := fighters[i].spec.self_destruct
	var source := fighters[i].copy()
	var centre := Vec2.new(source.pos.x, source.pos.y + source.spec.height / 2.0)
	fighters[i].hp = 0.0
	fighters[i].enter(Fighter.St.DEAD)
	# It is gone at once, so it does not linger as a corpse.
	fighters[i].state_frame = tuning.corpse_frames
	events.append({"case": "exploded", "id": id, "at": centre, "radius": sd.radius})
	events.append({"case": "died", "id": id})

	for t in fighters.size():
		if not (opposed(fighters[t], source) and fighters[t].is_alive()):
			continue
		var target := fighters[t].copy()
		if target.team == "hero" and not target.awake:
			continue
		var box := target.hurtbox()
		var dx := Sw.max_d(Sw.max_d(box.min_x - centre.x, 0.0), centre.x - box.max_x)
		var dy := Sw.max_d(Sw.max_d(box.min_y - centre.y, 0.0), centre.y - box.max_y)
		if not dx * dx + dy * dy <= sd.radius * sd.radius:
			continue
		if target.is_dodge_invulnerable():
			events.append({"case": "evaded", "id": target.id})
			continue
		if target.invulnerable > 0:
			continue
		if _walled(t, centre.x, id, centre.y, events):
			continue
		if target.state == Fighter.St.GUARD_STANCE:
			events.append({"case": "absorbed", "by": target.id, "attacker": id, "at": box.center()})
			continue
		if _sheltered(t, events):
			continue
		var push := 1.0 if target.pos.x >= centre.x else -1.0
		_hurt(t, sd.damage, id, box.center(), push * 300.0, 18, events)
		hit_stop = maxi(hit_stop, tuning.hero_hurt_hit_stop)


# MARK: Level rules


## Pits, hazards, checkpoints, pickups and the exit. Does nothing in the training room.
func _level_rules(events: Array) -> void:
	if level == null:
		return
	_regroup_partner(events)
	_sworn_rules(events)

	for i in fighters.size():
		if not fighters[i].pos.y < level.kill_y:
			continue
		var f := fighters[i].copy()
		_fall(f, events)
		fighters[i] = f

	for hazard in level.hazards:
		if not hazard.is_on(frame):
			continue
		for i in fighters.size():
			if not (fighters[i].team == "hero" and fighters[i].is_alive() and fighters[i].awake and not fighters[i].spec.is_decoy):
				continue
			var f := fighters[i].copy()
			if not (f.invulnerable == 0 and not f.is_dodge_invulnerable() and hazard.box.intersects(f.hurtbox())):
				continue
			var push := 1.0 if f.pos.x >= hazard.box.center().x else -1.0
			_hurt(i, hazard.damage, -1, f.hurtbox().center(), push * 260.0, 16, events)
			hit_stop = maxi(hit_stop, tuning.hero_hurt_hit_stop)

	for i in fighters.size():
		if not (fighters[i].team == "hero" and fighters[i].is_alive() and not fighters[i].spec.is_decoy):
			continue
		var reach := tuning.pickup_reach
		var box := fighters[i].hurtbox()
		for p in level.pickups:
			if not collected.has(p.id) and p.pos.x >= box.min_x - reach and p.pos.x <= box.max_x + reach \
					and p.pos.y >= box.min_y - reach and p.pos.y <= box.max_y + reach:
				collected[p.id] = true
				events.append({"case": "collected", "id": p.id, "secret": p.secret, "at": p.pos.copy()})

	var ci := index_of(controlled_id)
	if ci < 0 or not fighters[ci].is_alive():
		return
	var hero := fighters[ci].copy()
	for n in level.checkpoints.size():
		var c := level.checkpoints[n]
		if n > checkpoint_index and absf(hero.pos.x - c.x) < 40.0 and absf(hero.pos.y - c.y) < 120.0:
			checkpoint_index = n
			fighters[ci].hp = Sw.min_d(hero.spec.max_hp, hero.hp + tuning.checkpoint_heal)
			events.append({"case": "checkpoint", "index": n})
	var tw := twin()
	var twin_down := true if tw == null else not tw.is_alive()
	var b := index_of(boss_id) if boss_id >= 0 else -1
	if b >= 0 and not fighters[b].is_alive() and twin_down:
		boss_down_frames += 1
		# Port-only: in play a won fight stays won. What the boss called falls with it, and nothing of its lands.
		if level.play and boss_down_frames == 1:
			strikes.clear()
			for f in fighters:
				if f.team == "enemy" and f.is_alive() and not f.spec.boss:
					f.hp = 0.0
					f.enter(Fighter.St.DEAD)
					events.append({"case": "died", "id": f.id})
		if boss_down_frames >= tuning.boss_victory_frames:
			is_complete = true
			is_over = true
			events.append({"case": "levelComplete"})
	elif hero.on_ground and hero.pos.x >= level.exit_x:
		is_complete = true
		is_over = true
		events.append({"case": "levelComplete"})


## One fighter below the level's floor. Swift's `defer` writes it back however it returns.
func _fall(f: Fighter, events: Array) -> void:
	f.vel = Vec2.zero()
	f.pos.y = level.kill_y
	if not f.is_alive():
		return
	# A decoy that falls is simply gone.
	if f.spec.is_decoy:
		f.hp = 0.0
		return
	if f.team == "enemy":
		f.hp = 0.0
		f.enter(Fighter.St.DEAD)
		f.state_frame = tuning.corpse_frames
		events.append({"case": "died", "id": f.id})
		return
	events.append({"case": "fell", "id": f.id})
	f.hp -= tuning.fall_damage
	if f.hp <= 0.0:
		f.hp = 0.0
		f.enter(Fighter.St.DEAD)
		events.append({"case": "died", "id": f.id})
	else:
		if f.last_safe != null:
			f.pos = f.last_safe.copy()
		else:
			f.pos = (level.checkpoints[checkpoint_index] if checkpoint_index >= 0 else level.start).copy()
		f.on_ground = false
		f.ground_index = -1
		f.enter(Fighter.St.IDLE)
		f.invulnerable = maxi(f.spec.hurt_invulnerable, 60)
		events.append({"case": "respawned", "id": f.id})


## A sworn pair wakes together, and one left down alone too long is raised by the other.
func _sworn_rules(events: Array) -> void:
	var a := index_of(boss_id) if boss_id >= 0 else -1
	var b := index_of(twin_id) if twin_id >= 0 else -1
	if a < 0 or b < 0:
		return
	for pair: Array in [[a, b], [b, a]]:
		var me: int = pair[0]
		var other: int = pair[1]
		if fighters[me].awake and not fighters[other].awake:
			fighters[other].awake = true
			fighters[other].ai_cooldown = fighters[other].spec.wake_delay
			events.append({"case": "woke", "id": fighters[other].id})
	var down: Array[int] = []
	for n in [a, b]:
		if not fighters[n].is_alive():
			down.append(n)
	if down.size() != 1:
		vow_frames = 0
		return
	var fallen := down[0]
	vow_frames += 1
	if vow_frames < tuning.sworn_rise_frames:
		return
	vow_frames = 0
	var raiser := b if fallen == a else a
	var f := fighters[fallen].copy()
	f.hp = f.spec.max_hp * tuning.sworn_rise_share
	f.vel = Vec2.zero()
	f.ai_cooldown = f.spec.wake_delay
	f.enter(Fighter.St.PHASE_SHIFT, tuning.boss_phase_shift_frames)
	f.invulnerable = tuning.boss_phase_shift_frames
	fighters[fallen] = f
	events.append({"case": "raised", "id": f.id, "by": fighters[raiser].id})


# MARK: The play layer


## How thick and how high an ambush's walls stand.
const AMBUSH_WALL := 24.0
const AMBUSH_HEIGHT := 420.0
## How far inside a wall a hero must be before it shuts, and an enemy appears.
const AMBUSH_INSIDE := 60.0
## Frames before the first wave, and between one and the next.
const AMBUSH_FIRST := 50
const AMBUSH_BETWEEN := 35
## How high above the floor a Crawler that comes with a wave drops from.
const DROP_HEIGHT := 260.0
## How far off a struck Stand-in turns the others.
const STAND_IN_HEARS := 700.0
## How close beneath a Crawler a hero passes to set it off, how far beneath, and how long it stirs first.
const CRAWLER_UNDER := 120.0
const CRAWLER_DROP := 380.0
const CRAWLER_STIR := 26


func ambush_live() -> bool:
	return ambush_index >= 0


## The way shuts when the lead walks in, waves come, and beating them opens it. The next wave comes when one enemy is
## left; the last has to be cleared.
func _ambush_rules(events: Array) -> void:
	if level == null or level.ambushes.is_empty() or is_over:
		return
	var hero := controlled()
	if hero == null or not hero.is_alive():
		return
	if ambush_index < 0:
		for n in level.ambushes.size():
			var a := level.ambushes[n]
			if ambushes_done.has(n) or not hero.on_ground or hero.pos.y < a.y - 10.0 or hero.pos.y > a.y + AMBUSH_HEIGHT - 120.0 \
					or hero.pos.x < a.x0 + AMBUSH_INSIDE or hero.pos.x > a.x1 - AMBUSH_INSIDE:
				continue
			_start_ambush(n, a, hero, events)
			break
		return
	var a := level.ambushes[ambush_index]
	var left := _ambush_enemies()
	if ambush_wave < a.waves.size():
		if left > (0 if ambush_wave == 0 else 1):
			# What was already here has to be dealt with before anyone else comes.
			return
		if ambush_delay > 0:
			ambush_delay -= 1
			return
		ambush_wave += 1
		ambush_delay = AMBUSH_BETWEEN
		events.append({"case": "ambushWave", "number": ambush_wave, "of": a.waves.size()})
		for s: Array in a.waves[ambush_wave - 1]:
			_send_in(String(s[0]), Sw.min_d(Sw.max_d(a.x0 + float(s[1]) * (a.x1 - a.x0), a.x0 + AMBUSH_INSIDE), a.x1 - AMBUSH_INSIDE), a.y, events)
		return
	if left > 0:
		return
	for i: int in ambush_walls[ambush_index]:
		platform_boxes[i] = _eclipsed(platforms[i])
	ambushes_done[ambush_index] = true
	events.append({"case": "ambushCleared", "index": ambush_index})
	ambush_index = -1
	_rest(events)


func _start_ambush(n: int, a: Level.Ambush, hero: Fighter, events: Array) -> void:
	ambush_index = n
	ambush_wave = 0
	ambush_delay = AMBUSH_FIRST
	for i: int in ambush_walls[n]:
		platform_boxes[i] = platforms[i].box.copy()
	events.append({"case": "ambushStarted", "index": n})
	for f in fighters:
		var inside := f.pos.x > a.x0 + f.spec.width / 2.0 and f.pos.x < a.x1 - f.spec.width / 2.0
		if f.team == "enemy" and inside and f.is_alive() and not f.awake and f.pos.y > a.y - 60.0:
			# Whoever waits in here is part of it.
			f.awake = true
			f.ai_aux3 = CRAWLER_STIR if f.spec.brain == "CrawlerBrain" and not f.on_ground else f.ai_aux3
			events.append({"case": "woke", "id": f.id})
		elif f.team == "enemy" and not in_ambush(f) and f.state == Fighter.St.ATTACK:
			# Shut out in the middle of a swing or a throw: it comes to nothing.
			f.enter(Fighter.St.IDLE)
			f.pending_effect = -1
			f.attack_buffer = 0
		elif f.team == "hero" and f.id != hero.id and f.is_alive() and f.awake and not f.spec.is_decoy and not inside:
			f.holding = false
			f.pos = hero.pos.copy()
			f.vel = Vec2.zero()
			f.on_ground = false
			f.ground_index = -1
			f.stranded_frames = 0
			f.enter(Fighter.St.IDLE)
			f.invulnerable = maxi(f.invulnerable, 30)
			events.append({"case": "regrouped", "id": f.id, "at": Vec2.new(f.pos.x, f.pos.y + f.spec.height / 2.0)})


func _ambush_enemies() -> int:
	var n := 0
	for f in fighters:
		if f.team == "enemy" and f.is_alive() and not f.spec.immortal and in_ambush(f):
			n += 1
	return n


## Whether `f` is shut in by the ambush under way.
func in_ambush(f: Fighter) -> bool:
	if ambush_index < 0:
		return false
	var a := level.ambushes[ambush_index]
	return f.pos.x > a.x0 - AMBUSH_WALL and f.pos.x < a.x1 + AMBUSH_WALL and f.pos.y > a.y - 60.0


## One enemy of a wave comes in, awake and facing the lead. Crawlers drop from above; what flies comes in flying.
func _send_in(kind: String, x: float, y: float, events: Array) -> void:
	var spec := tuning.spec(kind)
	var up := DROP_HEIGHT if spec.brain == "CrawlerBrain" else (40.0 if spec.hovers else 0.0)
	var h := controlled()
	var id := spawn(kind, x, y + up, (1.0 if h.pos.x >= x else -1.0) if h != null else -1.0)
	var f := fighters[index_of(id)]
	f.on_ground = up == 0.0
	f.ai_cooldown = maxi(30, spec.wake_delay)
	events.append({"case": "spawned", "id": id, "kind": kind})


## A cleared wave or room: the heroes standing catch their breath, and one who fell gets up.
func _rest(events: Array) -> void:
	for f in fighters:
		if f.team != "hero" or f.spec.is_decoy:
			continue
		if f.is_alive():
			f.hp = Sw.min_d(f.spec.max_hp, f.hp + tuning.wave_clear_heal)
		else:
			f.hp = f.spec.max_hp * tuning.revive_fraction
			f.enter(Fighter.St.IDLE)
			f.invulnerable = f.spec.hurt_invulnerable
			events.append({"case": "revived", "id": f.id})


## A Crawler hangs on until someone passes under it and it has stirred.
static func _clings(f: Fighter) -> bool:
	return f.spec.brain == "CrawlerBrain" and f.is_alive() and not f.on_ground and (not f.awake or f.ai_aux3 > 0)


func _passed_under(f: Fighter, all: Array[Fighter]) -> bool:
	if f.hp < f.spec.max_hp:
		return true
	for s in all:
		if s.team == "hero" and s.is_alive() and s.awake and absf(s.pos.x - f.pos.x) <= CRAWLER_UNDER \
				and s.pos.y <= f.pos.y and f.pos.y - s.pos.y <= CRAWLER_DROP:
			return true
	return false


## A Stand-in keeps its routine until it, or another one near it, is struck.
func _stand_in_turns(f: Fighter, all: Array[Fighter]) -> bool:
	if f.hp < f.spec.max_hp:
		return true
	for s in all:
		if s.id != f.id and s.kind == f.kind and (s.awake or not s.is_alive()) and absf(s.pos.x - f.pos.x) <= STAND_IN_HEARS:
			return true
	return false


# MARK: Waves and endings


func _housekeeping(events: Array) -> void:
	if is_complete:
		return
	var corpse_frames := tuning.corpse_frames
	var kept: Array[Fighter] = []
	for f in fighters:
		if not (f.team == "enemy" and f.state == Fighter.St.DEAD and f.state_frame >= corpse_frames and not f.spec.boss):
			kept.append(f)
	fighters = kept
	for f in fighters:
		if f.spec.immortal and f.since_hit > tuning.dummy_regen_frames:
			f.hp = f.spec.max_hp

	var hero := controlled()
	if hero != null and not hero.is_alive():
		var other := _other_hero()
		if other >= 0:
			_pass_control(other, events)
		else:
			is_over = true
			events.append({"case": "heroDown"})
			return

	if waves.is_empty():
		return
	var remaining := enemies_left() > 0
	if wave_live and not remaining:
		wave_live = false
		wave_delay = tuning.wave_delay
		events.append({"case": "waveCleared", "number": wave_number})
		for f in fighters:
			if f.team != "hero":
				continue
			if f.is_alive():
				f.hp = Sw.min_d(f.spec.max_hp, f.hp + tuning.wave_clear_heal)
			else:
				f.hp = f.spec.max_hp * tuning.revive_fraction
				f.enter(Fighter.St.IDLE)
				f.invulnerable = f.spec.hurt_invulnerable
				events.append({"case": "revived", "id": f.id})
	elif not wave_live and not remaining:
		if wave_delay > 0:
			wave_delay -= 1
		else:
			var wave: Array = stand_wave(wave_number) if stand else waves[wave_number % waves.size()]
			wave_number += 1
			wave_live = true
			events.append({"case": "waveStarted", "number": wave_number})
			var width := arena_hi - arena_lo
			if stand:
				_send_stand(wave, events)
				return
			for s: Array in wave:
				var id := spawn(String(s[0]), arena_lo + float(s[1]) * width)
				var h := controlled()
				var i := index_of(id)
				if h != null and i >= 0:
					fighters[i].facing = 1.0 if h.pos.x >= fighters[i].pos.x else -1.0
				events.append({"case": "spawned", "id": id, "kind": String(s[0])})


## Port-only: a Last Stand wave comes in. A boss is named and gets its bar, as in its own room; the last one's body goes.
func _send_stand(wave: Array, events: Array) -> void:
	fighters = fighters.filter(func(f: Fighter) -> bool: return not f.spec.boss)
	boss_id = -1
	for s: Array in wave:
		_send_in(String(s[0]), arena_lo + float(s[1]) * (arena_hi - arena_lo), 0.0, events)
		var f := fighters[-1]
		if f.spec.boss:
			boss_id = f.id
			events.append({"case": "woke", "id": f.id})


# MARK: Queries


## True while a fighter stands in the glow of a lit lamp.
func is_lit(f: Fighter) -> bool:
	if level == null:
		return false
	for lv in level.levers:
		if lv.glow > 0.0 and signals.has(lv.id) and absf(lv.pos.x - f.pos.x) <= lv.glow:
			return true
	return false


## The plate a fighter is standing on, or null.
func plate_under(f: Fighter) -> Level.Plate:
	if not f.on_ground or level == null:
		return null
	for p in level.plates:
		if f.pos.x >= p.x0 and f.pos.x <= p.x1 and absf(f.pos.y - p.top) < 2.0:
			return p
	return null


## The eclipse clock: the frame the level's rhythm reads, `ahead` frames from now.
func eclipse_clock(ahead := 0) -> int:
	return frame + eclipse_offset + ahead


## True while the light half of the rhythm lasts, `ahead` frames from now.
func eclipse_light(ahead := 0) -> bool:
	return level.eclipse_light(eclipse_clock(ahead))


## Frames until the light and shadow next swap; -1 on a level without eclipse phases.
func eclipse_swap_in() -> int:
	return level.frames_to_eclipse_swap(eclipse_clock())


## Whether platform `p` is solid `ahead` frames from now.
func eclipse_solid(p: Level.Platform, ahead := 0) -> bool:
	return level.eclipse_solid(p, eclipse_clock(ahead))


## Port-only (no Swift counterpart): true when `f`, moving `dir`, should wait before the next eclipse ground ahead
## of it: ground at its feet that is gone (with nothing under it) or would go before it is across, or a step up
## that would go before it has jumped on and across. Ground that is gone with floor under it is passable, and
## anything taller than a jump is a wall, left to the walking rules (so a tall eclipse wall works as a gate).
## One-way ground above the feet is walked under. Always false on a level without eclipse phases. Assumes
## eclipse ground of opposite phases never touches.
func eclipse_blocks(f: Fighter, dir: float) -> bool:
	if level == null or level.eclipse_period <= 0:
		return false
	var half := f.spec.width / 2.0
	var nearest := -1
	var nearest_ahead := INF
	for i in platforms.size():
		var p: Level.Platform = platforms[i]
		if p.eclipse == 0:
			continue
		var b := p.box_at(frame)
		var ahead := b.min_x - (f.pos.x + half) if dir > 0.0 else (f.pos.x - half) - b.max_x
		var behind := f.pos.x > b.max_x if dir > 0.0 else f.pos.x < b.min_x
		var rise := b.max_y - f.pos.y
		if behind or ahead > 60.0 or rise < -ECLIPSE_DROP or rise > ECLIPSE_STEP:
			continue
		# Lower ground matters only where the walker would step off its own: not under present ground at its feet.
		if rise < -8.0 and has_ground(b.min_x + 1.0 if dir > 0.0 else b.max_x - 1.0, f.pos.y):
			continue
		if p.one_way and rise > 40.0:
			continue
		if ahead < nearest_ahead:
			nearest = i
			nearest_ahead = ahead
	if nearest < 0:
		return false
	var p: Level.Platform = platforms[nearest]
	var b := p.box_at(frame)
	if not eclipse_solid(p):
		# Gone: wait, unless there is floor to walk on (or, below the feet, to land on) where it was.
		if b.max_y < f.pos.y - 8.0:
			return not _floor_below((b.min_x + b.max_x) / 2.0, f.pos.y)
		return not has_ground((b.min_x + b.max_x) / 2.0, f.pos.y)
	# Already standing over it: getting off in time is eclipse_escape's job.
	if (f.pos.x >= b.min_x) if dir > 0.0 else (f.pos.x <= b.max_x):
		return false
	var cross := (b.max_x - b.min_x + f.spec.width + Sw.max_d(nearest_ahead, 0.0)) / Sw.max_d(f.spec.run_speed, 1.0)
	# Up a step or down a drop, the time in the air.
	var climb := ECLIPSE_JUMP_FRAMES if absf(b.max_y - f.pos.y) > 40.0 else 0.0
	return float(eclipse_swap_in()) < cross * Tuning.FRAMES_PER_SECOND + climb + _eclipse_slack(f)


static func _eclipse_slack(f: Fighter) -> float:
	return ECLIPSE_MARGIN if f.spec.run_speed >= SLOW_RUN else ECLIPSE_SLOW_MARGIN


## Port-only: true when `x`, just past `f`'s front, lies over eclipse ground that `f` is not already standing on
## and that is gone or will go within ECLIPSE_MARGIN frames.
func _eclipse_edge_unsafe(f: Fighter, x: float) -> bool:
	var half := f.spec.width / 2.0
	var soon := float(eclipse_swap_in()) < ECLIPSE_MARGIN
	for i in platforms.size():
		var p: Level.Platform = platforms[i]
		if p.eclipse == 0:
			continue
		var b := p.box_at(frame)
		if not (b.min_x <= x and x <= b.max_x):
			continue
		var gone := not eclipse_there(i)
		# A gone step higher up leaves a gap at the feet too, unless there is floor under the edge.
		if gone and b.max_y > f.pos.y + 8.0 and not p.one_way and not _floor_below(x, f.pos.y):
			return true
		# Lower eclipse ground past the edge of our own: a drop onto it is safe only if it will still be there.
		if b.max_y < f.pos.y - 8.0 and f.pos.y - b.max_y <= ECLIPSE_DROP and not has_ground(x, f.pos.y):
			if gone:
				if not _floor_below(x, f.pos.y):
					return true
			elif float(eclipse_swap_in()) < ECLIPSE_MARGIN + ECLIPSE_JUMP_FRAMES:
				return true
			continue
		if absf(b.max_y - f.pos.y) >= 8.0:
			continue
		if gone:
			return true
		# Standing on it already: getting off in time is eclipse_escape's job.
		if soon and not (f.pos.x + half > b.min_x and f.pos.x - half < b.max_x):
			return true
	return false


## Port-only: the deepest drop onto eclipse ground the safety checks look at.
const ECLIPSE_DROP := 200.0
## Frames of slack eclipse_blocks wants before a swap: enough to cross and, if a swing starts on the way, for
## eclipse_escape (which allows 12 frames less) to still get clear.
const ECLIPSE_MARGIN := 48.0
## A hero slower than SLOW_RUN (Valen) needs longer to cross, so he gets by with less slack: with the full margin he
## would wait for ever at a step the others take.
const SLOW_RUN := 255.0
const ECLIPSE_SLOW_MARGIN := 40.0
## Port-only: how far above or below its partner Interpose (Progression) still reaches them.
const INTERPOSE_HEIGHT := 40.0
## The highest step up eclipse_blocks treats as something to jump onto; anything taller is a wall.
const ECLIPSE_STEP := 110.0
## Frames a jump onto a step takes, added to the crossing time.
const ECLIPSE_JUMP_FRAMES := 36.0


## Port-only: true when any part of `f`'s width is over eclipse ground at its feet, or beside a column of it. Always false on a level
## without eclipse phases, so Swift's levels keep their safe spots.
func _over_eclipse(f: Fighter) -> bool:
	if level == null or level.eclipse_period <= 0:
		return false
	var half := f.spec.width / 2.0
	for p: Level.Platform in platforms:
		# Under the feet, or a column of it beside or through the body.
		if p.eclipse != 0 and f.pos.x + half > p.box.min_x and f.pos.x - half < p.box.max_x \
				and p.box.max_y >= f.pos.y - 2.0 and p.box.min_y <= f.pos.y + f.spec.height:
			return true
	return false


## Port-only: whether `f`, in the air, has eclipse ground to land on beneath it.
func above_eclipse(f: Fighter) -> bool:
	if level == null or level.eclipse_period <= 0 or f.on_ground:
		return false
	var half := f.spec.width / 2.0
	for p: Level.Platform in platforms:
		if p.eclipse != 0 and f.pos.x + half > p.box.min_x and f.pos.x - half < p.box.max_x \
				and p.box.max_y <= f.pos.y + 2.0 and f.pos.y - p.box.max_y <= ECLIPSE_DROP:
			return true
	return false


## Port-only: when any part of `f` stands on eclipse ground that will go before it could walk clear, the way to
## the nearer end (-1 or 1); otherwise 0. Always 0 on a level without eclipse phases. Its slack is a little less
## than eclipse_blocks wants for stepping on, so a hero who stepped on in time never turns back halfway.
func eclipse_escape(f: Fighter, extra := 0.0) -> float:
	if level == null or level.eclipse_period <= 0 or not f.on_ground:
		return 0.0
	var half := f.spec.width / 2.0
	var left := float(eclipse_swap_in())
	for i in platforms.size():
		if platforms[i].eclipse == 0:
			continue
		var b := platform_boxes[i]
		if not (f.pos.x + half > b.min_x and f.pos.x - half < b.max_x and absf(b.max_y - f.pos.y) < 2.0):
			continue
		# Clear by a body width, so a step off lands well on the other side instead of teetering.
		var to_left := Sw.max_d(0.0, f.pos.x + half - b.min_x + f.spec.width)
		var to_right := Sw.max_d(0.0, b.max_x - (f.pos.x - half) + f.spec.width)
		# Off the end that can be walked off (level or down), not into the wall of a step up.
		var left_ok := _walk_off_ok(f, b.min_x - half - 2.0, i)
		var right_ok := _walk_off_ok(f, b.max_x + half + 2.0, i)
		var dir := -1.0 if to_left < to_right else 1.0
		if left_ok != right_ok:
			dir = -1.0 if left_ok else 1.0
		var frames := (to_left if dir < 0.0 else to_right) / Sw.max_d(f.spec.run_speed, 1.0) * Tuning.FRAMES_PER_SECOND
		if left < frames + _eclipse_slack(f) - 12.0 + extra:
			return dir
	return 0.0


## Port-only: whether eclipse platform `i` is present now. Gone ground is parked far below the level (_eclipsed).
func eclipse_there(i: int) -> bool:
	return platform_boxes[i].min_y > -50000.0


## Eclipse ground that should be there now (solid in this phase, not one-way) but is not: held off by someone
## standing in its space.
func _held_off(i: int) -> bool:
	var p: Level.Platform = platforms[i]
	return p.eclipse != 0 and not p.one_way and not eclipse_there(i) and eclipse_solid(p)


## Port-only: when `f` stands inside the space of solid eclipse ground that is not there (gone, or waiting to form
## because someone is in its way), the way out (-1 or 1); otherwise 0. Ground will not form inside anyone, so
## whoever waits in its space would wait for ever.
func eclipse_clear(f: Fighter) -> float:
	if level == null or level.eclipse_period <= 0 or not f.on_ground:
		return 0.0
	for i in platforms.size():
		var p: Level.Platform = platforms[i]
		# Only ground that should be there now; gone by the rhythm, its space is open to walk through.
		if not _held_off(i):
			continue
		var b := p.box_at(frame)
		if f.hurtbox().intersects(b):
			return -1.0 if f.pos.x < (b.min_x + b.max_x) / 2.0 else 1.0
	return 0.0


## Port-only: true when `f`, in the air on an eclipse level, would steer by `move_x` from above floor to above
## none. Always false on a level without eclipse phases or on the ground.
func eclipse_air_unsafe(f: Fighter, move_x: float) -> bool:
	if level == null or level.eclipse_period <= 0 or f.on_ground or not absf(move_x) > 0.1:
		return false
	var next := f.pos.x + (1.0 if move_x > 0.0 else -1.0) * (f.spec.width / 2.0 + 6.0)
	return _floor_below(f.pos.x, f.pos.y) and not _floor_below(next, f.pos.y)


## Port-only: true when walking `dir` would take `f` into the space of solid eclipse ground that should be there now
## but is held off by someone standing in it. Waiting at its edge lets it form; two walkers taking turns to step
## in would keep it away for ever.
func eclipse_held(f: Fighter, dir: float) -> bool:
	if level == null or level.eclipse_period <= 0 or dir == 0.0:
		return false
	var hb := f.hurtbox()
	for i in platforms.size():
		var p: Level.Platform = platforms[i]
		if not _held_off(i):
			continue
		var b := p.box_at(frame)
		if not (b.max_y > hb.min_y + 1.0 and b.min_y < hb.max_y):
			continue
		var gap := b.min_x - hb.max_x if dir > 0.0 else hb.min_x - b.max_x
		if gap >= 0.0 and gap < 12.0:
			return true
	return false


## Port-only: true when something present (and not about to go) lies under `x`, at or below `y`.
func _floor_below(x: float, y: float) -> bool:
	var going := eclipse_swap_in() < 40
	for i in platforms.size():
		var b := platform_boxes[i]
		if b.min_x <= x and x <= b.max_x and b.max_y <= y + 1.0 and b.max_y >= y - 500.0:
			if platforms[i].eclipse != 0 and going:
				continue
			return true
	return false


## Port-only: true when a fighter could walk to `x` from where it stands: no solid wall rising there, and present
## ground at or below its feet (within a safe drop). `skip` is the eclipse platform it is leaving.
func _walk_off_ok(f: Fighter, x: float, skip: int) -> bool:
	var y := f.pos.y
	var ground := false
	for i in platforms.size():
		if i == skip:
			continue
		var b := platform_boxes[i]
		if not (b.min_x <= x and x <= b.max_x):
			continue
		if not platforms[i].one_way and b.max_y > y + 1.0 and b.min_y < y + f.spec.height:
			return false
		if b.max_y <= y + 1.0 and b.max_y >= y - 250.0:
			ground = true
	return ground


## Port-only: a "shift" effect pulls the next swap forward so it comes in `warning` frames; it never pushes a swap
## that is already closer further away. No effect on a level without eclipse phases. Only fair where every piece
## of eclipse ground has solid floor under it (tests/test_eclipse.gd holds levels to that).
func _shift_eclipse(warning: int, events: Array) -> void:
	if level == null or level.eclipse_period <= 0:
		return
	var left := eclipse_swap_in()
	if left > warning:
		eclipse_offset += left - warning
	events.append({"case": "shift", "in": mini(left, warning)})


## Where an eclipsed platform's box waits while it is not there: far below everything, so nothing touches it.
static func _eclipsed(p: Level.Platform) -> Box:
	return p.box.offset(0.0, -100000.0)


## Eclipse phases: ground that is solid only in the light or only in shadow comes and goes as they swap. Like a
## gate, ground will not form around someone standing in its space; it waits until they are clear.
func _eclipse_platforms(events: Array) -> void:
	var light_now := eclipse_light()
	var light_next := eclipse_light(1)
	if light_now != light_next:
		events.append({"case": "eclipse", "light": light_next})
	for i in platforms.size():
		var p: Level.Platform = platforms[i]
		if p.eclipse == 0:
			continue
		var there := eclipse_there(i)
		var want := eclipse_solid(p, 1)
		if want == there and not p.moves():
			continue
		if not want:
			platform_boxes[i] = _eclipsed(p)
			platform_deltas[i] = Vec2.zero()
			continue
		var nb := p.box_at(frame + 1)
		if there:
			platform_deltas[i] = Vec2.new(nb.min_x - platform_boxes[i].min_x, nb.min_y - platform_boxes[i].min_y)
		elif p.one_way:
			# One-way ground cannot trap anyone (it holds only what falls onto it), so it forms regardless.
			platform_deltas[i] = Vec2.zero()
		else:
			# It waits for a hero standing in its space (it would trap them). Anyone else is shoved out by the walls
			# like any other overlap; an enemy loitering in a gap must not hold the way shut.
			var blocked := false
			for f in fighters:
				if f.is_alive() and f.team == "hero" and f.hurtbox().intersects(nb):
					blocked = true
					break
			if blocked:
				continue
			platform_deltas[i] = Vec2.zero()
		platform_boxes[i] = nb


## True when a gate's levers and plates would have it open.
func wants_open(gate: Level.Gate) -> bool:
	var all := true
	for id in gate.opens_with:
		if not signals.has(id):
			all = false
			break
	return not all if gate.inverted else all


func has_ground(x: float, y: float) -> bool:
	for b in platform_boxes:
		if b.min_x <= x and x <= b.max_x and b.max_y <= y + 1.0 and b.max_y >= y - 8.0:
			return true
	return false


## True while this fighter cannot be hurt because something shields it.
func is_warded(id: int) -> bool:
	var f := fighter(id)
	if f != null and f.is_alive() and f.spec.needs_light and not is_lit(f):
		return true
	if f != null and f.is_alive() and f.spec.shielded_by != "":
		for g in fighters:
			if g.kind == f.spec.shielded_by and g.is_alive() and absf(g.pos.x - f.pos.x) <= tuning.debtor_shield_range:
				return true
		return false
	if f == null or not f.is_alive() or f.spec.ward_radius != 0.0 or f.spec.boss:
		return false
	for g in fighters:
		if g.spec.ward_radius > 0.0 and g.is_alive() and g.awake and g.team == f.team and not opposed(g, f) \
				and absf(g.pos.x - f.pos.x) <= g.spec.ward_radius and absf(g.pos.y - f.pos.y) <= tuning.ward_height:
			return true
	return false


# MARK: Canonical state


func to_canon() -> Dictionary:
	var d := {
		"fighters": fighters, "controlledID": controlled_id, "frame": frame, "hitStop": hit_stop,
		"isOver": is_over, "waveNumber": wave_number, "platformBoxes": platform_boxes,
		"checkpointIndex": checkpoint_index, "collected": Canon.int_set(collected),
		"isComplete": is_complete, "bossID": boss_id if boss_id >= 0 else null,
		"twinID": twin_id if twin_id >= 0 else null, "vowFrames": vow_frames,
		"bossDownFrames": boss_down_frames, "firedScenes": Canon.string_set(fired_scenes),
		"strikes": strikes, "platformDeltas": platform_deltas, "signals": Canon.int_set(signals),
		"leverTimers": lever_timers, "gateOpen": gate_open, "waveLive": wave_live,
		"waveDelay": wave_delay, "switchCooldown": switch_cooldown, "rng": rng, "nextID": next_id,
	}
	# Port-only state, present only once it differs from its start, so Swift's hashes stay as they were.
	if eclipse_offset != 0:
		d["eclipseOffset"] = eclipse_offset
	if level != null and not level.ambushes.is_empty():
		d["ambush"] = [ambush_index, ambush_wave, ambush_delay]
		d["ambushesDone"] = Canon.int_set(ambushes_done)
	return d


func state_hash() -> String:
	return Canon.hash_hex(self)
