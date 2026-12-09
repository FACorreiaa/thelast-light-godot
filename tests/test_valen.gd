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
	_track()
	_shoulder()
	_advance()
	_answering_light()
	_wants()
	_holding_bot()
	_ai_valen()
	_review()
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
	# His story (DEC-026): his own opening, then Seraphine's levels; no longer a preview.
	var mine := GameScene.route("valen")
	check(mine[0] == "breach", "he opens at the Breach")
	check(mine.slice(1) == GameScene.route("seraphine").slice(1), "then plays the Dawnfaith route")
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/index.json"))
	for c: Dictionary in index.chapters:
		check((c.route as Dictionary).has("valen"), "he has a route in %s" % c.id)
	check(index.factions.any(func(f: Dictionary) -> bool: return f.id == "dawnfaith" and f.lead == "valen" and f.opening == "breach"),
		"he is a Dawnfaith lead, opening at the Breach")
	check(not GameScene.PREVIEW_LEADS.has("valen"), "he is no longer a preview lead")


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


func _track() -> void:
	var p := Progression.load_default()
	var got: Array = p.abilities("valen").map(func(a: Dictionary) -> Array: return [int(a.step), a.id, a.name, a.card])
	check(got == [
		[1, "shoulder", "Shoulder Through", "Dodge into an enemy to knock it off its feet."],
		[2, "advance", "Hold the Line: Advance", "Walk forward while you hold the line."],
		[3, "answering_light", "Answering Light", "Attack while holding to throw the wall forward."]], "his track: %s" % [got])


## Valen dodges right through a `kind` standing 60 ahead. Returns [shoulders, the enemy, its pos before, world].
func _dodge_into(step: int, kind: String, spec: Specs.FighterSpec = null, dx := 60.0) -> Array:
	var w := _arena(step, -200.0)
	var id := w.spawn(kind, 400.0 + dx, 0.0, -1.0, spec)
	w.fighter(id).awake = true
	w.fighter(id).ai_cooldown = 100000
	var n := 0
	var longest := 0
	for i in 16:
		for e: Dictionary in w.step(InputFrame.make(1.0 if i == 0 else 0.0, false, false, false, i == 0)):
			if e.case == "shouldered":
				n += 1
		if w.fighter(id).state == Fighter.St.STAGGERED:
			longest = maxi(longest, w.fighter(id).state_duration)
	return [n, w.fighter(id), longest, w]


func _shoulder() -> void:
	for kind: String in ["forgedSoldier", "ratborn", "solarGuard", "zealot"]:
		var r := _dodge_into(1, kind)
		check(r[0] == 1 and r[2] == 40, "%s is knocked off its feet, once, for 40 frames (%d, %d)" % [kind, r[0], r[2]])
		check((r[1] as Fighter).pos.x > 462.0, "%s is pushed the way he went (%.0f)" % [kind, (r[1] as Fighter).pos.x])
		var r0 := _dodge_into(0, kind)
		check(r0[0] == 0 and r0[2] == 0, "%s is not, at step 0" % kind)
	for kind: String in ["lineWarden", "mason", "heart", "theProtocol"]:
		var r := _dodge_into(1, kind)
		check(r[0] == 0 and r[2] == 0, "%s, a boss, shrugs it off" % kind)
	for field: String in ["armored", "rooted"]:
		var spec: Specs.FighterSpec = Tuning.load_default().forged_soldier
		spec.set(field, true)
		check(_dodge_into(1, "forgedSoldier", spec)[0] == 0, "an %s enemy shrugs it off" % field)
	# Only the safe frames count: one reached after them is left alone.
	check(_dodge_into(1, "forgedSoldier", null, 138.0)[0] == 0, "not once the safe frames are over")
	# Each dodge starts over.
	var r := _dodge_into(1, "forgedSoldier")
	var w1: World = r[3]
	var foe: Fighter = r[1]
	for i in 60:
		foe.ai_cooldown = 100000
		w1.step(InputFrame.neutral())
	foe.pos.x = w1.controlled().pos.x + 60.0
	var again := 0
	for i in 16:
		again += w1.step(InputFrame.make(1.0 if i == 0 else 0.0, false, false, false, i == 0)).filter(
			func(e: Dictionary) -> bool: return e.case == "shouldered").size()
	check(again == 1, "the next dodge knocks it again (%d)" % again)
	# Two in the way are both knocked.
	var w := _arena(1, -200.0)
	for x: float in [440.0, 455.0]:
		var f := w.fighter(w.spawn("ratborn", x, 0.0, -1.0))
		f.awake = true
		f.ai_cooldown = 100000
	var ids := {}
	for i in 16:
		for e: Dictionary in w.step(InputFrame.make(1.0 if i == 0 else 0.0, false, false, false, i == 0)):
			if e.case == "shouldered":
				ids[e.target] = int(ids.get(e.target, 0)) + 1
	check(ids.size() == 2 and ids.values() == [1, 1], "two in the way are knocked once each (%s)" % [ids])


