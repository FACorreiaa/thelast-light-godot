class_name Fighter
extends RefCounted
## One fighter. A Swift struct: World copies it (copy()) exactly where Swift copies it.

enum St { IDLE, RUN, AIR, ATTACK, DODGE, HITSTUN, STAGGERED, FUSE, GUARD_STANCE, PHASE_SHIFT, DEAD,
	## Port-only: Valen's Hold the Line.
	HOLD_LINE,
	## Port-only: Lira's Recite.
	RECITE,
	## Port-only: Xaj's Snatch, the reach into a swing.
	SNATCH }
enum Phase { NONE, WINDUP, ACTIVE, RECOVERY }

const STATE_NAMES := ["idle", "run", "air", "attack", "dodge", "hitstun", "staggered", "fuse",
	"guardStance", "phaseShift", "dead", "holdLine", "recite", "snatch"]

var id: int
## FighterKind case name ("caelen", "scrapDrone").
var kind: String
## "hero" or "enemy".
var team: String
var spec: Specs.FighterSpec
## Centre of the feet.
var pos: Vec2
var vel: Vec2 = Vec2.zero()
var facing: float
var hp: float
var state: St = St.IDLE
## The swing in progress, while state is ATTACK.
var attack_index: int = 0
var state_frame: int = 0
var state_duration: int = 0
var on_ground: bool = true
var dodge_cooldown: int = 0
var invulnerable: int = 0
var ai_cooldown: int = 0
var ai_aux: int = 0
var next_attack: int = 0
var special_cooldown: int = 0
var marked_frames: int = 0
var slow_frames: int = 0
var phase: int = 1
var flying: bool = false
var descending: bool = false
var ai_aux2: int = 0
var ai_aux3: int = 0
var holding: bool = false
var in_light: bool = false
## An attack whose effect the world applies after this frame; -1 for none.
var pending_effect: int = -1
var mark_scale: float = 1.0
var swing_scale: float = 1.0
var special_buffer: int = 0
var wants_command: bool = false
var wants_special: bool = false
## Port-only: Elyra's Rewire. A turned machine fights for the heroes; a jolted enemy cannot start an attack.
var wants_rewire: bool = false
var turned_frames: int = 0
## The hero who turned it; -1 for none.
var turned_by: int = -1
var jolted_frames: int = 0
## The side a swing or a lit fuse was started on: true when it was started turned.
var turned_swing: bool = false
## Port-only: Overclock. A turned machine fights twice as hard, then burns out.
var overclock_frames: int = 0
var wants_overclock: bool = false
## Port-only: Lira's Recite. Set while she reads; set without the state, the reading was lost.
var reading: bool = false
## What the world does to both heroes' lift after everyone has moved: above 0 gives that many frames, -1 ends it.
var lift_order: int = 0
## Frames left of Recite's lift: its swings hit harder and recover sooner.
var lift_frames: int = 0
## Port-only: Read On, used once in a reading.
var read_on: bool = false
## Port-only (Snatch, Xaj): the press, resolved after everyone has moved.
var wants_snatch: bool = false
## Port-only (Snatch): on an enemy, its current swing was taken and lands on nobody. Cleared by `enter`.
var emptied: bool = false
## Port-only (Snatch): on Xaj, the frames left on a stolen blow and its damage.
var stolen_frames: int = 0
var stolen_damage: float = 0.0
## Port-only (Double Cross, Xaj): the blow he holds has had its second take.
var doubled: bool = false
## Port-only (Short Change, Xaj): on an enemy, frames in which the next strike it starts lands on nobody.
var shorted_frames: int = 0
## Port-only: thrown by Turn the Page; friction slows it in the air as on the ground, so a throw goes as far anywhere.
var thrown: bool = false
var expires: int = 0
var awake: bool = true
## Index of the platform it stands on; -1 for none.
var ground_index: int = -1
var coyote: int = 0
var patrol_frames: int = 0
var stranded_frames: int = 0
## Last safe ground, or null.
var last_safe: Vec2 = null
var attack_buffer: int = 0
var jump_buffer: int = 0
var dodge_buffer: int = 0
## Set of ids already hit by the current swing (keys only).
var hit_ids: Dictionary = {}
var since_hit: int = 0
## Port-only: how far along its ability track this hero is (Progression); 0 for everyone else.
var step: int = 0
## Port-only: the ability swing in progress (Progression), by id, or "" for a swing from the kit's own list.
## `attack_index` then names the kit swing it is drawn like.
var slot: String = ""
var slot_attack: Specs.AttackSpec = null
## Port-only: frames left in which an attack press is a Riposte (Caelen, after a parry).
var riposte_frames: int = 0
## Port-only: while marked, this fighter's shield does not stop the heroes (Caelen's Break Guard).
var mark_breaks_guard: bool = false
## Port-only: the hero this one dodged to guard (Orion's Interpose), through the dodge and the guard after; -1 for none.
var interpose_for: int = -1
## Port-only (Progression, slice 2). Seraphine's Shelter: frames left on the ward her heal gave this hero.
var shelter_frames: int = 0
## Sunburst: frames left after a dodge in which a fresh attack press bursts.
var sunburst_frames: int = 0
## Shadowstep: the first enemy this dodge passed through (-1 none); the enemy to strike and the frames left to.
var passed_id: int = -1
var backstab_for: int = -1
var backstab_frames: int = 0
## On a decoy placed at step > 0: who placed it, whether it bursts (Flare), whether it was swapped (Switchback).
var owner: int = -1
var flare: bool = false
var swapped: bool = false
## Switchback asked for this frame; the world resolves it with the decoys.
var wants_switch: bool = false
## Port-only: an attack pressed during hit-stop (Progression), so Sunburst still sees a fresh press after it.
var stop_press: bool = false


