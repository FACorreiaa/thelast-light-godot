extends SceneTree
## Xaj's kit (docs/superpowers/specs/2026-12-16-xaj-kit-design.md).
##   godot --headless --path . -s res://tests/test_xaj.gd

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
	_snatch()
	_missed()
	_reach()
	_held()
	_track()
	_closing_cut()
	_short_change()
	_double_cross()
	_wants()
	_bots()
	_review_fixes()
	_front_gate()
	print("xaj: %d checks, %d failed" % [_checks, _bad])
	quit(1 if _bad > 0 else 0)


func _body() -> void:
	var e := t.spec("xaj")
	check(e != null, "he has a spec")
	if e == null:
		return
	check(e.max_hp == 80.0 and e.width == 34.0 and e.height == 82.0, "health and size")
	check(e.run_speed == 290.0 and e.jump_speed == 680.0, "run and jump")
	check([e.dodge.duration, e.dodge.speed, e.dodge.invulnerable.lower, e.dodge.invulnerable.upper,
		e.dodge.cooldown] == [14, 600.0, 1, 9, 22], "dodge")
	check(e.parry_window == 6 and e.attacks.size() == 2, "parry window and two cuts")
	var a: Specs.AttackSpec = e.attacks[0]
	var b: Specs.AttackSpec = e.attacks[1]
	check([a.windup, a.active, a.recovery, a.damage, a.reach, a.lunge] == [2, 3, 8, 8.0, 42.0, 40.0], "the first cut")
	check([b.windup, b.active, b.recovery, b.damage, b.reach, b.lunge] == [3, 3, 12, 12.0, 48.0, 50.0], "the second cut")
	var sp := e.special
	check(String(sp.get("case", "")) == "snatch" and int(sp.get("cooldown", 0)) == 480 and int(sp.get("missCooldown", 0)) == 150
		and int(sp.get("reachFrames", 0)) == 18 and float(sp.get("range", 0)) == 64.0 and int(sp.get("heldFrames", 0)) == 240
		and float(sp.get("stealScale", 0)) == 2.0 and float(sp.get("doubleScale", 0)) == 1.0 and int(sp.get("shortFrames", 0)) == 240,
		"Snatch")
	check(Fighter.team_of("xaj") == "hero", "he is a hero")
	check(not GameScene.PREVIEW_LEADS.has("xaj"), "he is no longer a preview lead")
	var route := GameScene.route("xaj")
	check(not route.is_empty() and route[0] == "front_gate", "his route opens at the Front Gate")
	check(route.slice(1) == GameScene.route("nimue").slice(1), "then plays Nimue's levels")
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/index.json"))
	for c: Dictionary in index.chapters:
		check((c.route as Dictionary).has("xaj"), "he has a route in %s" % c.id)
	var factions: Array = index.factions
	var at := factions.find_custom(func(f: Dictionary) -> bool: return f.id == "lanternCities" and f.lead == "xaj" and f.opening == "front_gate")
	var nimue := factions.find_custom(func(f: Dictionary) -> bool: return f.id == "lanternCities" and f.lead == "nimue")
	check(at >= 0 and at == nimue + 1, "he is a Lantern Cities lead after Nimue, opening at the Front Gate")


## Xaj (controlled, facing right at x 400) and Orion behind him at 200, alone in an arena; a test adds the enemies.
func _arena(step := 0) -> World:
	var w := World.from_level(P1.arena([], true), "xaj", t, 1, -1, {}, {"xaj": step, "orion": step})
	var me := w.controlled()
	me.pos.x = 400.0
	me.facing = 1.0
	me.on_ground = true
	for f: Fighter in w.fighters:
		f.awake = true
		f.ai_cooldown = 100000
		if f.kind == "orion":
			f.pos.x = 200.0
	return w


## An enemy of `kind` at `x`, awake but never starting a swing of its own.
static func _foe(w: World, kind: String, x: float, facing := -1.0) -> Fighter:
	var e := w.fighter(w.spawn(kind, x, 0.0, facing))
	e.awake = true
	e.ai_cooldown = 100000
	return e


## Puts `e` into swing `index`, `frame` frames in.
static func _swing(e: Fighter, index: int, frame := 0) -> void:
	e.enter_attack(index)
	e.state_frame = frame
	e.hit_ids = {}


static func _kind(w: World, kind: String) -> Fighter:
	for f: Fighter in w.fighters:
		if f.kind == kind:
			return f
	return null