## Holds right for `frames` with the stick at `stick`; returns how far he went.
func _walk(w: World, stick: float, frames := 60) -> float:
	_hold(w)
	var x := w.controlled().pos.x
	for i in frames:
		w.step(InputFrame.make(stick))
		check_quiet(w.controlled().state == Fighter.St.HOLD_LINE and w.controlled().facing == 1.0, "he keeps holding, facing front")
	return w.controlled().pos.x - x


func _advance() -> void:
	check(absf(_walk(_arena(2), 1.0) - 90.0) < 1.0, "with Advance he walks forward at 90")
	check(_walk(_arena(1), 1.0) == 0.0, "without it he does not move")
	check(_walk(_arena(2), -1.0) == 0.0, "he never backs up")
	check(_walk(_arena(2), 0.0) == 0.0, "and stands when the stick is let go")
	# A ledge.
	var d: Dictionary = {"name": "Ledge", "width": 2000.0, "start": {"x": 400.0, "y": 0.0}, "platforms": [P1._plat(-200, 450, 0)],
		"hazards": [], "levers": [], "plates": [], "gates": [], "checkpoints": [], "pickups": [], "enemies": [],
		"partner": null, "boss": null, "twin": null, "scenes": [], "exitX": 1900.0, "killY": -260.0}
	var w := World.from_level(Level.from_data(d), "valen", t, 1, -1, {}, {"valen": 2})
	w.step(InputFrame.neutral())
	w.controlled().facing = 1.0
	_walk(w, 1.0, 100)
	check(w.controlled().on_ground and w.controlled().pos.x <= 450.0, "he stops at a ledge (%.0f)" % w.controlled().pos.x)
	# Eclipse ground that is about to go.
	for left: int in [10, 200]:
		w = World.from_level(P1.bridge(480), "valen", t, 1, -1, {}, {"valen": 2})
		while not (w.eclipse_swap_in() == left and w.eclipse_solid(w.platforms[1])):
			w.frame += 1
		w.step(InputFrame.neutral())
		w.controlled().pos.x = 570.0
		w.controlled().facing = 1.0
		_hold(w)
		for i in 8:
			w.step(InputFrame.make(1.0))
		var gone := w.controlled().pos.x - 570.0
		check(gone < 6.0 if left == 10 else gone > 10.0, "with %d frames left he %s the bridge (%.1f)" % [left, "does not step onto" if left == 10 else "walks onto", gone])
	# An enemy on the line: he stops, it is not pushed.
	w = _arena(2)
	var id := w.spawn("dummy", 440.0, 0.0, -1.0)
	_walk(w, 1.0)
	var at := w.fighter(id).pos.x
	check(at == 440.0 and World.wall_x(w.controlled()) <= at and World.wall_x(w.controlled()) > at - 4.0,
		"he stops at an enemy instead of pushing it (wall %.1f, it %.1f)" % [World.wall_x(w.controlled()), at])
	# One flying over the wall does not stop him.
	w = _arena(2)
	w.spawn("sentryCore", 430.0, 300.0, -1.0)
	w.fighters[-1].awake = false
	check(absf(_walk(w, 1.0) - 90.0) < 1.0, "one above the wall does not stop him")


