extends SceneTree
## Valen's kit (docs/superpowers/specs/2026-12-03-valen-kit-design.md).
##   godot --headless --path . -s res://tests/test_valen.gd

const P1 := preload("res://tests/test_progression.gd")

var _checks := 0
var _bad := 0
var t: Tuning


func check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_bad += 1
		print("FAIL ", what)


func _init() -> void:
	t = Tuning.load_default()
	_body()
	_holding()
	_wall()
	_charge()
	_wall_order()
	_lure()
	_orion_behind()
	print("valen: %d checks, %d failed" % [_checks, _bad])
	quit(1 if _bad > 0 else 0)


func _body() -> void:
	var t := Tuning.load_default()
	var v := t.spec("valen")
	check(v != null, "he has a spec")
	if v == null:
		return
	check(v.max_hp == 130.0 and v.width == 40.0 and v.height == 88.0, "health and size")
	check(v.max_hp > t.caelen.max_hp and v.run_speed < t.seraphine.run_speed, "the most health and the slowest run")
	check(v.parry_window == 6 and v.attacks.size() == 2, "parry window and two swings")
	var a: Specs.AttackSpec = v.attacks[0]
	var b: Specs.AttackSpec = v.attacks[1]
	check([a.windup, a.active, a.recovery, a.damage, a.reach] == [7, 5, 16, 14.0, 80.0], "first swing")
	check([b.windup, b.active, b.recovery, b.damage, b.reach] == [10, 6, 26, 26.0, 92.0], "second swing")
	check(String(v.special["case"]) == "hold" and int(v.special["frames"]) == 120 and int(v.special["cooldown"]) == 600, "Hold the Line")
	check(Fighter.team_of("valen") == "hero", "he is a hero")
	check(GameScene.route("valen") == GameScene.route("seraphine"), "he plays Seraphine's route")
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/index.json"))
	for c: Dictionary in index.chapters:
		check(not (c.route as Dictionary).has("valen"), "he is not in %s's routes" % c.id)
	for f: Dictionary in index.factions:
		check(String(f.lead) != "valen", "he is not the %s lead in the menus" % f.id)


## Valen (controlled, facing right at x 400) and Orion in an arena; Orion stands `orion_dx` from him.
func _arena(step := 0, orion_dx := -80.0, enemies: Array = []) -> World:
	var w := World.from_level(P1.arena(enemies, true), "valen", t, 1, -1, {}, {"valen": step, "orion": step})
	var me := w.controlled()
	me.pos.x = 400.0
	me.facing = 1.0
	me.on_ground = true
	for f: Fighter in w.fighters:
		if f.kind == "orion":
			f.pos.x = 400.0 + orion_dx
			f.ai_cooldown = 100000
		if f.team == "enemy":
			f.awake = false
			f.ai_cooldown = 100000
	return w


static func _kind(w: World, kind: String) -> Fighter:
	for f: Fighter in w.fighters:
		if f.kind == kind:
			return f
	return null


static func _special(move := 0.0) -> InputFrame:
	return InputFrame.make(move, false, false, false, false, true)


## Starts Hold the Line and steps once more, so he is holding.
func _hold(w: World, facing := 1.0) -> void:
	w.controlled().facing = facing
	w.step(_special())