static func make(p_id: int, p_kind: String, p_team: String, p_spec: Specs.FighterSpec, p_pos: Vec2,
		p_facing: float) -> Fighter:
	var f := Fighter.new()
	f.id = p_id
	f.kind = p_kind
	f.team = p_team
	f.spec = p_spec
	f.pos = p_pos
	f.facing = p_facing
	f.hp = p_spec.max_hp
	return f


func copy() -> Fighter:
	var f := Fighter.new()
	f.id = id
	f.kind = kind
	f.team = team
	f.spec = spec
	f.pos = pos.copy()
	f.vel = vel.copy()
	f.facing = facing
	f.hp = hp
	f.state = state
	f.attack_index = attack_index
	f.state_frame = state_frame
	f.state_duration = state_duration
	f.on_ground = on_ground
	f.dodge_cooldown = dodge_cooldown
	f.invulnerable = invulnerable
	f.ai_cooldown = ai_cooldown
	f.ai_aux = ai_aux
	f.next_attack = next_attack
	f.special_cooldown = special_cooldown
	f.marked_frames = marked_frames
	f.slow_frames = slow_frames
	f.phase = phase
	f.flying = flying
	f.descending = descending
	f.ai_aux2 = ai_aux2
	f.ai_aux3 = ai_aux3
	f.holding = holding
	f.in_light = in_light
	f.pending_effect = pending_effect
	f.mark_scale = mark_scale
	f.swing_scale = swing_scale
	f.special_buffer = special_buffer
	f.wants_command = wants_command
	f.wants_special = wants_special
	f.wants_rewire = wants_rewire
	f.turned_frames = turned_frames
	f.turned_by = turned_by
	f.jolted_frames = jolted_frames
	f.turned_swing = turned_swing
	f.overclock_frames = overclock_frames
	f.wants_overclock = wants_overclock
	f.reading = reading
	f.lift_order = lift_order
	f.lift_frames = lift_frames
	f.read_on = read_on
	f.wants_snatch = wants_snatch
	f.emptied = emptied
	f.stolen_frames = stolen_frames
	f.stolen_damage = stolen_damage
	f.doubled = doubled
	f.shorted_frames = shorted_frames
	f.thrown = thrown
	f.expires = expires
	f.awake = awake
	f.ground_index = ground_index
	f.coyote = coyote
	f.patrol_frames = patrol_frames
	f.stranded_frames = stranded_frames
	f.last_safe = last_safe.copy() if last_safe != null else null
	f.attack_buffer = attack_buffer
	f.jump_buffer = jump_buffer
	f.dodge_buffer = dodge_buffer
	f.hit_ids = hit_ids.duplicate()
	f.since_hit = since_hit
	f.step = step
	f.slot = slot
	f.slot_attack = slot_attack
	f.riposte_frames = riposte_frames
	f.mark_breaks_guard = mark_breaks_guard
	f.interpose_for = interpose_for
	f.shelter_frames = shelter_frames
	f.sunburst_frames = sunburst_frames
	f.passed_id = passed_id
	f.backstab_for = backstab_for
	f.backstab_frames = backstab_frames
	f.owner = owner
	f.flare = flare
	f.swapped = swapped
	f.wants_switch = wants_switch
	f.stop_press = stop_press
	return f


