class_name TangleMechanisms
extends RefCounted

# Mechanisms exchange named boolean signals. The world remains the physics owner.
var signals := {}
var plates: Array = []
var switches: Array = []
var timers: Array = []
var logic: Array = []
var doors: Array = []
var bindings: Array = []

func configure(world: TangleWorld, data: Dictionary) -> void:
	for item in data.get("plates", []):
		plates.append({"id":item.id,"rect":rect(item.rect),"threshold":float(item.get("threshold",1)),"weight":0.0})
	for item in data.get("switches", []):
		switches.append({"id":item.id,"rect":rect(item.rect),"mode":item.get("mode","toggle"),"active":false,"touching":false,"used":false})
	for item in data.get("logic", []): logic.append(item.duplicate(true))
	for item in data.get("timers", []):
		timers.append({"id":item.id,"source":item.source,"delay":float(item.get("delay",0)),"duration":float(item.get("duration",3)),"elapsed":-1.0,"previous":false})
	for item in data.get("doors", []):
		var closed := rect(item.rect)
		var d := {"id":item.id,"source":item.source,"origin":closed.position,"size":closed.size,"offset":vec(item.offset),"speed":float(item.get("speed",100)),"fraction":0.0,"index":world.walls.size(),"blocked":false}
		doors.append(d)
		world.walls.append(closed)
	for item in data.get("bindings", []): bindings.append(item.duplicate(true))
	for item in data.get("gates", []):
		world.one_way_gates.append({"rect":rect(item.rect),"normal":vec(item.direction).normalized()})

func vec(a: Array) -> Vector2: return Vector2(float(a[0]),float(a[1]))
func rect(a: Array) -> Rect2: return Rect2(float(a[0]),float(a[1]),float(a[2]),float(a[3]))

func step(world: TangleWorld, dt: float) -> void:
	for p in plates:
		var total := 0.0
		for body in world.bodies:
			if body.inv <= 0: continue
			# Require contact from above, not mere lateral overlap.
			if body.p.x + body.r > p.rect.position.x and body.p.x - body.r < p.rect.end.x and absf(body.p.y + body.r - p.rect.position.y) <= 5.0:
				total += 1.0 / body.inv
		p.weight = total
		signals[p.id] = total >= p.threshold
	for s in switches:
		var touched := false
		for body in world.bodies:
			if body.inv > 0 and world.circle_rect_push(body.p,body.r,s.rect).length_squared() > 0: touched = true
		if touched and not s.touching:
			if s.mode == "once":
				if not s.used: s.active = true
				s.used = true
			else: s.active = not s.active
		s.touching = touched
		signals[s.id] = s.active
	for item in logic:
		var value := true if item.get("op","all") == "all" else false
		for source in item.get("sources", []):
			if item.get("op","all") == "all": value = value and signals.get(source,false)
			else: value = value or signals.get(source,false)
		signals[item.id] = value
	for timer in timers:
		var source: bool = signals.get(timer.source,false)
		if source and not timer.previous: timer.elapsed = 0.0
		timer.previous = source
		if timer.elapsed >= 0:
			timer.elapsed += dt
			if timer.elapsed >= timer.delay + timer.duration: timer.elapsed = -1.0
		signals[timer.id] = timer.elapsed >= timer.delay and timer.elapsed >= 0
	for door in doors:
		var goal := 1.0 if signals.get(door.source,false) else 0.0
		var distance: float = door.offset.length()
		var next: float = move_toward(door.fraction,goal,door.speed * dt / maxf(distance,0.001))
		var proposed := Rect2(door.origin + door.offset * next,door.size)
		door.blocked = false
		if next != door.fraction and door_obstructed(world, proposed, door.index):
			door.blocked = true
		else:
			door.fraction = next
			world.walls[door.index] = proposed
	for binding in bindings:
		var active: bool = signals.get(binding.source,false)
		match binding.get("kind", ""):
			"fan":
				if int(binding.index) < world.fans.size(): world.fans[int(binding.index)].enabled = active
			"rotor":
				if int(binding.index) < world.bodies.size() and world.bodies[int(binding.index)].has("rotor"): world.bodies[int(binding.index)].rotor.enabled = active

# Liang-Barsky interval test against an axis-aligned rectangle.
func segment_overlap(a: Vector2, b: Vector2, area: Rect2) -> float:
	var delta := b-a
	var low := 0.0
	var high := 1.0
	for axis in 2:
		var origin: float = a[axis]
		var velocity: float = delta[axis]
		var minimum: float = area.position[axis]
		var maximum: float = area.end[axis]
		if absf(velocity) < 0.000001:
			if origin < minimum or origin > maximum: return -1.0
		else:
			var t1 := (minimum-origin)/velocity
			var t2 := (maximum-origin)/velocity
			low = maxf(low,minf(t1,t2))
			high = minf(high,maxf(t1,t2))
			if low > high: return -1.0
	return (high-low) * maxf(delta.length(),0.000001)

func segment_hits_rect(a: Vector2, b: Vector2, area: Rect2) -> bool:
	return segment_overlap(a,b,area) >= 0.0

func door_obstructed(world: TangleWorld, proposed: Rect2, wall_index: int) -> bool:
	var current: Rect2 = world.walls[wall_index]
	# The bounding union conservatively covers the entire translation for axis-aligned motion.
	var swept := current.merge(proposed)
	for body in world.bodies:
		if body.inv <= 0: continue
		var old_push := world.circle_rect_push(body.p,body.r,current).length()
		var next_push := world.circle_rect_push(body.p,body.r,proposed).length()
		if old_push > 0.001:
			if next_push > old_push + 0.001: return true
		elif swept.grow(body.r).has_point(body.p): return true
	for rope in world.ropes:
		if not rope.active: continue
		for i in rope.n:
			var a := world.point(rope,i)
			var b := world.point(rope,i+1)
			if not segment_hits_rect(a,b,swept.grow(world.ROPE_RADIUS)): continue
			var old_overlap := segment_overlap(a,b,current.grow(world.ROPE_RADIUS))
			var new_overlap := segment_overlap(a,b,proposed.grow(world.ROPE_RADIUS))
			if old_overlap < 0.0 or new_overlap > old_overlap + 0.001: return true
	return false