func _holding() -> void:
	var w := _arena()
	var ev := w.step(_special(-1.0))
	var me := w.controlled()
	check(me.state == Fighter.St.HOLD_LINE, "special on the ground holds the line")
	check(me.facing == -1.0, "facing the way the stick points")
	check(ev.any(func(e: Dictionary) -> bool: return e.case == "heldLine" and e.id == me.id), "and says so")
	check(me.special_cooldown >= 599, "the cooldown runs from the press (%d)" % me.special_cooldown)
	var x := me.pos.x
	var frames := 1
	while w.controlled().state == Fighter.St.HOLD_LINE and frames < 400:
		# He cannot move, turn, jump or swing.
		w.step(InputFrame.make(1.0, frames == 20, true, frames == 30))
		me = w.controlled()
		if me.state == Fighter.St.HOLD_LINE:
			check_quiet(me.pos.x == x and me.facing == -1.0 and me.on_ground, "he stays put, facing the same way")
		frames += 1
	check(absi(frames - 121) <= 1, "it lasts 120 frames (%d)" % frames)
	# On cooldown: nothing.
	for i in 5:
		w.step(InputFrame.neutral())
	var cd := w.controlled().special_cooldown
	w.step(_special())
	check(w.controlled().state != Fighter.St.HOLD_LINE and w.controlled().special_cooldown == cd - 1, "nothing happens on cooldown")
	# In the air: nothing, no cooldown, and nothing on landing either.
	w = _arena()
	w.step(InputFrame.make(0.0, true, true))
	for i in 10:
		w.step(InputFrame.make(0.0, false, true))
	var held := false
	var pressed := 0
	while not w.controlled().on_ground and pressed < 200:
		w.step(_special())
		held = held or w.controlled().state == Fighter.St.HOLD_LINE
		pressed += 1
	check(pressed > 5 and not held and w.controlled().special_cooldown == 0, "a press in the air does nothing and costs nothing")
	for i in 20:
		w.step(InputFrame.neutral())
		held = held or w.controlled().state == Fighter.St.HOLD_LINE
	check(not held, "and is not remembered on landing")
	# A dodge ends it.
	w = _arena()
	_hold(w)
	for i in 10:
		w.step(InputFrame.neutral())
	w.step(InputFrame.make(-1.0, false, false, false, true))
	check(w.controlled().state == Fighter.St.DODGE, "a dodge ends it")
	# Leaving the ground ends it.
	w = _arena()
	_hold(w)
	w.controlled().pos.y += 60.0
	w.controlled().on_ground = false
	w.step(InputFrame.neutral())
	w.step(InputFrame.neutral())
	check(w.controlled().state != Fighter.St.HOLD_LINE, "leaving the ground ends it")


## Only failures count: for checks made every frame.
func check_quiet(ok: bool, what: String) -> void:
	if not ok:
		check(false, what)


## A hit of `attack` on the hero `on` from an enemy at `x`, landing now. Returns the events.
func _strike(w: World, on: Fighter, x: float, y := 0.0) -> Array:
	var s := w.fighter(w.spawn("forgedSoldier", x, y, 1.0 if on.pos.x >= x else -1.0))
	s.awake = true
	s.enter_attack(0)
	var ev: Array = []
	w._land(s.current_attack(), w.index_of(s.id), w.index_of(on.id), on.hurtbox().center(), ev)
	return ev


static func _has(ev: Array, case_name: String) -> bool:
	return ev.any(func(e: Dictionary) -> bool: return e.case == case_name)


