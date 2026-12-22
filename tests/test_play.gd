extends SceneTree
## The play layer (data/play/, docs/superpowers/specs/2026-12-22-finish-the-game-design.md): what a person plays on top
## of the levels the Swift oracle checks. Ambushes, the two Chapter 4 enemies, the won boss fight and the Last Stand.
##   godot --headless --path . -s res://tests/test_play.gd [-- --routes] [--shard=I/N] [--levels=a,b]
## --routes: instead of the rules, every lead finishes every level with the layer on, with health to spare.

const FRAMES := 60 * 300
const LEADS := ["caelen", "seraphine", "nimue", "valen", "elyra", "lira", "xaj"]

var failed := 0
var checks := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		print("FAIL ", what)


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.has("--routes"):
		var shard := 0
		var shards := 1
		for a in args:
			if a.begins_with("--shard="):
				shard = int(a.trim_prefix("--shard=").get_slice("/", 0))
				shards = int(a.trim_prefix("--shard=").get_slice("/", 1))
		_routes(shard, shards)
		print("play routes: %d checks, %d failed" % [checks, failed])
	else:
		_layer()
		_ambush()
		_ambush_partner_and_retry()
		_walls_keep_out()
		_stand_ins()
		_crawlers()
		_their_blows_land()
		_won_stays_won()
		_last_stand()
		print("play: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)


static func sturdy() -> Tuning:
	var t := Tuning.load_default()
	for lead: String in LEADS + ["orion"]:
		t.spec(lead).max_hp = 100000.0
	return t


func _level_ids() -> Array[String]:
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/index.json"))
	var ids: Array[String] = []
	for l: Variant in index.levels:
		ids.append(String(l))
	return ids


## A flat room 2000 wide with one ambush between 600 and 1400.
func _room(ambushes: Array, enemies: Array = []) -> Level:
	var l := Level.from_data({"name": "Room", "width": 2000.0, "start": {"x": 200.0, "y": 0.0},
		"platforms": [{"box": {"minX": -200.0, "minY": -200.0, "maxX": 2200.0, "maxY": 0.0}, "oneWay": false,
			"travel": {"x": 0.0, "y": 0.0}, "period": 0}],
		"hazards": [], "levers": [], "plates": [], "gates": [], "checkpoints": [{"x": 1500.0, "y": 0.0}], "pickups": [],
		"enemies": enemies, "partner": null, "boss": null, "twin": null, "scenes": [], "exitX": 1900.0, "killY": -400.0})
	l.lay({"ambushes": ambushes})
	return l


func _right() -> InputFrame:
	return InputFrame.make(1.0)


func _count(events: Array, name: String) -> int:
	return events.filter(func(e: Dictionary) -> bool: return e.case == name).size()


## Every level that is not a boss room has an ambush; its walls stand on still, solid ground; the bare level the
## oracle replays has none.
func _layer() -> void:
	for id in _level_ids():
		var bare := Level.load_id(id)
		var l := Level.load_play(id)
		check(bare.ambushes.is_empty() and not bare.play, "%s: the bare level carries no layer" % id)
		check(l.play and l.id == id, "%s: the play level knows it is one" % id)
		check((l.boss != null) == l.ambushes.is_empty(), "%s: ambushes are for levels without a boss, and all of them" % id)
		for a in l.ambushes:
			check(a.x1 - a.x0 >= 460.0 and a.waves.size() >= 2, "%s: room to fight and at least two waves" % id)
			check(l.exit_x > a.x1, "%s: the exit is past the ambush" % id)
			for x: float in [a.x0, a.x0 + 60.0, (a.x0 + a.x1) / 2.0, a.x1 - 60.0, a.x1]:
				var floor_ok := l.platforms.any(func(p: Level.Platform) -> bool:
					return not p.one_way and not p.moves() and p.eclipse == 0 and p.box.min_x <= x and x <= p.box.max_x \
						and p.box.max_y == a.y)
				check(floor_ok, "%s: solid ground at x %.0f" % [id, x])
			# Touching it from inside, then falling, would skip the fight.
			for c in l.checkpoints:
				check(c.x < a.x1 - 60.0 or c.x > a.x1 + 40.0, "%s: no checkpoint at the far wall of the ambush at %.0f" % [id, a.x0])
			for h in l.hazards:
				check(h.box.max_x < a.x0 or h.box.min_x > a.x1, "%s: no hazard inside the ambush" % id)
			# A gate or a wall of the eclipse in the room could end the fight with a hero on each side of it, and the plate
			# that opens it on neither.
			for g in l.gates:
				check(g.box.max_x < a.x0 or g.box.min_x > a.x1, "%s: no gate inside the ambush at %.0f" % [id, a.x0])
			for p in l.platforms:
				check(p.eclipse == 0 or p.box.max_y <= a.y or p.box.min_y > a.y + 160.0 or p.box.max_x < a.x0 or p.box.min_x > a.x1,
					"%s: no wall of the eclipse inside the ambush at %.0f" % [id, a.x0])


func _ambush() -> void:
	var l := _room([{"x0": 600.0, "x1": 1400.0, "y": 0.0, "waves": [[["scrapDrone", 0.9]], [["scrapDrone", 0.1], ["scrapDrone", 0.9]]]}])
	var w := World.from_level(l, "caelen", sturdy(), 1)
	var evs: Array = []
	var shut := -1
	for i in 600:
		evs.append_array(w.step(_right()))
		if _count(evs, "ambushStarted") == 1:
			shut = i
			break
	check(shut > 0 and w.ambush_live(), "walking in starts the ambush")
	check(w.controlled().pos.x > 600.0 and w.controlled().pos.x < 1400.0, "the hero is inside when it shuts")
	for i in 240:
		evs.append_array(w.step(_right()))
	check(w.controlled().pos.x <= 1400.0, "the way on is shut: at %.0f" % w.controlled().pos.x)
	var pilot := Autopilot.new(false)
	for i in FRAMES:
		if _count(evs, "ambushCleared") > 0:
			break
		evs.append_array(w.step(pilot.input_for(w)))
	check(_count(evs, "ambushWave") == 2 and _count(evs, "spawned") == 3, "both waves came: %d waves, %d enemies" % [_count(evs, "ambushWave"), _count(evs, "spawned")])
	check(_count(evs, "ambushCleared") == 1 and not w.ambush_live(), "clearing them ends it")
	for i in 600:
		if w.is_over:
			break
		evs.append_array(w.step(_right()))
	check(w.is_complete, "the way is open again")
	check(_count(evs, "ambushStarted") == 1, "it does not start twice")
	# The same seed and inputs give the same fight.
	var a := World.from_level(l, "caelen", sturdy(), 7)
	var b := World.from_level(l, "caelen", sturdy(), 7)
	var pa := Autopilot.new(true)
	var pb := Autopilot.new(true)
	for i in 900:
		a.step(pa.input_for(a))
		b.step(pb.input_for(b))
	check(a.state_hash() == b.state_hash(), "an ambush is deterministic")


func _ambush_partner_and_retry() -> void:
	var l := _room([{"x0": 600.0, "x1": 1400.0, "y": 0.0, "waves": [[["scrapDrone", 0.9]], [["scrapDrone", 0.9]]]}])
	l.partner = Level.Placement.from_data({"kind": "orion", "pos": {"x": 150.0, "y": 0.0}})
	var w := World.from_level(l, "caelen", sturdy(), 1)
	var orion: Fighter = null
	for f in w.fighters:
		if f.kind == "orion":
			orion = f
	w.fighters[w.index_of(orion.id)].pos.x = 210.0
	w.fighters[w.index_of(w.controlled_id)].pos.x = 700.0
	w.step(InputFrame.neutral())
	check(w.ambush_live(), "standing inside starts it")
	check(w.fighter(orion.id).pos.x > 600.0, "a partner left outside is brought in: at %.0f" % w.fighter(orion.id).pos.x)
	# A partner who fell gets up when the room is cleared.
	var oi := w.index_of(orion.id)
	w.fighters[oi].hp = 0.0
	w.fighters[oi].enter(Fighter.St.DEAD)
	var pilot := Autopilot.new(true)
	var evs: Array = []
	for i in FRAMES:
		if not w.ambush_live():
			break
		evs.append_array(w.step(pilot.input_for(w)))
	check(_count(evs, "revived") == 1 and w.fighter(orion.id).is_alive(), "clearing it gets a fallen partner up")
	# After a retry from a checkpoint past it, it stays done.
	var r := World.from_level(l, "caelen", sturdy(), 1, 0)
	r.fighters[r.index_of(r.controlled_id)].pos.x = 900.0
	r.step(InputFrame.neutral())
	check(not r.ambush_live(), "a retry from past it does not bring it back")
	# Nimue cannot swap places with a decoy on the other side of the wall.
	var n := World.from_level(_room([{"x0": 600.0, "x1": 1400.0, "y": 0.0, "waves": [[["scrapDrone", 0.9]], [["scrapDrone", 0.9]]]}]), "nimue",
		sturdy(), 1, -1, {}, {"nimue": 3})
	n.fighters[n.index_of(n.controlled_id)].pos.x = 540.0
	n.step(InputFrame.make(0.0, false, false, false, false, true))
	for i in 40:
		n.step(InputFrame.neutral())
	var decoys: Array = n.fighters.filter(func(f: Fighter) -> bool: return f.spec.is_decoy)
	check(decoys.size() == 1 and decoys[0].pos.x < 600.0, "her decoy stands outside")
	n.fighters[n.index_of(n.controlled_id)].pos.x = 700.0
	n.step(InputFrame.neutral())
	check(n.ambush_live(), "she is shut in without it")
	for i in 30:
		n.step(InputFrame.make(0.0, false, false, false, false, i % 10 == 0))
	check(n.controlled().pos.x > 600.0, "and stays in: at %.0f" % n.controlled().pos.x)


func _enemy(kind: String, x: float, y := 0.0) -> Dictionary:
	return {"kind": kind, "pos": {"x": x, "y": y}}


func _stand_ins() -> void:
	var l := _room([], [_enemy("standIn", 420.0), _enemy("standIn", 620.0)])
	var w := World.from_level(l, "caelen", sturdy(), 1)
	var hero := w.index_of(w.controlled_id)
	var ids: Array = w.fighters.filter(func(f: Fighter) -> bool: return f.kind == "standIn").map(func(f: Fighter) -> int: return f.id)
	for i in 200:
		w.step(_right() if w.controlled().pos.x < 520.0 else InputFrame.neutral())
	check(ids.all(func(id: int) -> bool: return not w.fighter(id).awake), "Stand-ins take no notice of someone among them")
	check(w.controlled().hp == w.controlled().spec.max_hp, "and hurt nobody")
	w.fighters[w.index_of(ids[0])].hp -= 5.0
	w.step(InputFrame.neutral())
	w.step(InputFrame.neutral())
	check(ids.all(func(id: int) -> bool: return w.fighter(id).awake), "strike one and all of them turn")
	# Orion says to leave them, so he does: only the player's own blow, or a fight already begun, turns them.
	var l2 := Level.load_play("still_quarter")
	var o := World.from_level(l2, "caelen", sturdy(), 1)
	var still: Array = o.fighters.filter(func(f: Fighter) -> bool: return f.kind == "standIn" and f.pos.x < 1000.0).map(func(f: Fighter) -> int: return f.id)
	for i in 600:
		o.step(_right() if o.controlled().pos.x < 600.0 else InputFrame.neutral())
	check(still.size() == 3 and still.all(func(id: int) -> bool: return not o.fighter(id).awake), "Orion leaves them alone too")
	o.fighters[o.index_of(still[0])].hp -= 5.0
	for i in 600:
		o.step(InputFrame.neutral())
	check(still.any(func(id: int) -> bool: return o.fighter(id) == null or o.fighter(id).hp < 65.0), "and fights them once they turn")
	# It waits for a swing that misses, and answers it.
	var answer := func(swing: bool) -> int:
		var u := World.from_level(_room([], [_enemy("standIn", 800.0)]), "caelen", sturdy(), 1)
		var h := u.index_of(u.controlled_id)
		var s: int = u.fighters.filter(func(f: Fighter) -> bool: return f.kind == "standIn")[0].id
		u.fighters[h].pos.x = 640.0
		u.fighters[u.index_of(s)].awake = true
		for i in 60:
			u.step(InputFrame.neutral())
		for i in 60:
			for e: Dictionary in u.step(InputFrame.make(0.0, false, false, swing and i == 0)):
				if e.case == "swing" and e.id == s:
					return i
		return -1
	var after_miss: int = answer.call(true)
	var unprovoked: int = answer.call(false)
	check(after_miss >= 0 and after_miss < 40, "a missed swing is answered at once: %d" % after_miss)
	check(unprovoked < 0 or unprovoked > after_miss, "without one it waits: %d" % unprovoked)


func _crawlers() -> void:
	var l := _room([], [_enemy("scaffoldCrawler", 700.0, 230.0)])
	var w := World.from_level(l, "caelen", sturdy(), 1)
	var id: int = w.fighters.filter(func(f: Fighter) -> bool: return f.kind == "scaffoldCrawler")[0].id
	for i in 60:
		w.step(InputFrame.neutral())
	check(w.fighter(id).pos.y == 230.0 and w.fighter(id).pos.x == 700.0, "a Crawler clings where it is until someone passes under")
	var woke := -1
	var landed := -1
	var evs: Array = []
	for i in 400:
		var step: Array = w.step(_right() if w.controlled().pos.x < 690.0 else InputFrame.neutral())
		evs.append_array(step)
		for e: Dictionary in step:
			if e.case == "woke" and e.id == id:
				woke = i
			if e.case == "landed" and e.id == id and landed < 0:
				landed = i
		if landed >= 0:
			break
	check(woke >= 0 and landed - woke >= 20, "it stirs before it drops: woke %d, landed %d" % [woke, landed])
	for i in 600:
		evs.append_array(w.step(InputFrame.neutral()))
	check(evs.any(func(e: Dictionary) -> bool: return e.case == "swing" and e.id == id), "then it fights")
	# It falls past a ledge between it and the floor, so it never sits out of reach.
	var ledge := _room([], [_enemy("scaffoldCrawler", 700.0, 230.0)])
	ledge.platforms.append(Level.Platform.from_data({"box": {"minX": 600.0, "minY": 90.0, "maxX": 800.0, "maxY": 100.0}, "oneWay": true,
		"travel": {"x": 0.0, "y": 0.0}, "period": 0}))
	var u := World.from_level(ledge, "caelen", sturdy(), 1)
	for i in 300:
		u.step(_right() if u.controlled().pos.x < 640.0 else InputFrame.neutral())
	check(u.fighters.any(func(f: Fighter) -> bool: return f.kind == "scaffoldCrawler" and f.pos.y == 0.0), "a Crawler falls past ledges to the floor")
	# In play a Crawler joins the two Scrap Drones the Mason calls; the level the goldens replay has the drones alone.
	for play: bool in [true, false]:
		var m := World.from_level(Level.load_play("masons_span") if play else Level.load_id("masons_span"), "caelen", sturdy(), 1)
		var b := m.index_of(m.boss_id)
		m.fighters[b].awake = true
		m.fighters[b].pending_effect = Brains.MASON_CALL
		var kinds: Array = m.step(InputFrame.neutral()).filter(func(e: Dictionary) -> bool: return e.case == "spawned").map(func(e: Dictionary) -> String: return e.kind)
		var want := ["scrapDrone", "scrapDrone", "scaffoldCrawler"] if play else ["scrapDrone", "scrapDrone"]
		check(kinds == want, "the Mason calls %s (play %s): %s" % [want, play, kinds])
		if play:
			# One that outlives the drones neither holds up the next call nor takes a place in it.
			for i in m.fighters.size():
				if m.fighters[i].kind == "scrapDrone":
					m.fighters[i].hp = 0.0
					m.fighters[i].enter(Fighter.St.DEAD)
			m.fighters[m.index_of(m.boss_id)].pending_effect = Brains.MASON_CALL
			var again: Array = []
			for i in 5:
				again.append_array(m.step(InputFrame.neutral()))
			kinds = again.filter(func(e: Dictionary) -> bool: return e.case == "spawned").map(func(e: Dictionary) -> String: return e.kind)
			check(kinds == ["scrapDrone", "scrapDrone"], "called again, the drones come and no second Crawler: %s" % [kinds])


## Each blow of the two new machines lands on someone who just stands there: a lunge runs through the windup too, and a
## long one carries the machine past its target before it strikes.
## While a room is shut, whoever was left outside waits: nobody inside can get at them, so they may not get at anyone.
func _walls_keep_out() -> void:
	for kind: String in ["forgedSoldier", "lanternGunner"]:
		for awake: bool in [true, false]:
			var what := "%s (%s)" % [kind, "awake" if awake else "asleep"]
			var w := World.from_level(_room([{"x0": 600.0, "x1": 1400.0, "y": 0.0, "waves": [[["scrapDrone", 0.9]]]}],
				[_enemy(kind, 560.0)]), "caelen", sturdy(), 1)
			var id: int = w.fighters.filter(func(f: Fighter) -> bool: return f.kind == kind)[0].id
			w.fighters[w.index_of(id)].awake = awake
			w.fighters[w.index_of(w.controlled_id)].pos.x = 660.0
			w.step(InputFrame.neutral())
			check(w.ambush_live() and not w.in_ambush(w.fighter(id)), "%s is left outside" % what)
			var swings := 0
			var struck := 0
			for i in 600:
				# The drone inside stays far off, so the room stays shut and only the outsider could do harm.
				for f in w.fighters:
					if f.kind == "scrapDrone":
						f.pos.x = 1300.0
						f.vel = Vec2.zero()
				for e: Dictionary in w.step(InputFrame.make(-1.0, false, i % 40 == 0) if i < 300 else InputFrame.neutral()):
					if e.case == "swing" and e.id == id:
						swings += 1
					if e.case == "hit" and (e.attacker == id or e.target == id):
						struck += 1
			check(w.ambush_live() and swings == 0 and struck == 0, "%s waits and no blow crosses the wall: %d swings, %d hits" % [what, swings, struck])
			for i in w.fighters.size():
				if w.fighters[i].kind == "scrapDrone":
					w.fighters[i].enter(Fighter.St.DEAD)
			var after := 0
			for i in 600:
				for e: Dictionary in w.step(InputFrame.neutral()):
					if e.case == "swing" and e.id == id:
						after += 1
			check(not w.ambush_live() and after > 0, "%s fights again once it opens: %d swings" % [what, after])


func _their_blows_land() -> void:
	for kind: String in ["standIn", "scaffoldCrawler"]:
		var w := World.from_level(_room([], [_enemy(kind, 800.0)]), "caelen", sturdy(), 1)
		w.fighters[w.index_of(w.controlled_id)].pos.x = 640.0
		var id: int = w.fighters.filter(func(f: Fighter) -> bool: return f.kind == kind)[0].id
		w.fighters[w.index_of(id)].awake = true
		var swings := 0
		for i in 900:
			for e: Dictionary in w.step(InputFrame.neutral()):
				if e.case == "swing" and e.id == id:
					swings += 1
		var hurt := w.controlled().spec.max_hp - w.controlled().hp
		check(swings >= 4 and hurt >= 10.0 * float(swings) / 2.0, "%s: most blows land (%d swings, %.0f damage)" % [kind, swings, hurt])


func _won_stays_won() -> void:
	for play: bool in [true, false]:
		var w := World.from_level(Level.load_play("masons_span") if play else Level.load_id("masons_span"), "caelen", sturdy(), 1)
		var help := w.spawn("scrapDrone", 900.0, 0.0)
		var b := w.index_of(w.boss_id)
		w.fighters[b].hp = 0.0
		w.fighters[b].enter(Fighter.St.DEAD)
		w.step(InputFrame.neutral())
		w.step(InputFrame.neutral())
		check(w.fighter(help).is_alive() != play, "the boss's help falls with it in play only (play %s)" % play)


func _last_stand() -> void:
	var w := World.last_stand(3, sturdy(), "xaj", {})
	check(w.controlled().kind == "xaj" and w.fighters.any(func(f: Fighter) -> bool: return f.kind == "orion"), "the lead and Orion stand together")
	var bosses := 0
	for i in World.LAST_STAND.size():
		var has_boss: bool = World.LAST_STAND[i].any(func(s: Array) -> bool: return w.tuning.spec(s[0]).boss)
		check(has_boss == ((i + 1) % 5 == 0), "wave %d: a boss every fifth wave and no other" % (i + 1))
		bosses += 1 if has_boss else 0
	check(bosses >= 3, "at least three bosses")
	# It grows: past the last wave the list comes round again with company.
	var n := World.LAST_STAND.size()
	check(w.stand_wave(n).size() > w.stand_wave(0).size(), "the second time round is bigger")
	var evs: Array = []
	for i in 60 * 60:
		if w.wave_number >= 2 or w.is_over:
			break
		evs.append_array(w.step(DemoBot.input_for(w)))
	check(w.wave_number >= 2, "clearing a wave brings the next")
	# It ends when both are down, and says how far they got.
	for f in w.fighters:
		if f.team == "hero":
			f.hp = 0.0
			f.enter(Fighter.St.DEAD)
	evs = w.step(InputFrame.neutral())
	check(_count(evs, "heroDown") == 1 and w.is_over, "it ends when nobody is standing")


func _routes(shard: int, shards: int) -> void:
	var only: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--levels="):
			only = a.trim_prefix("--levels=").split(",", false)
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/index.json"))
	var n := -1
	for chapter: Dictionary in index.chapters:
		for lead: String in LEADS:
			for id: String in chapter.route[lead]:
				for fights: bool in [true, false]:
					# Walking is about the way through, the same for every lead: Caelen walks it for all of them.
					if not fights and lead != "caelen":
						continue
					n += 1
					if n % shards != shard or (not only.is_empty() and not only.has(id)):
						continue
					var cs := Progression.chapter_step(id)
					var w := World.from_level(Level.load_play(id), lead, sturdy(), 1, -1, {}, {lead: cs, "orion": cs})
					var pilot := Autopilot.new(fights)
					var cleared := 0
					for i in FRAMES:
						if w.is_over:
							break
						cleared += _count(w.step(pilot.input_for(w)), "ambushCleared")
					var how := "fighting" if fights else "walking"
					check(w.is_complete, "%s in %s (%s) stopped at x %.0f" % [lead, id, how, w.controlled().pos.x])
					check(cleared == w.level.ambushes.size(), "%s in %s (%s): %d of %d ambushes cleared" % [lead, id, how, cleared, w.level.ambushes.size()])