## He attacks 10 frames into a hold with `kind` at `dx`. Returns [world, its id, events].
func _answer(step: int, kind: String, dx: float, spec: Specs.FighterSpec = null, stick := 0.0) -> Array:
	var w := _arena(step, -200.0)
	var id := w.spawn(kind, 400.0 + dx, 0.0, -1.0 if dx > 0.0 else 1.0, spec)
	w.fighter(id).ai_cooldown = 100000
	w.fighter(id).awake = false
	_hold(w)
	var ev: Array = []
	for i in 40:
		ev.append_array(w.step(InputFrame.make(stick if i == 10 else 0.0, false, false, i == 10)))
	return [w, id, ev]


func _answering_light() -> void:
	var slot := Progression.load_default().slot("valen", "answering_light")
	check(slot != null and slot.reach == 200.0 and slot.damage == 24.0 and slot.hitstun == 45 and not slot.both_sides, "the slot's numbers")
	if slot == null:
		return
	var r := _answer(3, "dummy", 180.0)
	var swings: Array = (r[2] as Array).filter(func(e: Dictionary) -> bool: return e.case == "swing" and e.id == r[0].controlled_id)
	check(swings.size() == 1 and swings[0].get("slot", "") == "answering_light", "attack while holding throws the wall (%s)" % [swings])
	var hits: Array = (r[2] as Array).filter(func(e: Dictionary) -> bool: return e.case == "hit" and e.target == r[1])
	check(hits.size() == 1 and hits[0].damage == 24.0, "and hits for 24 (%s)" % [hits])
	check(r[0].controlled().state != Fighter.St.HOLD_LINE, "and ends the hold")
	check(not _has(_answer(3, "dummy", 320.0)[2], "hit"), "not beyond its reach")
	check(not _has(_answer(3, "dummy", -100.0)[2], "hit"), "nor behind him")
	var turned := _answer(3, "dummy", 180.0, null, -1.0)
	check(turned[0].controlled().facing == 1.0 and _has(turned[2], "hit"), "the stick does not turn it")
	for step in [0, 1, 2]:
		var low := _answer(step, "dummy", 180.0)
		check(not _has(low[2], "swing") and low[0].controlled().state == Fighter.St.HOLD_LINE, "at step %d an attack press does nothing" % step)
	# An attack pressed just before the hold is not an answer: only a press while holding throws the wall.
	var early := _arena(3)
	early.controlled().attack_buffer = 6
	_hold(early)
	var threw := false
	for i in 20:
		threw = threw or early.step(InputFrame.neutral()).any(func(e: Dictionary) -> bool: return e.case == "swing" and e.id == early.controlled_id)
	check(not threw and early.controlled().state == Fighter.St.HOLD_LINE, "a press from before the hold does not throw the wall")
	# Shields and armor stop it like any swing.
	var guard := Tuning.load_default().forged_soldier
	var sh := _answer(3, "forgedSoldier", 120.0, guard)
	check(_has(sh[2], "blocked") and not _has(sh[2], "hit"), "a shield stops it")
	var plated: Specs.FighterSpec = Tuning.load_default().ratborn
	plated.armored = true
	var ar := _answer(3, "ratborn", 120.0, plated)
	check(_has(ar[2], "blocked") and not _has(ar[2], "hit"), "armor stops it")
	# A ward (a Dogma Frame's) as well.
	var w := _arena(3, -200.0)
	var id := w.spawn("ratborn", 520.0, 0.0, -1.0)
	var frame := w.spawn("dogmaFrame", 700.0, 0.0, -1.0)
	for k: int in [id, frame]:
		w.fighter(k).ai_cooldown = 100000
		w.fighter(k).awake = k == frame
	check(w.is_warded(id), "(it is warded)")
	_hold(w)
	var ev: Array = []
	for i in 30:
		ev.append_array(w.step(InputFrame.make(0.0, false, false, i == 5)))
	check(_has(ev, "blocked") and w.fighter(id).hp == w.fighter(id).spec.max_hp, "a ward stops it")