func _wall() -> void:
	for side: float in [1.0, -1.0]:
		var s := "facing %s" % ("right" if side > 0.0 else "left")
		# A swing, on him and on Orion behind him.
		for who: String in ["valen", "orion"]:
			var w := _arena(0, -80.0 * side)
			_hold(w, side)
			var me := _kind(w, who)
			var hp := me.hp
			var ev := _strike(w, me, 400.0 + 70.0 * side)
			check(_has(ev, "walled") and _kind(w, who).hp == hp, "%s: a swing at %s from in front is stopped" % [s, who])
			check(w.fighters[-1].state == Fighter.St.ATTACK, "%s: and the attacker is not staggered" % s)
			check(w.controlled().state == Fighter.St.HOLD_LINE, "%s: and the hold goes on" % s)
			ev = _strike(w, me, 400.0 - 150.0 * side)
			check(_has(ev, "hit") and _kind(w, who).hp < hp, "%s: a swing at %s from behind lands" % [s, who])
			if who == "valen":
				check(w.controlled().state != Fighter.St.HOLD_LINE, "%s: and ends the hold" % s)
		# Exactly on the line counts as beyond it; inside it does not.
		var on := _arena(0, -80.0 * side)
		_hold(on, side)
		check(_has(_strike(on, on.controlled(), World.wall_x(on.controlled())), "walled"), "%s: a swing from exactly on the line is stopped" % s)
		check(_has(_strike(on, on.controlled(), 400.0 + 8.0 * side), "hit"), "%s: a swing from inside the line lands" % s)
		# Orion in front of the wall is not covered, nor on another floor.
		var out := _arena(0, 120.0 * side)
		_hold(out, side)
		check(_has(_strike(out, _kind(out, "orion"), 400.0 + 200.0 * side), "hit"), "%s: Orion in front of the wall is not covered" % s)
		var up := _arena(0, -80.0 * side)
		_hold(up, side)
		_kind(up, "orion").pos.y = 200.0
		check(_has(_strike(up, _kind(up, "orion"), 400.0 + 70.0 * side, 200.0), "hit"), "%s: Orion above the wall is not covered" % s)
		# However far behind.
		var far := _arena(0, -80.0 * side)
		_hold(far, side)
		_kind(far, "orion").pos.x = 400.0 - 390.0 * side
		check(_has(_strike(far, _kind(far, "orion"), 400.0 + 70.0 * side), "walled"), "%s: Orion far behind the wall is covered" % s)
		# An explosion.
		for from: float in [60.0, -60.0]:
			var b := _arena(0, -20.0 * side)
			_hold(b, side)
			var d := b.fighter(b.spawn("scrapDrone", 400.0 + from * side, 0.0, -side))
			d.awake = true
			d.enter(Fighter.St.FUSE)
			var hp := b.controlled().hp
			var ev: Array = []
			b._explode(d.id, ev)
			if from > 0.0:
				check(_has(ev, "walled") and not _has(ev, "hit") and b.controlled().hp == hp, "%s: an explosion in front is stopped for both" % s)
			else:
				check(_has(ev, "hit") and b.controlled().hp < hp, "%s: an explosion behind lands" % s)
	# Any number of hits.
	var many := _arena()
	_hold(many)
	var hp := many.controlled().hp
	for i in 10:
		_strike(many, many.controlled(), 470.0)
	check(many.controlled().hp == hp and many.controlled().state == Fighter.St.HOLD_LINE, "ten hits in one hold are all stopped")
	# What is placed under a hero lands, on both.
	for kind: String in ["light", "fire", "snare", "dark"]:
		var r := _arena(0, -60.0)
		_hold(r)
		var st := Strike.make(Box.new(300.0, -4.0, 520.0, 90.0), 1, 4, 5.0)
		st.kind = kind
		r.strikes.append(st)
		var ids := {}
		for i in 4:
			for e: Dictionary in r.step(InputFrame.neutral()):
				if e.case == "hit":
					ids[e.target] = true
		check(ids.size() == 2, "a %s strike under them lands on both (%s)" % [kind, ids.keys()])
	# A flare dazes him out of it.
	var z := _arena()
	_hold(z)
	var ev2: Array = []
	var halo := z.fighter(z.spawn("haloDisciple", 520.0, 0.0, -1.0))
	z._dazzle(halo, 300.0, 60, true, ev2)
	check(_has(ev2, "dazed") and z.controlled().state == Fighter.St.HITSTUN, "a flare dazes him out of the hold")
	# What meets a hit by itself still does: Orion's dodge and invulnerability; but his guard and ward are kept.
	var o := _arena()
	_hold(o)
	_kind(o, "orion").invulnerable = 20
	check(_strike(o, _kind(o, "orion"), 470.0).is_empty(), "an invulnerable Orion is simply not hit")
	o = _arena()
	_hold(o)
	_kind(o, "orion").enter(Fighter.St.GUARD_STANCE, 34)
	check(_has(_strike(o, _kind(o, "orion"), 470.0), "walled") and _kind(o, "orion").state == Fighter.St.GUARD_STANCE, "the wall comes before Orion's guard, which he keeps")
	o = _arena()
	_hold(o)
	_kind(o, "orion").shelter_frames = 100
	_strike(o, _kind(o, "orion"), 470.0)
	check(_kind(o, "orion").shelter_frames == 100, "and before Shelter's ward")