func is_alive() -> bool:
	return state != St.DEAD


func is_attacking() -> bool:
	return state == St.ATTACK


func hurtbox() -> Box:
	return Box.new(pos.x - spec.width / 2.0, pos.y, pos.x + spec.width / 2.0, pos.y + spec.height)


## The swing in progress, or null.
func current_attack() -> Specs.AttackSpec:
	if state != St.ATTACK:
		return null
	return slot_attack if slot_attack != null else spec.attacks[attack_index]


func attack_phase() -> Phase:
	var a := current_attack()
	if a == null:
		return Phase.NONE
	if state_frame < a.windup:
		return Phase.WINDUP
	if state_frame < a.windup + a.active:
		return Phase.ACTIVE
	return Phase.RECOVERY


## The area a swing hits, while it is in its active frames; null otherwise.
func hitbox() -> Box:
	var a := current_attack()
	if a == null or attack_phase() != Phase.ACTIVE or not a.is_strike():
		return null
	if a.both_sides:
		return Box.new(pos.x - spec.width / 2.0 - a.reach, pos.y + a.y_offset,
			pos.x + spec.width / 2.0 + a.reach, pos.y + a.y_offset + a.height)
	var front := pos.x + facing * (spec.width / 2.0 + a.reach)
	return Box.new(Sw.min_d(pos.x, front), pos.y + a.y_offset, Sw.max_d(pos.x, front), pos.y + a.y_offset + a.height)


func is_dodge_invulnerable() -> bool:
	return state == St.DODGE and spec.dodge != null and spec.dodge.invulnerable.contains(state_frame)


func is_parrying() -> bool:
	return state == St.ATTACK and state_frame < spec.parry_window


## True while a frontal hit would be stopped by its shield.
func is_guarding() -> bool:
	if not spec.frontal_block:
		return false
	if mark_breaks_guard and marked_frames > 0:
		return false
	if state == St.IDLE or state == St.RUN:
		return true
	if spec.guards_while_swinging and state == St.ATTACK:
		return attack_phase() != Phase.RECOVERY
	return false


## True while an armoured fighter can be hurt.
func is_open() -> bool:
	return not spec.armored or attack_phase() == Phase.RECOVERY or state == St.STAGGERED


func is_actionable() -> bool:
	return state == St.IDLE or state == St.RUN or state == St.AIR


func enter(new_state: St, duration: int = 0) -> void:
	state = new_state
	thrown = false
	# Port-only (Rewire): a swing or a fuse keeps the side it was started on.
	turned_swing = turned_frames > 0 and (new_state == St.ATTACK or new_state == St.FUSE)
	state_frame = 0
	state_duration = duration
	slot = ""
	slot_attack = null
	if new_state != St.GUARD_STANCE:
		interpose_for = -1
	emptied = false


func enter_attack(index: int) -> void:
	attack_index = index
	enter(St.ATTACK)
	# Port-only (Short Change, Xaj): the first strike started while shorted lands on nobody.
	if shorted_frames > 0 and spec.attacks[index].is_strike():
		shorted_frames = 0
		emptied = true