## A soldier at `x` whose swing lands in `lands_in` frames.
func _swinging(w: World, x: float, facing: float, lands_in := 8) -> Fighter:
	var s := w.fighter(w.spawn("forgedSoldier", x, 0.0, facing))
	s.awake = true
	s.ai_cooldown = 100000
	s.enter_attack(0)
	s.state_frame = s.current_attack().windup - lands_in
	return s


func _idle(w: World, x: float) -> Fighter:
	var s := w.fighter(w.spawn("ratborn", x, 0.0, 1.0 if x < 400.0 else -1.0))
	s.awake = true
	s.ai_cooldown = 100000
	return s


func _wants() -> void:
	for side: float in [1.0, -1.0]:
		var s := "right" if side > 0.0 else "left"
		# Whichever way he faces: the hold starts the way the stick points.
		for facing: float in [1.0, -1.0]:
			var w := _arena(0, -80.0 * side)
			w.controlled().facing = facing
			_swinging(w, 400.0 + 80.0 * side, -side)
			check(w.hold_wanted(w.controlled()) == side, "he wants to hold %s against a swing from there" % s)
		var w2 := _arena(0, -80.0 * side)
		check(w2.hold_wanted(w2.controlled()) == 0.0, "%s: not with nobody there" % s)
		_idle(w2, 400.0 + 90.0 * side)
		check(w2.hold_wanted(w2.controlled()) == 0.0, "%s: not for one idle enemy" % s)
		_idle(w2, 400.0 + 130.0 * side)
		check(w2.hold_wanted(w2.controlled()) == side, "%s: but for two close in front" % s)
		_idle(w2, 400.0 - 70.0 * side)
		check(w2.hold_wanted(w2.controlled()) == 0.0, "%s: not with one close behind as well" % s)
		var far := _arena(0, -80.0 * side)
		_swinging(far, 400.0 + 300.0 * side, -side)
		check(far.hold_wanted(far.controlled()) == 0.0, "%s: not for a swing that cannot reach" % s)
		var early := _arena(0, -80.0 * side)
		_swinging(early, 400.0 + 80.0 * side, -side, 24)
		check(early.hold_wanted(early.controlled()) == 0.0, "%s: not long before it lands" % s)
		var out := _arena(0, 140.0 * side)
		_swinging(out, 400.0 + 220.0 * side, -side)
		check(out.hold_wanted(out.controlled()) == 0.0, "%s: not for Orion in front of him" % s)
	var w := _arena()
	_swinging(w, 480.0, -1.0)
	w.controlled().special_cooldown = 5
	check(w.hold_wanted(w.controlled()) == 0.0, "not on cooldown")
	w.controlled().special_cooldown = 0
	w.controlled().on_ground = false
	check(w.hold_wanted(w.controlled()) == 0.0, "nor in the air")
	w.controlled().on_ground = true
	w.strikes.append(Strike.make(Box.new(360.0, -4.0, 440.0, 90.0), 30, 10, 5.0))
	check(w.hold_wanted(w.controlled()) == 0.0, "nor under a strike already marked")
	check(_kind(w, "orion") != null and w.hold_wanted(_kind(w, "orion")) == 0.0, "nor anyone else")
	for left: int in [60, 230]:
		w = World.from_level(P1.bridge(480), "valen", t, 1)
		while not (w.eclipse_swap_in() == left and w.eclipse_solid(w.platforms[1])):
			w.frame += 1
		w.step(InputFrame.neutral())
		w.controlled().pos.x = 750.0
		_swinging(w, 830.0, -1.0)
		check((w.hold_wanted(w.controlled()) == 0.0) == (left == 60), "on eclipse ground with %d frames left: %s" % [left, w.hold_wanted(w.controlled())])