static func _special() -> InputFrame:
	return InputFrame.make(0.0, false, false, false, false, true)


static func _attack(dir := 0.0) -> InputFrame:
	return InputFrame.make(dir, false, false, true)


static func _count(ev: Array, case_name: String) -> int:
	return ev.filter(func(e: Dictionary) -> bool: return e.case == case_name).size()


static func _idle(w: World, n: int) -> Array:
	var ev: Array = []
	for i in n:
		ev.append_array(w.step(InputFrame.neutral()))
	return ev


func _snatch() -> void:
	# A brute's first swing (16 damage, 27 frames of windup and active) taken from its start.
	var w := _arena()
	var b := _foe(w, "smugglerBrute", 470.0)
	_swing(b, 0)
	var hp := w.controlled().hp
	var ev := w.step(_special())
	var me := w.controlled()
	b = _kind(w, "smugglerBrute")
	check(me.state == Fighter.St.SNATCH, "special beside a swing starts the reach")
	check(b.emptied, "the swing is taken")
	var taken := ev.filter(func(e: Dictionary) -> bool: return e.case == "snatched")
	check(taken.size() == 1 and int(taken[0].target) == b.id and float(taken[0].damage) == 16.0, "snatched, with the swing's damage")
	check(me.special_cooldown == 480, "cooldown 480")
	check(me.stolen_frames == 240 and me.stolen_damage == 16.0, "he holds the blow for 240 frames")
	ev = _idle(w, 40)
	check(w.controlled().hp == hp, "the taken swing hurts nobody")
	check(_count(ev, "staggered") == 0 and _kind(w, "smugglerBrute").state != Fighter.St.STAGGERED, "and staggers nobody")
	# Its next swing hurts as usual.
	b = _kind(w, "smugglerBrute")
	_swing(b, 0)
	check(not b.emptied, "a new swing is not emptied")
	_idle(w, 30)
	check(w.controlled().hp < hp, "the next swing lands")
	# A swing aimed at Orion is taken too.
	w = _arena()
	var o := _kind(w, "orion")
	o.pos.x = 470.0
	b = _foe(w, "smugglerBrute", 540.0)
	w.controlled().pos.x = 430.0
	_swing(b, 0)
	var ohp := o.hp
	w.step(_special())
	check(_kind(w, "smugglerBrute").emptied, "a swing at Orion can be taken")
	_idle(w, 40)
	check(_kind(w, "orion").hp == ohp, "and Orion is not hurt")
	# The frame a swing becomes active is still in time; the frame after its last active frame is not.
	for at: Array in [[26, true], [27, false]]:
		w = _arena()
		b = _foe(w, "smugglerBrute", 470.0)
		_swing(b, 0, int(at[0]) - 1)
		w.step(_special())
		check(_kind(w, "smugglerBrute").emptied == bool(at[1]), "a swing at frame %d: taken %s" % [at[0], at[1]])


func _missed() -> void:
	var cases := {
		"nobody swinging": func(w: World) -> void: _foe(w, "smugglerBrute", 470.0),
		"a swing out of reach": func(w: World) -> void: _swing(_foe(w, "smugglerBrute", 400.0 + 17.0 + 70.0 + 30.0), 0),
		"a swing behind him": func(w: World) -> void: _swing(_foe(w, "smugglerBrute", 330.0, 1.0), 0),
		"a lob": func(w: World) -> void: _swing(_foe(w, "lanternGunner", 460.0), 0),
	}
	for how: String in cases:
		var w := _arena()
		(cases[how] as Callable).call(w)
		var ev := w.step(_special())
		var me := w.controlled()
		check(me.state == Fighter.St.SNATCH and _count(ev, "snatchMissed") == 1 and _count(ev, "snatched") == 0,
			"%s: the reach, missed" % how)
		check(me.special_cooldown == 150 and me.stolen_frames == 0, "%s: cooldown 150, nothing held" % how)
	# In the air, or on cooldown, a press does nothing.
	var w := _arena()
	_swing(_foe(w, "smugglerBrute", 470.0), 0)
	w.controlled().on_ground = false
	w.controlled().pos.y = 40.0
	w.controlled().state = Fighter.St.AIR
	w.step(_special())
	check(w.controlled().state != Fighter.St.SNATCH and w.controlled().special_cooldown == 0, "nothing in the air")
	w = _arena()
	_swing(_foe(w, "smugglerBrute", 470.0), 0)
	w.controlled().special_cooldown = 30
	w.step(_special())
	check(w.controlled().state != Fighter.St.SNATCH and not _kind(w, "smugglerBrute").emptied, "nothing on cooldown")


