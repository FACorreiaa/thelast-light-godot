class_name Level
extends RefCounted
## Everything a level is made of, read from data/levels/<id>.json. Pure data.

var id: String
var name: String
var width: float
var start: Vec2
var platforms: Array[Platform] = []
var hazards: Array[Hazard] = []
var levers: Array[Lever] = []
var plates: Array[Plate] = []
var gates: Array[Gate] = []
var checkpoints: Array[Vec2] = []
var pickups: Array[Pickup] = []
var enemies: Array[Placement] = []
var partner: Placement
var boss: Placement
var twin: Placement
var scenes: Array[SceneTrigger] = []
var exit_x: float
var kill_y: float
## Eclipse phases (the final chapter; port-only, absent from Swift's levels). Frames for a full light-and-shadow
## cycle; zero means the level has none. The light half comes first.
var eclipse_period: int = 0
## Frames before a swap in which the ground about to go is shown failing.
var eclipse_warning: int = 0
## The play layer (port-only, data/play/<id>.json): what a person plays on top of the level the Swift oracle checks.
## False and empty on a level loaded bare, as the replay suite loads it.
var play := false
var ambushes: Array[Ambush] = []
## Whom a boss calls in play instead of the kind its tuning names: {"scrapDrone": "scaffoldCrawler"}.
var summons: Dictionary = {}


static func load_id(level_id: String) -> Level:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/levels/%s.json" % level_id))
	var l := from_data(d)
	l.id = level_id
	return l


## The level as a person plays it: the bare level with its play layer over it.
static func load_play(level_id: String) -> Level:
	var l := load_id(level_id)
	var path := "res://data/play/%s.json" % level_id
	l.lay(JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else {})
	return l


## Lays a play layer over this level. "enemies" and "scenes" replace the level's own when given.
func lay(d: Dictionary) -> void:
	play = true
	for a: Dictionary in d.get("ambushes", []):
		ambushes.append(Ambush.from_data(a))
	if d.has("enemies"):
		enemies.clear()
		for e: Dictionary in d.enemies:
			enemies.append(Placement.from_data(e))
	if d.has("scenes"):
		scenes.clear()
		for t: Dictionary in d.scenes:
			scenes.append(SceneTrigger.from_data(t))
	summons = d.get("summons", {})


static func from_data(d: Dictionary) -> Level:
	var l := Level.new()
	l.name = d.name
	l.width = float(d.width)
	l.start = Vec2.from_data(d.start)
	for p: Dictionary in d.platforms:
		l.platforms.append(Platform.from_data(p))
	for h: Dictionary in d.hazards:
		l.hazards.append(Hazard.from_data(h))
	for v: Dictionary in d.levers:
		l.levers.append(Lever.from_data(v))
	for p: Dictionary in d.plates:
		l.plates.append(Plate.from_data(p))
	for g: Dictionary in d.gates:
		l.gates.append(Gate.from_data(g))
	for c: Dictionary in d.checkpoints:
		l.checkpoints.append(Vec2.from_data(c))
	for p: Dictionary in d.pickups:
		l.pickups.append(Pickup.from_data(p))
	for e: Dictionary in d.enemies:
		l.enemies.append(Placement.from_data(e))
	l.partner = Placement.from_data(d.partner) if d.partner != null else null
	l.boss = Placement.from_data(d.boss) if d.boss != null else null
	l.twin = Placement.from_data(d.twin) if d.twin != null else null
	for s: Dictionary in d.scenes:
		l.scenes.append(SceneTrigger.from_data(s))
	l.exit_x = Specs.num(d.exitX)
	l.kill_y = Specs.num(d.killY)
	l.eclipse_period = int(d.get("eclipsePeriod", 0))
	l.eclipse_warning = int(d.get("eclipseWarning", 0))
	return l


class Platform:
	extends RefCounted
	var box: Box
	var one_way: bool
	var travel: Vec2
	## Frames for a full there-and-back trip. Zero means it does not move.
	var period: int
	## Eclipse phase: 1 is solid only in the light, -1 only in shadow, 0 always (every Swift level).
	var eclipse: int = 0

	static func make(b: Box) -> Platform:
		var p := Platform.new()
		p.box = b
		p.one_way = false
		p.travel = Vec2.zero()
		p.period = 0
		return p

	func moves() -> bool:
		return period > 0 and not (travel.x == 0.0 and travel.y == 0.0)

	## Where it is on a given frame. The motion eases in and out at both ends.
	func box_at(frame: int) -> Box:
		if not moves():
			return box.copy()
		var phase := float(frame % period) / float(period)
		var t := phase * 2.0 if phase < 0.5 else (1.0 - phase) * 2.0
		var eased := t * t * (3.0 - 2.0 * t)
		return box.offset(travel.x * eased, travel.y * eased)

	static func from_data(d: Dictionary) -> Platform:
		var p := Platform.new()
		p.box = Box.from_data(d.box)
		p.one_way = bool(d.oneWay)
		p.travel = Vec2.from_data(d.travel)
		p.period = int(d.period)
		p.eclipse = int(d.get("eclipse", 0))
		return p