## An enemy that runs at the wall stops at it, and its swing from there is stopped.
func _charge() -> void:
	for side: float in [1.0, -1.0]:
		var s := "facing %s" % ("right" if side > 0.0 else "left")
		var w := _arena(0, -80.0 * side)
		_hold(w, side)
		var id := w.spawn("forgedSoldier", 400.0 + 140.0 * side, 0.0, -side)
		w.fighter(id).awake = true
		var hits := 0
		for i in 60:
			var f := w.fighter(id)
			f.ai_cooldown = 1000
			f.enter(Fighter.St.HITSTUN, 10)
			f.vel.x = -side * 600.0
			for e: Dictionary in w.step(InputFrame.neutral()):
				if e.case == "hit" and w.fighter(e.target).team == "hero":
					hits += 1
		var at := w.fighter(id).pos.x
		check(at == World.wall_x(w.controlled()), "%s: a charge stops exactly at the wall (%s)" % [s, at])
		check(hits == 0 and _has(_strike(w, w.controlled(), at), "walled"), "%s: and its swing from there is stopped" % s)
	# Heroes pass, and so does what flies over the wall.
	var w2 := _arena(0, 120.0)
	_hold(w2)
	var o := _kind(w2, "orion")
	o.pos.x = 300.0
	var before: Array[Fighter] = []
	for f: Fighter in w2.fighters:
		before.append(f.copy())
	var hi := w2.fighter(w2.spawn("sentryCore", 500.0, 200.0, -1.0))
	var lo := w2.fighter(w2.spawn("forgedSoldier", 500.0, 0.0, -1.0))
	before.append(hi.copy())
	before.append(lo.copy())
	hi.pos.x = 300.0
	lo.pos.x = 300.0
	before[w2.index_of(o.id)].pos.x = 520.0
	w2._hold_back(before)
	check(w2.fighter(o.id).pos.x == 300.0, "a hero passes the wall")
	check(hi.pos.x == 300.0, "an enemy above the wall passes")
	check(lo.pos.x == World.wall_x(w2.controlled()), "one at its height does not")
	# A wall that moved (carried by a platform) moves no one.
	lo.pos.x = 430.0
	before.clear()
	for f: Fighter in w2.fighters:
		before.append(f.copy())
	w2.controlled().pos.x += 30.0
	w2._hold_back(before)
	check(lo.pos.x == 430.0, "a wall carried by a platform pushes no one")
	lo.pos.x = 380.0
	w2._hold_back(before)
	check(lo.pos.x == 430.0, "but still lets no one through")


## What comes before the wall and after it, in a real frame.
func _wall_order() -> void:
	# A parry still parries.
	var w := _arena(3)
	_hold(w)
	_kind(w, "orion").enter_attack(0)
	check(_has(_strike(w, _kind(w, "orion"), 470.0), "parried"), "Orion's parry comes before the wall")
	# Orion guarding for Valen (Interpose) does not take a hit the wall stops.
	w = _arena(3, 30.0)
	_hold(w)
	var o := _kind(w, "orion")
	o.interpose_for = w.controlled_id
	o.enter(Fighter.St.GUARD_STANCE, 34)
	o.interpose_for = w.controlled_id
	var s := w.fighter(w.spawn("forgedSoldier", 470.0, 0.0, -1.0))
	s.awake = true
	s.enter_attack(0)
	s.state_frame = s.current_attack().windup + 1
	var ev: Array = []
	w._resolve_hits(ev)
	var on_him := ev.filter(func(e: Dictionary) -> bool: return e.case == "walled" and e.target == w.controlled_id)
	check(on_him.size() == 1, "the wall comes before Interpose (%s)" % [ev.map(func(e: Dictionary) -> String: return e.case)])
	# The Protocol's 900-reach beam, from across the room.
	w = _arena(0, -120.0)
	_hold(w)
	var p := w.fighter(w.spawn("theProtocol", 900.0, 0.0, -1.0))
	p.awake = true
	p.enter_attack(6)
	p.state_frame = p.current_attack().windup + 1
	ev = []
	w._resolve_hits(ev)
	var stopped := ev.filter(func(e: Dictionary) -> bool: return e.case == "walled").size()
	check(stopped == 2 and not _has(ev, "hit"), "a long beam reaches neither of them (%d stopped)" % stopped)
	# An AI-run Valen fetched back to the player is no longer holding.
	w = _arena()
	_hold(w)
	var v := w.controlled()
	w.control(_kind(w, "orion").id)
	w.controlled().pos.x = 1800.0
	var regrouped := false
	for i in 5:
		regrouped = regrouped or _has(w.step(InputFrame.neutral()), "regrouped")
	check(regrouped and w.fighter(v.id).state != Fighter.St.HOLD_LINE, "being regrouped ends it")
	# Carried by a moving platform, still holding.
	w = _arena()
	w.step(InputFrame.neutral())
	w.step(_special())
	var x := w.controlled().pos.x
	w.platform_deltas[w.controlled().ground_index] = Vec2.new(3.0, 0.0)
	w.step(InputFrame.neutral())
	check(w.controlled().pos.x == x + 3.0 and w.controlled().state == Fighter.St.HOLD_LINE, "a moving platform carries him, still holding")
	# Pressed during hit-stop, it starts when the world moves again, and costs nothing until then.
	w = _arena()
	w.hit_stop = 3
	w.step(_special())
	check(w.controlled().special_cooldown == 0 and w.controlled().state != Fighter.St.HOLD_LINE, "nothing is spent during hit-stop")
	for i in 4:
		w.step(InputFrame.neutral())
	check(w.controlled().state == Fighter.St.HOLD_LINE, "and it starts right after")