func _reach() -> void:
	var w := _arena()
	w.step(_special())
	var x := w.controlled().pos.x
	for i in 17:
		w.step(InputFrame.make(1.0, true, true, true, i % 3 == 0, i % 4 == 0))
		var me := w.controlled()
		check(me.state == Fighter.St.SNATCH and me.pos.x == x and me.on_ground, "frame %d of the reach: he stays" % (i + 1))
	w.step(InputFrame.neutral())
	var me := w.controlled()
	check(me.state != Fighter.St.SNATCH, "the reach ends at 18 frames")
	var after := _idle(w, 4)
	me = w.controlled()
	check(_count(after, "swing") + _count(after, "dodged") + _count(after, "jumped") == 0
		and me.state != Fighter.St.ATTACK and me.state != Fighter.St.DODGE and me.on_ground, "and nothing pressed during it fires after")
	# A hit during the reach lands as usual.
	w = _arena()
	w.step(_special())
	var z := _foe(w, "zealot", 450.0)
	_swing(z, 0)
	var hp := w.controlled().hp
	_idle(w, 17)
	check(w.controlled().hp < hp, "a swing started after the press hurts him in the reach")


## Steps until `f`'s current cut lands or `n` frames pass; the damage dealt to `target_id`.
static func _cut_damage(w: World, target_id: int, dir := 0.0, n := 30) -> float:
	var ev := w.step(_attack(dir))
	ev.append_array(_idle(w, n))
	var dealt := 0.0
	for e: Dictionary in ev:
		if e.case == "hit" and int(e.target) == target_id and int(e.attacker) == w.controlled().id:
			dealt += float(e.damage)
	return dealt


func _held() -> void:
	# Taken from the brute, spent on the brute.
	var w := _arena()
	var b := _foe(w, "smugglerBrute", 470.0)
	_swing(b, 0)
	w.step(_special())
	_idle(w, 30)
	check(is_equal_approx(_cut_damage(w, b.id), 8.0 + 32.0), "his next cut does 8 + 2 x 16")
	check(w.controlled().stolen_frames == 0 and w.controlled().stolen_damage == 0.0, "and the blow is spent")
	check(is_equal_approx(_cut_damage(w, b.id), 8.0), "the cut after does 8")
	# Spent on another enemy.
	w = _arena()
	b = _foe(w, "smugglerBrute", 470.0)
	var d := _foe(w, "dummy", 340.0)
	_swing(b, 0)
	w.step(_special())
	_idle(w, 30)
	check(is_equal_approx(_cut_damage(w, d.id, -1.0), 40.0), "or on another enemy")
	# It runs out at 240.
	w = _arena()
	b = _foe(w, "smugglerBrute", 470.0)
	_swing(b, 0)
	w.step(_special())
	var ev := _idle(w, 239)
	check(w.controlled().stolen_frames > 0 and _count(ev, "stolenLost") == 0, "still held 239 frames after the press")
	ev = _idle(w, 1)
	check(w.controlled().stolen_frames == 0 and _count(ev, "stolenLost") == 1, "lost 240 frames after the press")
	check(is_equal_approx(_cut_damage(w, b.id), 8.0), "and the next cut does 8")
	# A front block loses it; a hit on an invulnerable enemy keeps it.
	w = _arena()
	var s := _foe(w, "forgedSoldier", 470.0)
	var me := w.controlled()
	me.stolen_frames = 200
	me.stolen_damage = 16.0
	var ev2 := w.step(_attack())
	ev2.append_array(_idle(w, 20))
	check(_count(ev2, "blocked") >= 1 and w.controlled().stolen_frames == 0, "a front block loses it")
	w = _arena()
	d = _foe(w, "dummy", 460.0)
	d.invulnerable = 1000
	me = w.controlled()
	me.stolen_frames = 200
	me.stolen_damage = 16.0
	_cut_damage(w, d.id)
	check(w.controlled().stolen_frames > 0 and w.controlled().stolen_damage == 16.0, "a hit that does not land keeps it")
	# Before step 3 a press while he holds one does nothing and costs nothing.
	w = _arena()
	b = _foe(w, "smugglerBrute", 470.0)
	me = w.controlled()
	me.stolen_frames = 200
	me.stolen_damage = 10.0
	_swing(b, 0)
	w.step(_special())
	check(w.controlled().state != Fighter.St.SNATCH and not _kind(w, "smugglerBrute").emptied
		and w.controlled().special_cooldown == 0 and w.controlled().stolen_damage == 10.0, "holding one, a press does nothing")
	# A switch to Orion and back keeps it.
	w = _arena()
	me = w.controlled()
	me.stolen_frames = 200
	me.stolen_damage = 16.0
	var xid := me.id
	w.control(_kind(w, "orion").id)
	_idle(w, 10)
	w.control(xid)
	check(w.controlled().stolen_frames == 190 and w.controlled().stolen_damage == 16.0, "a switch keeps it")
	# A partner Xaj's bonus is scaled like the rest of his hit.
	w = _arena()
	d = _foe(w, "dummy", 460.0)
	me = w.controlled()
	me.stolen_frames = 200
	me.stolen_damage = 16.0
	w.control(_kind(w, "orion").id)
	var x := _kind(w, "xaj")
	x.enter_attack(0)
	x.hit_ids = {}
	var ev3 := _idle(w, 10)
	var dealt := 0.0
	for e: Dictionary in ev3:
		if e.case == "hit" and int(e.attacker) == x.id:
			dealt += float(e.damage)
	check(is_equal_approx(dealt, 40.0 * t.partner_damage_scale), "a partner's bonus is scaled with his hit")


