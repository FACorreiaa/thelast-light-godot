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