func _holding_bot() -> void:
	# The autopilot starts it, the right way round.
	var w := _arena()
	w.controlled().facing = -1.0
	_swinging(w, 480.0, -1.0)
	var pilot := Autopilot.new(true)
	var ev: Array = []
	for i in 12:
		ev.append_array(w.step(pilot.input_for(w)))
	check(_has(ev, "heldLine") and _has(ev, "walled") and w.controlled().facing == 1.0, "the autopilot holds toward the swing, and it is stopped")
	# And dodges out from under a strike, and from a swing behind him; not from one in front.
	w = _arena()
	_hold(w)
	w.strikes.append(Strike.make(Box.new(350.0, -4.0, 450.0, 90.0), 12, 10, 5.0))
	check(w.holding_input(w.controlled()).dodge, "he dodges out from under a strike about to land")
	w = _arena()
	_hold(w)
	w.strikes.append(Strike.make(Box.new(350.0, -4.0, 450.0, 90.0), 50, 10, 5.0))
	check(not w.holding_input(w.controlled()).dodge, "but not long before")
	w = _arena()
	_hold(w)
	_swinging(w, 330.0, 1.0, 5)
	check(w.holding_input(w.controlled()).dodge, "he dodges a swing from behind")
	w = _arena()
	_hold(w)
	_swinging(w, 480.0, -1.0, 5)
	check(not w.holding_input(w.controlled()).dodge, "and leaves one in front to the wall")
	# Answering Light: two in reach, or a boss; only with the step.
	for c: Array in [[3, ["ratborn", "ratborn"], true], [3, ["ratborn"], false], [3, ["lineWarden"], true], [2, ["ratborn", "ratborn"], false]]:
		w = _arena(c[0])
		_hold(w)
		var x := 480.0
		for k: String in c[1]:
			var e := w.fighter(w.spawn(k, x, 0.0, 1.0))
			e.awake = true
			e.ai_cooldown = 100000
			x += 60.0
		w.controlled().state_frame = 60
		check(w.holding_input(w.controlled()).attack == c[2], "step %d, %s: throws the wall %s" % c)
	# Advance: forward while nobody is near.
	w = _arena(2)
	_hold(w)
	check(w.holding_input(w.controlled()).move_x == 1.0, "with Advance he walks on")


## The player has switched to Orion: the AI holds by the same rule, at step 0 too.
func _ai_valen() -> void:
	for step in [0, 3]:
		var w := _arena(step, -80.0)
		var v := w.controlled_id
		w.control(_kind(w, "orion").id)
		_swinging(w, 480.0, -1.0)
		var ev: Array = []
		for i in 30:
			ev.append_array(w.step(InputFrame.neutral()))
		check(_has(ev, "heldLine") and _has(ev, "walled"), "step %d: an AI-run Valen holds against the swing" % step)
		check(not ev.any(func(e: Dictionary) -> bool: return e.case == "dodged" and e.id == v), "step %d: and does not dodge out of it" % step)


## A floor with `extra` platforms and `hazards`, Orion beside Valen.
func _room(extra: Array, hazards: Array, step := 2) -> World:
	var plats: Array = [P1._plat(-200, 2200, 0)]
	plats.append_array(extra)
	var d := {"name": "Review room", "width": 2000.0, "start": {"x": 400.0, "y": 0.0}, "platforms": plats,
		"hazards": hazards, "levers": [], "plates": [], "gates": [], "checkpoints": [], "pickups": [], "enemies": [],
		"partner": {"kind": "orion", "pos": {"x": 320.0, "y": 0.0}}, "boss": null, "twin": null, "scenes": [],
		"exitX": 1900.0, "killY": -260.0}
	var w := World.from_level(Level.from_data(d), "valen", t, 1, -1, {}, {"valen": step, "orion": step})
	w.step(InputFrame.neutral())
	var me := w.controlled()
	me.pos.x = 400.0
	me.facing = 1.0
	me.enter(Fighter.St.IDLE)
	me.hp = me.spec.max_hp
	me.invulnerable = 0
	me.vel.x = 0.0
	w.hit_stop = 0
	return w


static func _hazard(x0: float, x1: float, phase: int) -> Dictionary:
	return {"box": {"minX": x0, "minY": 0.0, "maxX": x1, "maxY": 150.0}, "damage": 12.0, "period": 400, "onFrames": 200,
		"phase": phase, "warning": 30}