func _track() -> void:
	var p := Progression.load_default()
	var list := p.abilities("xaj")
	check(list.map(func(a: Dictionary) -> String: return a.name) == ["Closing Cut", "Snatch: Short Change", "Double Cross"], "the three names")
	check(list.map(func(a: Dictionary) -> String: return a.card) == ["A last cut ends your chain and bites deeper the weaker its target is.",
		"Snatch an enemy that is not swinging: its next blow lands empty.",
		"Special while you hold a stolen blow: snatch again and land both at once, or lose the first."], "and the card text")
	check(list.all(func(a: Dictionary) -> bool: return a.has("hint")), "each with a hint")
	if list.size() == 3:
		var c := p.slot("xaj", "closing_cut")
		check([c.windup, c.active, c.recovery, c.damage, c.reach] == [3, 4, 16, 10.0, 50.0], "Closing Cut's cut")
		check(float(c.effect.get("closing", 0.0)) == 14.0, "and its bite")


## The damage Closing Cut does to a dummy at `share` of its health.
func _closing(share: float, staggered := false) -> float:
	var w := _arena(1)
	var d := _foe(w, "dummy", 450.0)
	d.hp = d.spec.max_hp * share
	if staggered:
		d.enter(Fighter.St.STAGGERED, 200)
	var me := w.controlled()
	w._start_slot(me, "closing_cut", InputFrame.neutral(), [])
	var dealt := 0.0
	for e: Dictionary in _idle(w, 12):
		if e.case == "hit" and int(e.target) == d.id:
			dealt += float(e.damage)
	return dealt


func _closing_cut() -> void:
	for step in [0, 1]:
		var w := _arena(step)
		var slots: Array = []
		for i in 60:
			for e: Dictionary in w.step(_attack()):
				if e.case == "swing" and e.id == w.controlled_id:
					slots.append(e.get("slot", e.index))
		check(slots.slice(0, 3) == ([0, 1, "closing_cut"] if step == 1 else [0, 1, 0]), "at step %d his chain is %s" % [step, slots.slice(0, 3)])
	check(is_equal_approx(_closing(1.0), 10.0), "10 on a whole enemy")
	check(is_equal_approx(_closing(0.5), 17.0), "17 at half")
	check(absf(_closing(0.01) - 23.86) < 0.01, "nearly 24 near none")
	check(is_equal_approx(_closing(0.5, true), 17.0 * t.stagger_damage_bonus), "a stagger multiplies the whole")


## Xaj at `step`, with a brute standing (not swinging) in reach.
func _short_world(step: int) -> World:
	var w := _arena(step)
	_foe(w, "smugglerBrute", 470.0)
	return w