func state_canon() -> Variant:
	if state == St.ATTACK:
		if slot != "":
			return {"case": "attack", "_0": attack_index, "slot": slot}
		return {"case": "attack", "_0": attack_index}
	return STATE_NAMES[state]


func to_canon() -> Dictionary:
	return {
		"id": id, "kind": kind, "team": team, "pos": pos, "vel": vel, "facing": facing, "hp": hp,
		"state": state_canon(), "stateFrame": state_frame, "stateDuration": state_duration,
		"onGround": on_ground, "dodgeCooldown": dodge_cooldown, "invulnerable": invulnerable,
		"aiCooldown": ai_cooldown, "aiAux": ai_aux, "nextAttack": next_attack,
		"specialCooldown": special_cooldown, "markedFrames": marked_frames, "slowFrames": slow_frames,
		"phase": phase, "flying": flying, "descending": descending, "aiAux2": ai_aux2, "aiAux3": ai_aux3,
		"holding": holding, "inLight": in_light,
		"pendingEffect": pending_effect if pending_effect >= 0 else null,
		"markScale": mark_scale, "swingScale": swing_scale, "specialBuffer": special_buffer,
		"wantsCommand": wants_command, "wantsSpecial": wants_special, "expires": expires,
		"awake": awake, "groundIndex": ground_index if ground_index >= 0 else null, "coyote": coyote,
		"patrolFrames": patrol_frames, "strandedFrames": stranded_frames, "lastSafe": last_safe,
		"attackBuffer": attack_buffer, "jumpBuffer": jump_buffer, "dodgeBuffer": dodge_buffer,
		"hitIDs": Canon.int_set(hit_ids), "sinceHit": since_hit,
	}.merged(_port_canon())


## Port-only state, written only when it differs from its default, so a step-0 run hashes as it always has.
func _port_canon() -> Dictionary:
	var out := {}
	if step != 0:
		out["step"] = step
	if riposte_frames != 0:
		out["riposteFrames"] = riposte_frames
	if mark_breaks_guard:
		out["markBreaksGuard"] = true
	if interpose_for >= 0:
		out["interposeFor"] = interpose_for
	if shelter_frames != 0:
		out["shelterFrames"] = shelter_frames
	if sunburst_frames != 0:
		out["sunburstFrames"] = sunburst_frames
	if passed_id >= 0:
		out["passedId"] = passed_id
	if backstab_for >= 0:
		out["backstabFor"] = backstab_for
	if backstab_frames != 0:
		out["backstabFrames"] = backstab_frames
	if owner >= 0:
		out["owner"] = owner
	if flare:
		out["flare"] = true
	if swapped:
		out["swapped"] = true
	if wants_switch:
		out["wantsSwitch"] = true
	if stop_press:
		out["stopPress"] = true
	if wants_rewire:
		out["wantsRewire"] = true
	if turned_frames != 0:
		out["turnedFrames"] = turned_frames
	if turned_by >= 0:
		out["turnedBy"] = turned_by
	if jolted_frames != 0:
		out["joltedFrames"] = jolted_frames
	if turned_swing:
		out["turnedSwing"] = true
	if overclock_frames != 0:
		out["overclockFrames"] = overclock_frames
	if wants_overclock:
		out["wantsOverclock"] = true
	if reading:
		out["reading"] = true
	if lift_order != 0:
		out["liftOrder"] = lift_order
	if lift_frames != 0:
		out["liftFrames"] = lift_frames
	if read_on:
		out["readOn"] = true
	if wants_snatch:
		out["wantsSnatch"] = true
	if emptied:
		out["emptied"] = true
	if stolen_frames != 0:
		out["stolenFrames"] = stolen_frames
	if stolen_damage != 0.0:
		out["stolenDamage"] = stolen_damage
	if doubled:
		out["doubled"] = true
	if shorted_frames != 0:
		out["shortedFrames"] = shorted_frames
	if thrown:
		out["thrown"] = true
	return out


static func team_of(k: String) -> String:
	return "hero" if k in ["caelen", "orion", "seraphine", "nimue", "valen", "elyra", "lira", "xaj", "decoy"] else "enemy"
