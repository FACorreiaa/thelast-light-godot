extends SceneTree
## Hero progression, slice 2 (plan docs/superpowers/plans/2026-12-02-hero-progression-slice2.md): Seraphine's and
## Nimue's abilities. Slice 1's arenas are reused from test_progression.gd.

const P1 := preload("res://tests/test_progression.gd")

var failed := 0
var checks := 0
var t: Tuning


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		print("FAIL ", what)


func _init() -> void:
	t = Tuning.load_default()
	_data()
	_binding_bolt()
	_shelter()
	_sunburst()
	_shadowstep()
	_flare()
	_switchback()
	print("progression2: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)


static func _ids(list: Array) -> Array:
	return list.map(func(a: Dictionary) -> String: return String(a.id))


func _data() -> void:
	var p := Progression.load_default()
	for kind: String in ["caelen", "orion", "seraphine", "nimue"]:
		var steps: Array = p.abilities(kind).map(func(a: Dictionary) -> int: return int(a.step))
		check(steps == [1, 2, 3], "%s has one ability per step: %s" % [kind, steps])
	check(_ids(p.abilities("seraphine")) == ["binding_bolt", "shelter", "sunburst"], "Seraphine's track")
	check(_ids(p.abilities("nimue")) == ["shadowstep", "flare", "switchback"], "Nimue's track")
	check(p.slot("seraphine", "sunburst").both_sides and p.slot("seraphine", "binding_bolt").slow_frames == 120,
		"Sunburst cuts both ways; Binding Bolt slows for 120 frames")


## Seraphine presses attack every frame against `kind` at `x`; returns [her swings, slowed ids, hit ids].
func _bolt(step: int, kind: String, x: float) -> Array:
	var w := World.from_level(P1.arena([[kind, x]]), "seraphine", t, 1, -1, {}, {"seraphine": step})
	var foe: Fighter = null
	for f: Fighter in w.fighters:
		if f.kind == kind:
			foe = f
	foe.awake = true
	var swings: Array = []
	var slowed: Array = []
	var hits: Array = []
	var bolting := false
	for i in 120:
		var me := w.controlled()
		for e: Dictionary in w.step(InputFrame.make(0.0, false, false, true)):
			if e.case == "swing" and e.id == me.id:
				swings.append(e.get("slot", e.index))
				bolting = e.get("slot", "") == "binding_bolt"
			if bolting and e.case == "slowed":
				slowed.append(e.id)
			if bolting and e.case == "hit" and e.attacker == me.id:
				hits.append(e.target)
		var f := w.fighter(foe.id)
		if f != null:
			f.ai_cooldown = 1000
	return [swings, slowed, hits, foe.id]


func _binding_bolt() -> void:
	var r := _bolt(1, "dummy", 560.0)
	check((r[0] as Array).slice(0, 3) == [0, 1, "binding_bolt"], "Seraphine at step 1 chains 0, 1, Binding Bolt: %s" % [r[0]])
	check((r[1] as Array).has(r[3]), "Binding Bolt slows what it hits")
	var r0 := _bolt(0, "dummy", 560.0)
	check((r0[0] as Array).all(func(x: Variant) -> bool: return x is int), "at step 0 there is no Binding Bolt: %s" % [r0[0]])
	var rb := _bolt(1, "mason", 600.0)
	check((rb[2] as Array).has(rb[3]) and not (rb[1] as Array).has(rb[3]),
		"a boss is hit by Binding Bolt but not slowed (hit %s, slowed %s)" % [rb[2], rb[1]])


## Seraphine (controlled) and Orion in an arena at `step`; Seraphine casts her heal. Returns [world, warded events].
func _healed(step: int, enemies: Array = []) -> Array:
	var w := World.from_level(P1.arena(enemies, true), "seraphine", t, 1, -1, {}, {"seraphine": step, "orion": step})
	for f: Fighter in w.fighters:
		if f.kind == "orion":
			f.pos.x = w.controlled().pos.x - 60.0
		if f.team == "enemy":
			f.awake = false
			f.ai_cooldown = 100000
	var warded: Array = []
	for i in 3:
		for e: Dictionary in w.step(InputFrame.make(0.0, false, false, false, false, i == 0)):
			if e.case == "warded":
				warded.append(e)
	return [w, warded]


## A forged soldier beside the controlled hero, its slash about to land; returns its id.
func _slash(w: World, lands_in := 1) -> int:
	var me := w.controlled()
	var s := w.fighter(w.spawn("forgedSoldier", me.pos.x + 60.0, 0.0, -1.0))
	s.awake = true
	s.enter_attack(0)
	s.state_frame = s.current_attack().windup - lands_in
	return s.id


## Steps `frames` frames with `inp` on the first; returns the case names that concern the controlled hero.
func _run(w: World, frames: int, inp: InputFrame = null) -> Array:
	var out: Array = []
	var id := w.controlled_id
	for i in frames:
		for e: Dictionary in w.step(inp if i == 0 and inp != null else InputFrame.neutral()):
			if e.get("id", e.get("target", e.get("by", -2))) == id:
				out.append(String(e.case))
	return out


func _shelter() -> void:
	var r := _healed(2)
	var w: World = r[0]
	var ok := true
	for f: Fighter in w.fighters:
		if f.team == "hero":
			ok = ok and f.shelter_frames > 170
	check(ok and (r[1] as Array).size() == 2, "at step 2 the heal wards both heroes at full health (%d warded)" % (r[1] as Array).size())
	check(_healed(1)[1].is_empty() and _healed(1)[0].controlled().shelter_frames == 0, "at step 1 it wards nobody")

	# A slash that would land is cancelled, once.
	var me := w.controlled()
	var hp := me.hp
	_slash(w)
	var cases := _run(w, 8)
	check(w.controlled().hp == hp and cases.has("sheltered") and w.controlled().shelter_frames == 0,
		"the ward takes a slash that would land, and is gone (%s)" % [cases])
	w.controlled().invulnerable = 0
	_slash(w)
	_run(w, 8)
	check(w.controlled().hp < hp, "the next slash hurts")

	# A parried slash, or one passed through in a dodge, keeps the ward.
	var rp := _healed(2)
	var wp: World = rp[0]
	_slash(wp)
	var pc := _run(wp, 6, InputFrame.make(0.0, false, false, true))
	check(pc.has("parried") and not pc.has("sheltered") and wp.controlled().shelter_frames > 0, "a parried slash keeps the ward (%s)" % [pc])
	var rd := _healed(2)
	var wd: World = rd[0]
	_slash(wd, 3)
	var dc := _run(wd, 6, InputFrame.make(0.0, false, false, false, true))
	check(dc.has("evaded") and not dc.has("sheltered") and wd.controlled().shelter_frames > 0, "an evaded slash keeps the ward (%s)" % [dc])

	# An explosion is cancelled; a hazard is not.
	var re := _healed(2)
	var we: World = re[0]
	var m := we.controlled()
	var drone := we.fighter(we.spawn("scrapDrone", m.pos.x + 30.0, 0.0, -1.0))
	drone.awake = true
	drone.enter(Fighter.St.FUSE)
	var ev: Array = []
	var before := m.hp
	we._explode(drone.id, ev)
	check(we.controlled().hp == before and ev.any(func(e: Dictionary) -> bool: return e.case == "sheltered"), "an explosion is cancelled by the ward")
	var rh := _healed(2)
	var wh: World = rh[0]
	var hm := wh.controlled()
	var hpb := hm.hp
	wh.level.hazards.append(Level.Hazard.from_data({"box": {"minX": hm.pos.x - 40.0, "minY": 0.0, "maxX": hm.pos.x + 40.0, "maxY": 150.0},
		"damage": 12.0, "period": 2, "onFrames": 2, "phase": 0, "warning": 0}))
	var hc := _run(wh, 6)
	check(wh.controlled().hp < hpb and wh.controlled().shelter_frames > 0, "a hazard hurts through the ward, which stays (%s)" % [hc])

	# It lasts 180 frames.
	var rt := _healed(2)
	var wt: World = rt[0]
	_run(wt, 180)
	check(wt.controlled().shelter_frames == 0, "the ward runs out (%d)" % wt.controlled().shelter_frames)


## Seraphine dodges at frame 0 and presses attack once at frame `at`; returns [her first swing (slot or index) or
## null, the frame it came, hit target ids during a Sunburst].
func _dodge_press(step: int, at: int, enemies: Array = []) -> Array:
	var tt := Tuning.load_default()
	tt.dummy.immortal = false
	tt.dummy.max_hp = 100000.0
	var w := World.from_level(P1.arena(enemies), "seraphine", tt, 1, -1, {}, {"seraphine": step})
	var id := w.controlled_id
	var got: Variant = null
	var when := -1
	var hits: Array = []
	var bursting := false
	for i in 50:
		var inp := InputFrame.make(0.0, false, false, i == at, i == 0)
		for e: Dictionary in w.step(inp):
			if e.case == "swing" and e.id == id and got == null:
				got = e.get("slot", e.index)
				when = i
				bursting = str(got) == "sunburst"
			if bursting and e.case == "hit" and e.attacker == id and not hits.has(e.target):
				hits.append(e.target)
	return [got, when, hits]


func _sunburst() -> void:
	check(str(_dodge_press(3, 12)[0]) == "sunburst", "attack late in a dodge at step 3 is a Sunburst (%s)" % [_dodge_press(3, 12)[0]])
	check(str(_dodge_press(3, 21)[0]) == "sunburst", "attack just after the dodge is a Sunburst (%s)" % [_dodge_press(3, 21)[0]])
	check(_dodge_press(3, 31)[0] is int, "15 frames after, a kit swing (%s)" % [_dodge_press(3, 31)[0]])
	var early := _dodge_press(3, 6)
	check(str(early[0]) != "sunburst" and (early[0] == null or int(early[1]) >= 16),
		"a press early in the dodge cuts nothing short and is no Sunburst (%s at %d)" % [early[0], early[1]])
	check(_dodge_press(2, 12)[0] is int, "at step 2, no Sunburst (%s)" % [_dodge_press(2, 12)[0]])
	var both := _dodge_press(3, 12, [["dummy", 470], ["dummy", 560]])
	check(str(both[0]) == "sunburst" and (both[2] as Array).size() == 2, "a Sunburst hits enemies on both sides (%s)" % [both[2]])


## Nimue (controlled, at `step`) dodges right through `kind` standing at `x`, then presses attack `press_after`
## frames after the dodge (-1: never). Returns [world, foe id, shadowed?, her first swing after the dodge].
func _through(step: int, kind := "forgedSoldier", x := 460.0, press_after := 4, kill := false) -> Array:
	var w := World.from_level(P1.arena([[kind, x]]), "nimue", t, 1, -1, {}, {"nimue": step})
	var foe: Fighter = null
	for f: Fighter in w.fighters:
		if f.kind == kind:
			foe = f
	foe.awake = true
	foe.facing = -1.0
	var id := w.controlled_id
	var shadowed := false
	var swing: Variant = null
	var ended := -1
	for i in 90:
		var f := w.fighter(foe.id)
		if f != null:
			f.ai_cooldown = 100000
		var me := w.fighter(id)
		if ended < 0 and i > 0 and me.state != Fighter.St.DODGE:
			ended = i
			if kill and f != null:
				f.hp = 0.0
				f.enter(Fighter.St.DEAD)
		var press := ended >= 0 and press_after >= 0 and i == ended + press_after
		for e: Dictionary in w.step(InputFrame.make(0.0, false, false, press, i == 0)):
			if e.case == "shadowed" and e.id == id:
				shadowed = true
			if e.case == "swing" and e.id == id and swing == null and ended >= 0:
				swing = e.get("slot", e.index)
		if swing != null:
			break
	return [w, foe.id, shadowed, swing]


## The hero's current swing landing on fighter `fid` standing guard facing her: "hit" or "blocked".
func _lands_on(w: World, fid: int, attack: Specs.AttackSpec) -> String:
	var me := w.controlled()
	var t_i := w.index_of(fid)
	var foe := w.fighters[t_i]
	foe.facing = 1.0 if me.pos.x > foe.pos.x else -1.0
	foe.enter(Fighter.St.IDLE)
	foe.invulnerable = 0
	var ev: Array = []
	w._land(attack, w.index_of(me.id), t_i, foe.pos.copy(), ev)
	for e: Dictionary in ev:
		if e.case in ["hit", "blocked"]:
			return String(e.case)
	return "none"


func _shadowstep() -> void:
	var r := _through(1)
	var w: World = r[0]
	check(r[2], "dodging through a soldier at step 1 opens Shadowstep")
	check(str(r[3]) == "shadowstep", "attacking just after is a Shadowstep (%s)" % [r[3]])
	var me := w.controlled()
	var foe := w.fighter(r[1])
	check(me.facing * (foe.pos.x - me.pos.x) > 0.0, "she turns to face it")
	check(_lands_on(w, r[1], me.current_attack()) == "hit", "the Shadowstep is not stopped by its shield, even from the front")
	w.controlled().slot = ""
	check(_lands_on(w, r[1], me.spec.attacks[0]) == "blocked", "a kit swing from the front is (sanity)")
	check(_through(1, "forgedSoldier", 460.0, 50)[3] is int, "50 frames after the dodge, a kit swing")
	check(not _through(1, "forgedSoldier", 900.0)[2], "a dodge that passes nobody opens nothing")
	check(_through(1, "forgedSoldier", 460.0, 4, true)[3] is int, "its target dead, the press is a kit swing")
	var r0 := _through(0)
	check(not r0[2] and r0[3] is int, "at step 0, nothing new (%s)" % [r0[3]])
	var rb := _through(1, "lineWarden", 460.0)
	if str(rb[3]) == "shadowstep":
		var wb: World = rb[0]
		check(_lands_on(wb, rb[1], wb.controlled().current_attack()) == "blocked", "a boss's shield stops a Shadowstep")
	else:
		check(rb[2], "dodging through the Line Warden opens Shadowstep (%s)" % [rb[3]])


## Nimue (controlled, at `step`) places a decoy at x 400 and steps away. `setup` arranges the room around the
## decoy (called with world and decoy). Runs `frames` frames; returns [world, decoy id, flared events, the room's
## ids from setup, the frame of each flared].
func _decoy(step: int, frames: int, setup: Callable) -> Array:
	var w := World.from_level(P1.arena(), "nimue", t, 1, -1, {}, {"nimue": step})
	var flared: Array = []
	var did := -1
	for e: Dictionary in w.step(InputFrame.make(0.0, false, false, false, false, true)):
		pass
	for i in 3:
		for e: Dictionary in w.step(InputFrame.neutral()):
			if e.case == "decoyPlaced":
				did = e.id
	for f: Fighter in w.fighters:
		if f.spec.is_decoy:
			did = f.id
	w.controlled().pos.x = 100.0
	var room: Dictionary = setup.call(w, w.fighter(did))
	for i in frames:
		for f: Fighter in w.fighters:
			if f.team == "enemy" and f.spec.boss:
				f.ai_cooldown = 100000
		for e: Dictionary in w.step(InputFrame.neutral()):
			if e.case == "flared":
				flared.append(e)
				room["fuse_at_flare"] = room.has("drone") and w.fighter(room.drone) != null and w.fighter(room.drone).state == Fighter.St.FUSE
				room["soldier_at_flare"] = Fighter.STATE_NAMES[w.fighter(room.soldier).state] if room.has("soldier") and w.fighter(room.soldier) != null else ""
				room["boss_at_flare"] = Fighter.STATE_NAMES[w.fighter(room.boss).state] if room.has("boss") and w.fighter(room.boss) != null else ""
	return [w, did, flared, room]


## A soldier striking the decoy, a boss beside it; `hp` sets the decoy's health first.
static func _strike_decoy(w: World, d: Fighter, hp := -1.0) -> Dictionary:
	if hp > 0.0:
		d.hp = hp
	var s := w.fighter(w.spawn("forgedSoldier", d.pos.x + 60.0, 0.0, -1.0))
	s.awake = true
	s.enter_attack(0)
	s.state_frame = s.current_attack().windup - 1
	var b := w.fighter(w.spawn("lastOracle", d.pos.x - 100.0, 0.0, 1.0))
	b.awake = true
	return {"soldier": s.id, "boss": b.id}


func _flare() -> void:
	var r := _decoy(2, 12, func(w: World, d: Fighter) -> Dictionary: return _strike_decoy(w, d))
	var room: Dictionary = r[3]
	check((r[2] as Array).size() == 1, "at step 2 a struck decoy bursts (%d)" % (r[2] as Array).size())
	check(room.get("soldier_at_flare", "") == "staggered" and room.get("boss_at_flare", "") != "staggered",
		"the burst staggers the soldier that struck it, not the boss (%s, %s)" % [room.get("soldier_at_flare", ""), room.get("boss_at_flare", "")])
	check((r[2] as Array)[0].get("by", -1) == (r[0] as World).controlled_id if not (r[2] as Array).is_empty() else false, "the burst names Nimue")
	var long := _decoy(2, 260, func(w: World, d: Fighter) -> Dictionary: return _strike_decoy(w, d))
	check((long[2] as Array).size() == 1, "struck, then faded: one burst (%d)" % (long[2] as Array).size())
	var killed := _decoy(2, 30, func(w: World, d: Fighter) -> Dictionary: return _strike_decoy(w, d, 1.0))
	check((killed[2] as Array).size() == 1, "killed by the hit: one burst (%d)" % (killed[2] as Array).size())
	var quiet := _decoy(2, 260, func(_w: World, _d: Fighter) -> Dictionary: return {})
	check((quiet[2] as Array).size() == 1, "left alone, it bursts as it fades (%d)" % (quiet[2] as Array).size())
	var lit := _decoy(2, 12, func(w: World, d: Fighter) -> Dictionary:
		var rm := _strike_decoy(w, d)
		var dr := w.fighter(w.spawn("scrapDrone", d.pos.x + 40.0, 0.0, -1.0))
		dr.awake = true
		dr.enter(Fighter.St.FUSE)
		rm["drone"] = dr.id
		return rm)
	check(lit[3].get("fuse_at_flare", false), "a lit drone in reach stays lit")
	var one := _decoy(1, 260, func(w: World, d: Fighter) -> Dictionary: return _strike_decoy(w, d))
	check((one[2] as Array).is_empty(), "at step 1, no burst")
	var w1 := World.from_level(P1.arena(), "nimue", t, 1, -1, {}, {"nimue": 1})
	w1.step(InputFrame.make(0.0, false, false, false, false, true))
	w1.step(InputFrame.neutral())
	var own := -2
	for f: Fighter in w1.fighters:
		if f.spec.is_decoy:
			own = f.owner
	check(own == -1, "and below step 2 the decoy carries no owner (%d)" % own)


## Nimue (at `step`) places a decoy at `at` on `level` and is moved to `to`. Returns [world, decoy id].
func _placed(step: int, level: Level, at := 400.0, to := 600.0) -> Array:
	var w := World.from_level(level, "nimue", t, 1, -1, {}, {"nimue": step})
	w.controlled().pos.x = at
	w.step(InputFrame.make(0.0, false, false, false, false, true))
	w.step(InputFrame.neutral())
	var did := -1
	for f: Fighter in w.fighters:
		if f.spec.is_decoy:
			did = f.id
	w.controlled().pos.x = to
	w.step(InputFrame.neutral())
	return [w, did]


## Presses special once and steps a few frames; returns [switched events, decoys placed].
func _press_special(w: World) -> Array:
	var sw: Array = []
	var placed := 0
	for i in 4:
		for e: Dictionary in w.step(InputFrame.make(0.0, false, false, false, false, i == 0)):
			if e.case == "switched":
				sw.append(e)
			if e.case == "decoyPlaced":
				placed += 1
	return [sw, placed]


func _switchback() -> void:
	var r := _placed(3, P1.arena())
	var w: World = r[0]
	var d0 := w.fighter(r[1])
	check(d0 != null and w.controlled().special_cooldown > 0, "a decoy stands and the cooldown runs")
	var got := _press_special(w)
	var me := w.controlled()
	var d := w.fighter(r[1])
	check((got[0] as Array).size() == 1 and absf(me.pos.x - 400.0) < 2.0 and d != null and absf(d.pos.x - 600.0) < 2.0,
		"at step 3, special swaps Nimue and her decoy (%d, me %.0f, decoy %.0f)" % [(got[0] as Array).size(), me.pos.x, d.pos.x if d != null else -1.0])
	var again := _press_special(w)
	check((again[0] as Array).is_empty() and int(again[1]) == 0 and absf(w.controlled().pos.x - 400.0) < 2.0,
		"once per decoy: a second press does nothing")

	# Refused: the decoy in the air, or on eclipse ground about to go. Nothing happens.
	var ra := _placed(3, P1.arena())
	var wa: World = ra[0]
	var da := wa.fighter(ra[1])
	da.on_ground = false
	da.pos.y = 120.0
	var cd := wa.controlled().special_cooldown
	var air := _press_special(wa)
	check((air[0] as Array).is_empty() and int(air[1]) == 0 and absf(wa.controlled().pos.x - 600.0) < 2.0
		and wa.fighter(ra[1]) != null and wa.controlled().special_cooldown < cd,
		"a decoy in the air: refused, nothing changes")
	var re := _placed(3, P1.bridge(480), 700.0, 400.0)
	var we: World = re[0]
	for fr in 960:
		we.frame = fr
		if we.eclipse_swap_in() == 30 and we.eclipse_solid(we.platforms[1]):
			break
	var ecl := _press_special(we)
	check((ecl[0] as Array).is_empty() and int(ecl[1]) == 0 and absf(we.controlled().pos.x - 400.0) < 2.0,
		"a decoy on eclipse ground about to go: refused")

	# At step 2 the press is today's: nothing while the cooldown runs.
	var r2 := _placed(2, P1.arena())
	var two := _press_special(r2[0])
	check((two[0] as Array).is_empty() and int(two[1]) == 0, "at step 2 there is no Switchback")