func _short_change() -> void:
	for step in [1, 2]:
		var w := _short_world(step)
		var ev := w.step(_special())
		var b := _kind(w, "smugglerBrute")
		var me := w.controlled()
		if step == 1:
			check(_count(ev, "snatchMissed") == 1 and me.special_cooldown == 150 and b.shorted_frames == 0, "before step 2, a miss")
			continue
		check(_count(ev, "shorted") == 1 and _count(ev, "snatchMissed") == 0, "at step 2 a standing enemy is shorted")
		check(b.shorted_frames == 240 and me.stolen_frames == 0 and me.special_cooldown == 480 and me.state == Fighter.St.SNATCH,
			"240 frames, no stolen blow, the full cooldown, the reach")
		_idle(w, 30)
		var hp := w.controlled().hp
		b = _kind(w, "smugglerBrute")
		_swing(b, 0)
		check(b.emptied and b.shorted_frames == 0, "its next strike is emptied")
		_idle(w, 40)
		check(w.controlled().hp == hp, "and hurts nobody")
	# Started after 240 frames it lands.
	var w := _short_world(2)
	w.step(_special())
	_idle(w, 240)
	var b := _kind(w, "smugglerBrute")
	check(b.shorted_frames == 0, "the mark runs out")
	_swing(b, 0)
	check(not b.emptied, "a strike after it is not emptied")
	# A lob does not use it up.
	w = _arena(2)
	var g := _foe(w, "lanternGunner", 460.0)
	w.step(_special())
	g = _kind(w, "lanternGunner")
	check(g.shorted_frames == 240, "a gunner is shorted")
	_swing(g, 0)
	check(not g.emptied and g.shorted_frames == 240, "its lob is not emptied, and the mark waits")


## Xaj at step `step` holding a blow taken from a brute's 16, a second brute swinging in front of him.
func _double_world(step: int) -> World:
	var w := _arena(step)
	var b := _foe(w, "smugglerBrute", 470.0)
	_swing(b, 0)
	w.step(_special())
	_idle(w, 30)
	var b2 := _foe(w, "smugglerBrute", 470.0)
	_swing(b2, 1)
	return w


func _double_cross() -> void:
	for step in [2, 3]:
		var w := _double_world(step)
		var me := w.controlled()
		check(me.stolen_frames > 0 and me.special_cooldown > 0, "step %d: holding a blow, on cooldown" % step)
		var ev := w.step(_special())
		me = w.controlled()
		if step == 2:
			check(me.state != Fighter.St.SNATCH and _count(ev, "doubleCrossed") == 0 and me.stolen_damage == 16.0, "before step 3 nothing")
			continue
		var dc := ev.filter(func(e: Dictionary) -> bool: return e.case == "doubleCrossed")
		check(me.state == Fighter.St.SNATCH and dc.size() == 1 and float(dc[0].damage) == 22.0, "Double Cross takes the second swing")
		check(me.stolen_damage == 16.0 + 22.0 / 2.0 and me.doubled, "it adds at 1x")
		# A third press does nothing.
		_idle(w, 20)
		var b3 := _foe(w, "zealot", 450.0)
		_swing(b3, 0)
		ev = w.step(_special())
		check(_count(ev, "doubleCrossed") + _count(ev, "snatched") == 0 and not _kind(w, "zealot").emptied, "no third")
		# Spent: 8 + 2 x 16 + 22 on the next cut, with the others moved away.
		for f: Fighter in w.fighters:
			if f.team == "enemy":
				f.pos.x = 1500.0
		var tgt := _foe(w, "dummy", 460.0)
		_idle(w, 30)
		var dealt := _cut_damage(w, tgt.id)
		check(is_equal_approx(dealt, 8.0 + 32.0 + 22.0), "the next cut lands both (%.1f)" % dealt)
	# A Double Cross that takes nothing loses the first.
	var w := _arena(3)
	var b := _foe(w, "smugglerBrute", 470.0)
	_swing(b, 0)
	w.step(_special())
	_idle(w, 60)
	var ev := w.step(_special())
	var me := w.controlled()
	check(_count(ev, "snatchMissed") == 1 and _count(ev, "stolenLost") == 1 and me.stolen_frames == 0, "a miss loses the first")
	check(me.special_cooldown >= 150, "and costs at least the miss's cooldown")
	# Special pressed during the first reach does not double cross after it.
	w = _arena(3)
	b = _foe(w, "smugglerBrute", 470.0)
	_swing(b, 0)
	w.step(_special())
	var b2 := _foe(w, "smugglerBrute", 470.0)
	ev = []
	for i in 17:
		if i == 10:
			_swing(w.fighter(b2.id), 1)
		ev.append_array(w.step(_special()))
	ev.append_array(_idle(w, 3))
	check(_count(ev, "doubleCrossed") == 0, "a press during the reach is not kept")
	# In Orion's hands a special is still Adapt.
	w = _arena(3)
	b = _foe(w, "smugglerBrute", 470.0)
	_swing(b, 0)
	w.step(_special())
	_idle(w, 30)
	var o := _kind(w, "orion")
	o.enter(Fighter.St.IDLE)
	o.special_cooldown = 0
	w.control(o.id)
	ev = w.step(_special())
	check(_count(ev, "guarded") == 1 and _count(ev, "doubleCrossed") == 0, "Orion's special is still Adapt (%s, state %d, cd %d)"
		% [ev.map(func(e: Dictionary) -> String: return e.case), w.controlled().state, w.controlled().special_cooldown])