## Which way an enemy of `kind` at `x` heads: toward Valen at 400 or Orion at `orion_x`. Both are on its one side or
## the other, so the sign tells.
func _heads_for(kind: String, x: float, orion_x: float, holding: bool, y := 0.0) -> String:
	var w := _arena()
	_kind(w, "orion").pos.x = orion_x
	if holding:
		w.controlled().enter(Fighter.St.HOLD_LINE, 120)
	var e := w.fighter(w.spawn(kind, x, y, 1.0))
	e.awake = true
	var foes: Array[Fighter] = [w.controlled(), _kind(w, "orion")]
	var target := Brains._nearest(foes, e)
	return target.kind


func _lure() -> void:
	for kind: String in ["forgedSoldier", "scrapDrone", "theProtocol", "mason"]:
		check(_heads_for(kind, 600.0, 640.0, false) == "orion", "%s goes for the nearer Orion" % kind)
		check(_heads_for(kind, 600.0, 640.0, true) == "valen", "%s turns on a holding Valen" % kind)
	check(_heads_for("forgedSoldier", 719.0, 740.0, true) == "valen", "up to 320 away")
	check(_heads_for("forgedSoldier", 722.0, 740.0, true) == "orion", "and no further")
	check(_heads_for("forgedSoldier", 600.0, 640.0, true, 119.0) == "valen", "up to 120 above")
	check(_heads_for("forgedSoldier", 600.0, 640.0, true, 122.0) == "orion", "and no higher")
	# A real fight: the soldier between them walks to Valen while he holds, and back to Orion after.
	var w := _arena()
	var id := w.spawn("forgedSoldier", 620.0, 0.0, 1.0)
	w.fighter(id).awake = true
	_hold(w)
	for i in 30:
		w.fighter(id).ai_cooldown = 1000
		_kind(w, "orion").pos.x = 720.0
		w.step(InputFrame.neutral())
	check(w.fighter(id).pos.x < 615.0, "a soldier walks to him (%.0f)" % w.fighter(id).pos.x)
	w.controlled().enter(Fighter.St.IDLE)
	var at := w.fighter(id).pos.x
	for i in 30:
		w.fighter(id).ai_cooldown = 1000
		_kind(w, "orion").pos.x = at + 100.0
		w.step(InputFrame.neutral())
	check(w.fighter(id).pos.x > at, "and back to the nearer Orion when it ends")
	# A swing already started is not turned.
	w = _arena()
	id = w.spawn("forgedSoldier", 620.0, 0.0, 1.0)
	w.fighter(id).awake = true
	w.fighter(id).enter_attack(0)
	_hold(w)
	for i in 5:
		w.step(InputFrame.neutral())
	check(w.fighter(id).facing == 1.0 and w.fighter(id).state == Fighter.St.ATTACK, "a swing already started is not turned")
	# A lob lands under him, not under the nearer Orion.
	for holding: bool in [false, true]:
		w = _arena()
		_kind(w, "orion").pos.x = 600.0
		if holding:
			w.controlled().enter(Fighter.St.HOLD_LINE, 120)
		var g := w.fighter(w.spawn("lanternGunner", 680.0, 0.0, -1.0))
		w._lobbed(g.spec.attacks[0].effect["_0"], g, [])
		var x := w.strikes[0].box.center().x
		check(x == (400.0 if holding else 600.0), "a lob lands under %s (%.0f)" % ["Valen while he holds" if holding else "the nearer hero", x])