class Hazard:
	extends RefCounted
	var box: Box
	var damage: float
	var period: int
	var on_frames: int
	var phase: int
	var warning: int

	func is_on(frame: int) -> bool:
		return period == 0 or (frame + phase) % period < on_frames

	func is_warning(frame: int) -> bool:
		return period > 0 and not is_on(frame) and (frame + phase) % period >= period - warning

	func frames_until_on(frame: int) -> int:
		return 0 if is_on(frame) else period - (frame + phase) % period

	static func from_data(d: Dictionary) -> Hazard:
		var h := Hazard.new()
		h.box = Box.from_data(d.box)
		h.damage = float(d.damage)
		h.period = int(d.period)
		h.on_frames = int(d.onFrames)
		h.phase = int(d.phase)
		h.warning = int(d.warning)
		return h


class Lever:
	extends RefCounted
	var id: int
	var pos: Vec2
	var hold_frames: int
	## A lamp's reach either side while it is lit. Zero for a plain lever.
	var glow: float

	func box() -> Box:
		return Box.new(pos.x - 14.0, pos.y, pos.x + 14.0, pos.y + 56.0)

	static func from_data(d: Dictionary) -> Lever:
		var v := Lever.new()
		v.id = int(d.id)
		v.pos = Vec2.from_data(d.pos)
		v.hold_frames = int(d.holdFrames)
		v.glow = float(d.glow)
		return v


class Plate:
	extends RefCounted
	var id: int
	var x0: float
	var x1: float
	var top: float

	static func from_data(d: Dictionary) -> Plate:
		var p := Plate.new()
		p.id = int(d.id)
		p.x0 = float(d.x0)
		p.x1 = float(d.x1)
		p.top = float(d.top)
		return p


class Gate:
	extends RefCounted
	var id: int
	var box: Box
	var opens_with: Array[int] = []
	var inverted: bool
	## Its levers are bells, rung in the order listed.
	var in_order: bool

	static func from_data(d: Dictionary) -> Gate:
		var g := Gate.new()
		g.id = int(d.id)
		g.box = Box.from_data(d.box)
		for n: float in d.opensWith:
			g.opens_with.append(int(n))
		g.inverted = bool(d.inverted)
		g.in_order = bool(d.inOrder)
		return g


class Pickup:
	extends RefCounted
	var id: int
	var pos: Vec2
	var secret: bool

	static func from_data(d: Dictionary) -> Pickup:
		var p := Pickup.new()
		p.id = int(d.id)
		p.pos = Vec2.from_data(d.pos)
		p.secret = bool(d.secret)
		return p


## A stretch of floor that shuts on whoever walks in, until everyone who comes is beaten.
class Ambush:
	extends RefCounted
	var x0: float
	var x1: float
	var y: float
	## Each wave is an array of [kind: String, x: float] pairs, x a fraction of the way from x0 to x1.
	var waves: Array = []

	static func from_data(d: Dictionary) -> Ambush:
		var a := Ambush.new()
		a.x0 = float(d.x0)
		a.x1 = float(d.x1)
		a.y = float(d.y)
		a.waves = d.waves
		return a


class Placement:
	extends RefCounted
	var kind: String
	var pos: Vec2

	static func from_data(d: Dictionary) -> Placement:
		var p := Placement.new()
		p.kind = d.kind
		p.pos = Vec2.from_data(d.pos)
		return p


class SceneTrigger:
	extends RefCounted
	var scene: String
	## {"case": "start" | "reach" | "partnerJoins" | "bossWakes" | "raised" | "complete"}; reach has "_0".
	var cue: Dictionary

	static func from_data(d: Dictionary) -> SceneTrigger:
		var s := SceneTrigger.new()
		s.scene = d.scene
		s.cue = Specs.payload(d.cue)
		return s


## True while the eclipse's light half lasts on `frame`. Always light on a level without eclipse phases.
func eclipse_light(frame: int) -> bool:
	return eclipse_period <= 0 or frame % eclipse_period < eclipse_period / 2


## Frames until the light and shadow next swap; -1 on a level without eclipse phases.
func frames_to_eclipse_swap(frame: int) -> int:
	if eclipse_period <= 0:
		return -1
	@warning_ignore("integer_division")
	var half := eclipse_period / 2
	var m := frame % eclipse_period
	return half - m if m < half else eclipse_period - m


## Whether platform `p` is solid on `frame`.
func eclipse_solid(p: Platform, frame: int) -> bool:
	return p.eclipse == 0 or (p.eclipse > 0) == eclipse_light(frame)