func _wants() -> void:
	# Snatch: a swing in reach with at least 6 frames left of its windup and active frames (a brute's first: 27).
	for c: Array in [[20, true], [21, true], [22, false]]:
		var w := _arena()
		_swing(_foe(w, "smugglerBrute", 470.0), 0, int(c[0]))
		check(w.snatch_wanted(w.controlled()) == bool(c[1]), "%d frames in, wanted %s" % [c[0], c[1]])
	var w := _arena()
	_foe(w, "smugglerBrute", 470.0)
	check(not w.snatch_wanted(w.controlled()), "not with nobody swinging")
	w = _arena()
	_swing(_foe(w, "smugglerBrute", 470.0), 0)
	w.controlled().special_cooldown = 5
	check(not w.snatch_wanted(w.controlled()), "not on cooldown")
	w = _arena()
	_swing(_foe(w, "smugglerBrute", 470.0), 0)
	w.controlled().stolen_frames = 100
	check(not w.snatch_wanted(w.controlled()), "not while holding a blow")
	# Short Change: step 2, a standing enemy within 80 of him or facing Orion.
	w = _arena(2)
	_foe(w, "smugglerBrute", 470.0)
	check(w.short_change_wanted(w.controlled()), "Short Change on an enemy at 70")
	w.controlled().special_cooldown = 5
	check(not w.short_change_wanted(w.controlled()), "no Short Change on cooldown")
	w = _arena(2)
	_foe(w, "smugglerBrute", 470.0)
	w.controlled().stolen_frames = 100
	check(not w.short_change_wanted(w.controlled()), "no Short Change while holding a blow")
	w = _arena(1)
	_foe(w, "smugglerBrute", 470.0)
	check(not w.short_change_wanted(w.controlled()), "not before step 2")
	w = _arena(2)
	_foe(w, "smugglerBrute", 490.0, 1.0)
	check(not w.short_change_wanted(w.controlled()), "not on one at 90 facing away from Orion")
	w = _arena(2)
	_foe(w, "smugglerBrute", 490.0, -1.0)
	check(w.short_change_wanted(w.controlled()), "but yes when it faces Orion")
	# Double Cross: step 3, holding, a boss swing with 20 or more frames left; never for an AI Xaj.
	w = _arena(3)
	var me := w.controlled()
	me.stolen_frames = 100
	me.stolen_damage = 10.0
	me.special_cooldown = 300
	var boss := _foe(w, "swornSpear", 480.0)
	_swing(boss, 1)
	check(w.double_cross_wanted(me), "Double Cross on a boss swing (44 frames)")
	w.fighter(boss.id).state_frame = 25
	check(not w.double_cross_wanted(me), "not with 19 left")
	w = _arena(3)
	me = w.controlled()
	me.stolen_frames = 100
	_swing(_foe(w, "smugglerBrute", 470.0), 1)
	check(not w.double_cross_wanted(me), "not on an ordinary enemy")
	w = _arena(3)
	me = w.controlled()
	me.stolen_frames = 100
	_swing(_foe(w, "swornSpear", 480.0), 1)
	w.control(_kind(w, "orion").id)
	check(not w.double_cross_wanted(_kind(w, "xaj")), "never for an AI Xaj")