## An AI Orion falls in behind a holding Valen.
func _orion_behind() -> void:
	for side: float in [1.0, -1.0]:
		var s := "facing %s" % ("right" if side > 0.0 else "left")
		var w := _arena(3, 60.0 * side)
		var id := w.spawn("forgedSoldier", 400.0 + 160.0 * side, 0.0, -side)
		w.fighter(id).awake = true
		_hold(w, side)
		for i in 60:
			w.fighter(id).ai_cooldown = 1000
			w.step(InputFrame.neutral())
		var o := _kind(w, "orion")
		check(absf(o.pos.x - (400.0 - 60.0 * side)) <= 12.0, "%s: Orion steps about 60 behind him (%.0f)" % [s, o.pos.x])
		check(o.facing == side, "%s: and faces the same way" % s)
		# The soldier's swings come while they wait: he stays, and nobody is hurt.
		var events: Array = []
		for i in 40:
			if i == 5:
				w.fighter(id).pos.x = 400.0 + 70.0 * side
				w.fighter(id).facing = -side
				w.fighter(id).enter_attack(0)
			events.append_array(w.step(InputFrame.neutral()))
		check(_has(events, "walled") and not _has(events, "dodged") and not _has(events, "guarded") and not _has(events, "hit"),
			"%s: and neither dodges, Interposes nor is hurt" % s)
		w.controlled().enter(Fighter.St.IDLE)
		_kind(w, "orion").ai_cooldown = 0
		var swung := false
		for i in 200:
			for e: Dictionary in w.step(InputFrame.neutral()):
				swung = swung or (e.case == "swing" and e.id == _kind(w, "orion").id)
		check(swung, "%s: he fights again when the hold ends" % s)
	# He finishes a swing already started.
	var w2 := _arena(0, 60.0)
	_hold(w2)
	_kind(w2, "orion").enter_attack(0)
	w2.step(InputFrame.neutral())
	check(_kind(w2, "orion").state == Fighter.St.ATTACK, "he finishes the swing he had started")
	# Out of reach, on another floor, or with Valen down, he does as he always did.
	for c: Array in [["too far", -330.0, 0.0, true], ["on another floor", 60.0, 200.0, true], ["with Valen dead", 60.0, 0.0, false]]:
		var here := Fighter.make(90, "orion", "hero", t.orion, Vec2.new(400.0 + c[1], c[2]), 1.0)
		var v := Fighter.make(91, "valen", "hero", t.valen, Vec2.new(400.0, 0.0), 1.0)
		v.enter(Fighter.St.HOLD_LINE, 120)
		var foe := Fighter.make(92, "dummy", "enemy", t.dummy, Vec2.new(400.0 + c[1] - 86.0 if c[1] < 0.0 else 400.0 + c[1] + 130.0, c[2]), -1.0)
		var foes: Array[Fighter] = [foe]
		var allies: Array[Fighter] = [here]
		if c[3]:
			allies.append(v)
		var inp := Brains.partner(here, foes, allies, t, SeededRandom.new(1))
		check(inp.move_x * (foe.pos.x - here.pos.x) > 0.0, "%s, he goes for the enemy" % c[0])
	# A threat from behind is still his to dodge or guard.
	var acted := false
	for seed in 30:
		var o := Fighter.make(90, "orion", "hero", t.orion, Vec2.new(340.0, 0.0), 1.0)
		var v := Fighter.make(91, "valen", "hero", t.valen, Vec2.new(400.0, 0.0), 1.0)
		v.enter(Fighter.St.HOLD_LINE, 120)
		var foe := Fighter.make(92, "forgedSoldier", "enemy", t.forged_soldier, Vec2.new(270.0, 0.0), 1.0)
		foe.enter_attack(0)
		foe.state_frame = foe.current_attack().windup - 3
		var foes: Array[Fighter] = [foe]
		var allies: Array[Fighter] = [o, v]
		var inp := Brains.partner(o, foes, allies, t, SeededRandom.new(seed))
		acted = acted or inp.dodge or inp.special
	check(acted, "he still answers a swing from behind")