## Findings of the branch review (2026-12-09).
func _review() -> void:
	# 1. A dodge pressed with the hold does not end it.
	var w := _arena()
	w.step(InputFrame.make(1.0, false, false, false, true, true))
	for i in 20:
		w.step(InputFrame.neutral())
	check(w.controlled().state == Fighter.St.HOLD_LINE, "a dodge pressed with the hold does not end it (%s)" % Fighter.STATE_NAMES[w.controlled().state])
	w = _arena()
	w.controlled().dodge_cooldown = 5
	w.step(InputFrame.make(0.0, false, false, false, true))
	w.step(_special())
	for i in 20:
		w.step(InputFrame.neutral())
	check(w.controlled().state == Fighter.St.HOLD_LINE, "nor one pressed just before it")

	# 2. Orion not covered by the wall still answers a swing at himself.
	for c: Array in [["in front of the wall", 150.0, 0.0], ["below it", 0.0, -100.0]]:
		var answered := 0
		for seed in 30:
			var o := Fighter.make(90, "orion", "hero", t.orion, Vec2.new(400.0 + c[1], c[2]), 1.0)
			var v := Fighter.make(91, "valen", "hero", t.valen, Vec2.new(400.0, 0.0), 1.0)
			v.enter(Fighter.St.HOLD_LINE, 120)
			var foe := Fighter.make(92, "zealot", "enemy", t.zealot, Vec2.new(400.0 + c[1] + 70.0, c[2]), -1.0)
			foe.awake = true
			foe.enter_attack(0)
			foe.state_frame = foe.current_attack().windup - 4
			var foes: Array[Fighter] = [foe]
			var allies: Array[Fighter] = [o, v]
			var inp := Brains.partner(o, foes, allies, t, SeededRandom.new(seed))
			if inp.dodge or inp.special:
				answered += 1
		check(answered > 0, "Orion %s still answers a swing at him (%d of 30)" % [c[0], answered])

	# 3. An AI Orion does not Interpose while Valen holds; he does when Valen does not.
	for holding: bool in [false, true]:
		var o := Fighter.make(90, "orion", "hero", t.orion, Vec2.new(250.0, 0.0), 1.0)
		o.step = 3
		var v := Fighter.make(91, "valen", "hero", t.valen, Vec2.new(400.0, 0.0), 1.0)
		if holding:
			v.enter(Fighter.St.HOLD_LINE, 120)
		var foe := Fighter.make(92, "forgedSoldier", "enemy", t.forged_soldier, Vec2.new(330.0, 0.0), 1.0)
		foe.awake = true
		foe.enter_attack(0)
		foe.state_frame = foe.current_attack().windup - (o.spec.dodge.duration + 6)
		var foes: Array[Fighter] = [foe]
		var allies: Array[Fighter] = [o, v]
		var inp := Brains.partner(o, foes, allies, t, SeededRandom.new(1))
		check(inp.dodge == not holding, "Orion %s Interpose while Valen %s" % ["does not" if holding else "does", "holds" if holding else "does not hold"])

	# 4. The bots do not hold in or beside a live hazard, nor walk into one.
	for c: Array in [["in", 390.0, 0], ["about to come on under him", 390.0, 300], ["clear of it", 700.0, 0]]:
		w = _room([], [_hazard(c[1], c[1] + 32.0, c[2])])
		_swinging(w, 480.0, -1.0)
		var safe: bool = c[0] == "clear of it"
		check((w.hold_wanted(w.controlled()) != 0.0) == safe, "%s a hazard he %s" % [c[0], "holds" if safe else "does not hold"])
	w = _room([], [_hazard(450.0, 482.0, 0)])
	_hold(w)
	check(w.holding_input(w.controlled()).move_x == 0.0, "with Advance he does not walk into a live hazard")
	w = _room([], [_hazard(450.0, 482.0, 200)])
	_hold(w)
	check(w.holding_input(w.controlled()).move_x == 1.0, "but walks on while it stays off")

	# 5. The bots do not Advance onto eclipse ground that goes before the hold ends.
	for left: int in [100, 200]:
		w = World.from_level(P1.bridge(480), "valen", t, 1, -1, {}, {"valen": 2})
		while not (w.eclipse_swap_in() == left and w.eclipse_solid(w.platforms[1])):
			w.frame += 1
		w.step(InputFrame.neutral())
		w.controlled().pos.x = 570.0
		_hold(w)
		for i in 30:
			w.step(w.holding_input(w.controlled()))
		var x := w.controlled().pos.x
		check((x < 582.0) == (left == 100), "with %d frames of bridge left the bot %s onto it (%.1f)" % [left, "does not walk" if left == 100 else "walks", x])

	# 6. Shoulder Through does not cut a longer stagger short.
	var r := _dodge_into(1, "forgedSoldier")
	w = _arena(1, -200.0)
	var id := w.spawn("forgedSoldier", 460.0, 0.0, -1.0)
	w.fighter(id).awake = true
	w.fighter(id).ai_cooldown = 100000
	w.fighter(id).enter(Fighter.St.STAGGERED, 80)
	for i in 6:
		w.step(InputFrame.make(1.0 if i == 0 else 0.0, false, false, false, i == 0))
	var f := w.fighter(id)
	check(f.state == Fighter.St.STAGGERED and f.state_duration - f.state_frame >= 70, "a longer stagger is kept (%d left)" % (f.state_duration - f.state_frame))
	check(r[2] == 40, "(a fresh one is still 40)")

	# 7. A lit drone still goes off.
	w = _arena(1, -200.0)
	id = w.spawn("scrapDrone", 460.0, 0.0, -1.0)
	w.fighter(id).awake = true
	w.fighter(id).enter(Fighter.St.FUSE)
	w.fighter(id).state_frame = 0
	var ev: Array = []
	for i in 6:
		ev.append_array(w.step(InputFrame.make(1.0 if i == 0 else 0.0, false, false, false, i == 0)))
	check(not _has(ev, "shouldered") and (w.fighter(id) == null or w.fighter(id).state != Fighter.St.STAGGERED), "a lit drone is not knocked down")

	# 8. Enemies behind solid rock, and the training dummy, are no reason to hold.
	w = _room([{"box": {"minX": 440.0, "minY": 0.0, "maxX": 460.0, "maxY": 220.0}, "oneWay": false,
		"travel": {"x": 0.0, "y": 0.0}, "period": 0}], [])
	for x: float in [500.0, 540.0]:
		_idle(w, x)
	check(w.hold_wanted(w.controlled()) == 0.0, "not for two enemies behind rock")
	w = _room([{"box": {"minX": 440.0, "minY": 0.0, "maxX": 460.0, "maxY": 220.0}, "oneWay": false,
		"travel": {"x": 0.0, "y": 0.0}, "period": 0}], [])
	_swinging(w, 480.0, -1.0)
	check(w.hold_wanted(w.controlled()) == 1.0, "but for a swing through it, which rock does not stop")
	w = _arena()
	for x: float in [470.0, 520.0]:
		var d := w.fighter(w.spawn("dummy", x, 0.0, -1.0))
		d.awake = true
	check(w.hold_wanted(w.controlled()) == 0.0, "nor for training dummies")

	# The wall shields heroes only: an enemy at his back is hit by Orion striking from beyond it.
	w = _arena(0, 80.0)
	_hold(w)
	var o := _kind(w, "orion")
	o.facing = -1.0
	var rat := w.fighter(w.spawn("ratborn", 370.0, 0.0, 1.0))
	o.enter_attack(0)
	var hits: Array = []
	w._land(o.current_attack(), w.index_of(o.id), w.index_of(rat.id), rat.hurtbox().center(), hits)
	check(not _has(hits, "walled") and _has(hits, "hit"), "the wall never shields an enemy (%s)" % [hits.map(func(e: Dictionary) -> String: return e.case)])

	# 9. The level's own hazards hurt him while he holds.
	w = _room([], [_hazard(390.0, 422.0, 0)])
	var hp := w.controlled().hp
	_hold(w)
	for i in 3:
		w.step(InputFrame.neutral())
	check(w.controlled().hp < hp, "a live hazard hurts him while he holds")