func _bots() -> void:
	# The autopilot snatches a swing in reach.
	var w := _arena()
	_swing(_foe(w, "smugglerBrute", 470.0), 0)
	var pilot := Autopilot.new(true)
	var ev := w.step(pilot.input_for(w))
	check(_count(ev, "snatched") == 1, "the bot snatches")
	# An AI Xaj snatches by the same rule.
	w = _arena()
	var o := _kind(w, "orion")
	w.control(o.id)
	var x := _kind(w, "xaj")
	x.ai_cooldown = 0
	_swing(_foe(w, "smugglerBrute", 470.0), 0)
	ev = _idle(w, 3)
	check(_count(ev, "snatched") == 1, "an AI Xaj snatches")
	# An AI Orion does not dodge or guard against an emptied swing.
	var guarded := 0
	for seed in range(1, 41):
		w = World.from_level(P1.arena([], true), "xaj", t, seed, -1, {}, {"xaj": 0, "orion": 0})
		w.controlled().pos.x = 300.0
		o = _kind(w, "orion")
		o.pos.x = 400.0
		o.facing = 1.0
		var b := _foe(w, "smugglerBrute", 470.0)
		_swing(b, 0)
		w.fighter(b.id).emptied = true
		for e: Dictionary in _idle(w, 25):
			if e.case in ["guarded", "dodged"] and int(e.id) == o.id:
				guarded += 1
	check(guarded == 0, "an AI Orion ignores an emptied swing (%d of 40)" % guarded)
	# Nor does a step-3 Orion Interpose for him against one.
	for empty: bool in [false, true]:
		w = _arena(3)
		o = _kind(w, "orion")
		o.pos.x = 330.0
		o.facing = 1.0
		o.ai_cooldown = 0
		var b := _foe(w, "smugglerBrute", 470.0)
		_swing(b, 0)
		var a := b.current_attack()
		b.state_frame = a.windup - (o.spec.dodge.duration + 6)
		b.emptied = empty
		var dodged := false
		for e: Dictionary in _idle(w, 3):
			dodged = dodged or (e.case == "dodged" and int(e.id) == o.id)
		check(dodged != empty, "a step-3 Orion interposes %s" % ("never against an emptied swing" if empty else "against a live one"))
	# The bot doubles on a boss swing while it holds a blow, Snatch cooling down.
	w = _arena(3)
	var me := w.controlled()
	me.stolen_frames = 100
	me.stolen_damage = 10.0
	me.special_cooldown = 300
	_swing(_foe(w, "swornSpear", 480.0), 1)
	ev = w.step(Autopilot.new(true).input_for(w))
	check(_count(ev, "doubleCrossed") == 1, "the bot double-crosses a boss swing")


## Found in the whole-branch review.
func _review_fixes() -> void:
	# A Double Cross late in the first blow's 4 seconds keeps both: the second take starts a fresh hold.
	var w := _double_world(3)
	var me := w.controlled()
	me.stolen_frames = 10
	var ev := w.step(_special())
	check(_count(ev, "doubleCrossed") == 1, "a late Double Cross takes the second swing")
	for f: Fighter in w.fighters:
		if f.team == "enemy":
			f.pos.x = 1500.0
	var tgt := _foe(w, "dummy", 460.0)
	ev = _idle(w, 30)
	check(_count(ev, "stolenLost") == 0, "and loses nothing in the reach")
	var dealt := _cut_damage(w, tgt.id)
	check(is_equal_approx(dealt, 8.0 + 32.0 + 22.0), "the next cut still lands both (%.1f)" % dealt)
	# A block that is not a guard from the front (a shielded boss) keeps the blow: the spec loses it only on a front block.
	w = _arena()
	var k := _foe(w, "cinderKing", 470.0)
	_foe(w, "ratborn", 560.0)
	me = w.controlled()
	me.stolen_frames = 200
	me.stolen_damage = 16.0
	ev = w.step(_attack())
	ev.append_array(_idle(w, 20))
	check(w.is_warded(k.id) and _count(ev, "blocked") >= 1, "a cut on the shielded king is blocked")
	check(w.controlled().stolen_frames > 0 and w.controlled().stolen_damage == 16.0, "and keeps the held blow")
	# A fallen Xaj's blow goes quietly: no LOST over him while Orion fights on.
	w = _arena()
	var x := _kind(w, "xaj")
	w.control(_kind(w, "orion").id)
	x = _kind(w, "xaj")
	x.stolen_frames = 50
	x.stolen_damage = 16.0
	x.hp = 0.0
	x.enter(Fighter.St.DEAD, 600)
	ev = _idle(w, 60)
	x = _kind(w, "xaj")
	check(_count(ev, "stolenLost") == 0 and x.stolen_frames == 0 and x.stolen_damage == 0.0,
		"a fallen Xaj's blow is gone without a stolenLost")
	# An ability swing spends it too: Closing Cut on a whole enemy does 10 + 2 x 16 and clears the blow.
	w = _arena(1)
	var d := _foe(w, "dummy", 450.0)
	me = w.controlled()
	me.stolen_frames = 200
	me.stolen_damage = 16.0
	w._start_slot(me, "closing_cut", InputFrame.neutral(), [])
	dealt = 0.0
	for e: Dictionary in _idle(w, 12):
		if e.case == "hit" and int(e.target) == d.id:
			dealt += float(e.damage)
	check(is_equal_approx(dealt, 10.0 + 32.0) and w.controlled().stolen_frames == 0 and w.controlled().stolen_damage == 0.0,
		"Closing Cut spends the held blow (%.1f)" % dealt)


## His opening (DEC-035): the gate behind him shuts and stays shut, his first enemy comes alone so a first Snatch is
## easy, and the bot, at his real health, snatches before Orion joins and reaches the exit.
func _front_gate() -> void:
	var lv := Level.load_id("front_gate")
	if lv == null:
		check(false, "the Front Gate loads")
		return
	check(lv.name == "The Front Gate", "its name")
	var behind: Array = lv.gates.filter(func(g: Level.Gate) -> bool: return g.box.max_x < lv.start.x)
	check(behind.size() == 1, "one gate stands behind the start")
	var foes: Array = lv.enemies.duplicate()
	foes.sort_custom(func(a: Level.Placement, b: Level.Placement) -> bool: return a.pos.x < b.pos.x)
	check(foes.size() >= 2 and foes[1].pos.x - foes[0].pos.x >= 400.0, "his first enemy stands alone")
	for seed in [1, 2, 3]:
		var w := World.from_level(lv, "xaj", t, seed, -1, {}, {"xaj": 0, "orion": 0})
		var pilot := Autopilot.new(true)
		var snatched := false
		var joined := false
		var early := false
		var reopened := false
		for i in 60 * 150:
			if w.is_over:
				break
			for e: Dictionary in w.step(pilot.input_for(w)):
				snatched = snatched or e.case == "snatched"
				if e.case == "joined":
					joined = true
					early = snatched
			if not behind.is_empty() and float(w.gate_open.get((behind[0] as Level.Gate).id, 1.0)) > 0.0:
				reopened = true
		var hp := 0.0
		for f: Fighter in w.fighters:
			if f.kind == "xaj":
				hp = f.hp
		print("front gate, seed %d: complete %s in %.0f s, he ends on %.0f of %.0f" % [seed, w.is_complete,
			w.frame / 60.0, hp, t.spec("xaj").max_hp])
		check(not reopened, "the gate behind him is shut on every step, seed %d" % seed)
		check(w.is_complete, "he gets through the Front Gate, seed %d" % seed)
		check(joined and early, "and snatches before Orion joins, seed %d" % seed)
	_held_left(lv)


## Review fix: no lead can get behind the shut gate. Each holds left (dodging too) from the first step, then turns
## right: it must stand clear of the gate, never behind it.
func _held_left(lv: Level) -> void:
	var gate: Level.Gate = lv.gates.filter(func(g: Level.Gate) -> bool: return g.box.max_x < lv.start.x)[0]
	for lead: String in ["caelen", "seraphine", "nimue", "valen", "elyra", "lira", "xaj"]:
		var w := World.from_level(lv, lead, t, 1, -1, {}, {lead: 0, "orion": 0})
		var events: Array = []
		for i in 240:
			var inp := InputFrame.neutral()
			inp.move_x = -1.0 if i < 120 else 1.0
			inp.dodge = i % 30 == 0
			events.append_array(w.step(inp))
		var me := w.controlled()
		check(me.hurtbox().min_x >= gate.box.max_x - 0.001 and me.pos.x > lv.start.x,
			"%s can't get behind the gate and walks on (x %.0f)" % [lead, me.pos.x])
		check(events.all(func(e: Dictionary) -> bool: return e.case != "gate"), "%s: the gate never moves" % lead)
