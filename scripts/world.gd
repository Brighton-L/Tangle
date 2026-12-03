class_name TangleWorld
extends RefCounted

const Terrain = preload("res://scripts/terrain.gd")
const RocketEngine = preload("res://scripts/rocket_engine.gd")
const Magnet = preload("res://scripts/magnet.gd")

# Coordinates are pixels; 100 pixels = one metre. Mass is kilograms and time seconds.
const PPM := 100.0
const GRAVITY := Vector2(0, 700)
const ITERATIONS := 6
const ROPE_RELAXATIONS := 4
const ROPE_RADIUS := 2.0
const DENSITY := 0.15 # kg per metre
const SPACING := 15.0
const EPS := 0.00001
const STICKY_CAPTURE_GAP := 2.0
const STICKY_DEFAULT_STRENGTH := 50000.0
const PRESETS := {
	"Snappy": {"reel_speed":200.0, "reel_force":8750.0, "push_force":700.0, "damping":0.9995}
}

var bodies: Array = []
var ropes: Array = []
var links: Array = []
var sliding_joints: Array = []
var pivots: Array = []
var actuator_step_dt := 1.0 / 60.0
var walls: Array = []
var ramps: Array = []
var death_pits: Array = []
var _ramp_bounds_for_step: Array = []
var _ramp_bounds_active := false
var components: Array = []
var suppressed := {}
var suppressed_body := {}
var events: Array = []
# Zones override gravity; fans specify force in kg·px/s², applied by mass.
var gravity_zones: Array = []
var fans: Array = []
var adhesives: Array = []
var moving_walls: Array = []
var one_way_gates: Array = []
var time := 0.0
# Opt-in segment-interior wall correction for prototypes that require reliable wrapping.
# The campaign continues using its original contact path.
var precise_segment_walls := false
var preset_name := "Snappy"
var tuning: Dictionary = PRESETS["Snappy"].duplicate()

func set_preset(_name: String) -> void:
	# Old level and custom-file preset names are accepted but always use Snappy.
	preset_name = "Snappy"
	tuning = PRESETS[preset_name].duplicate()
	for rope in ropes:
		rope.speed = tuning.reel_speed
		rope.force = tuning.reel_force

func add_cap(pos:Vector2)->int:
	var index:=add_body(pos,3.0,1.0,Color("d4c2fa"))
	bodies[index].cap=true
	return index

func link_has(link:Dictionary,modifier:String)->bool:
	if link.has("modifiers"):return link.modifiers.has(modifier)
	match modifier:
		"breakable":return link.get("breakable",false)
		"extendable":return link.get("type","")=="actuator"
		"stationary":return link.get("type","")=="stationary"
		"sliding":return false
		"passive":return false
	return false

func add_configured_link(a:int,b:int,length:float,modifiers:Array,minimum:float,maximum:float,speed:float,force:float,offset:Vector2)->int:
	var index:=add_link(a,b,length,modifiers.has("breakable"))
	var link:Dictionary=links[index]
	link.modifiers=modifiers.duplicate()
	link.min=minimum;link.max=maximum;link.speed=speed;link.force=force
	link.offset=offset;link.lambda=0.0;link.lambda_vector=Vector2.ZERO
	return index

func link_has_index(index:int,modifier:String)->bool:
	return link_has(links[index],modifier)

func add_body(pos: Vector2, radius: float, mass: float, color: Color, fixed := false) -> int:
	bodies.append({"p": pos, "old": pos, "v": Vector2.ZERO, "r": radius, "inv": 0.0 if fixed else 1.0 / mass, "color": color, "gravity": 1.0})
	components.append(bodies.size() - 1)
	return bodies.size() - 1

func add_rope(a: int, b: int, length: float, minimum: float, maximum: float) -> int:
	var count := maxi(2, ceili(maximum / SPACING))
	var points: Array = []
	var old: Array = []
	var pa: Vector2 = bodies[a].p
	var pb: Vector2 = bodies[b].p
	for i in range(count + 1):
		var t := float(i) / count
		var p := pa.lerp(pb, t) + Vector2(0, sin(t * PI) * maxf(0.0, length - pa.distance_to(pb)) * 0.35)
		points.append(p)
		old.append(p)
	ropes.append({"a": a, "b": b, "p": points, "old": old, "n": count, "length": length, "min": minimum, "max": maximum, "speed": tuning.reel_speed, "force": tuning.reel_force, "tension": 0.0, "load": 0.0, "active": true})
	rebuild_networks()
	return ropes.size() - 1

func add_link(a: int, b: int, length: float, breakable := false) -> int:
	links.append({"a":a,"b":b,"length":length,"active":true,"breakable":breakable})
	rebuild_networks()
	return links.size() - 1

func add_actuator(a: int, b: int, length: float, minimum: float, maximum: float, speed: float, force: float) -> int:
	var index := add_link(a, b, length)
	links[index].merge({"type":"actuator", "min":minimum, "max":maximum, "speed":speed, "force":force, "lambda":0.0}, true)
	return index

func add_stationary_link(a:int,b:int,offset:Vector2)->int:
	var index := add_link(a,b,offset.length())
	links[index].merge({"type":"stationary","offset":offset,"lambda_vector":Vector2.ZERO},true)
	return index

func add_sliding_joint(guide:int, body:int)->int:
	if guide < 0 or guide >= links.size() or body < 0 or body >= bodies.size(): return -1
	var link:Dictionary=links[guide]
	if not link.active or body == link.a or body == link.b: return -1
	sliding_joints.append({"guide":guide,"body":body,"active":true,"lambda_vector":Vector2.ZERO})
	rebuild_networks()
	return sliding_joints.size()-1

func pivot_angle(a:int,p:int,b:int)->float:
	var first:Vector2=bodies[a].p-bodies[p].p
	var second:Vector2=bodies[b].p-bodies[p].p
	return atan2(first.cross(second),first.dot(second))

func add_pivot(a:int,p:int,b:int,initial:float,speed:float,torque:float,minimum:float,maximum:float,limits:bool,passive:bool,breakable:bool)->int:
	if a==p or b==p or a==b or min(a,min(p,b))<0 or max(a,max(p,b))>=bodies.size():return -1
	if bodies[a].p.distance_squared_to(bodies[p].p)<EPS or bodies[b].p.distance_squared_to(bodies[p].p)<EPS:return -1
	var raw:=pivot_angle(a,p,b)
	var angle:=raw+TAU*roundf((initial-raw)/TAU)
	pivots.append({"a":a,"p":p,"b":b,"target":initial,"angle":angle,"last_raw":raw,"speed":speed,"torque":torque,"min":minimum,"max":maximum,"limits":limits,"passive":passive,"breakable":breakable,"active":true,"lambda":0.0})
	rebuild_networks()
	return pivots.size()-1

func break_pivot(index:int)->void:
	if index<0 or index>=pivots.size() or not pivots[index].active or not pivots[index].breakable:return
	var before:=components.duplicate()
	pivots[index].active=false
	rebuild_networks()
	_suppress_split_overlaps(before)

func rebuild_networks() -> void:
	components.resize(bodies.size())
	for i in bodies.size(): components[i] = i
	for rope in ropes + links:
		if rope.active:
			var x: int = components[rope.a]
			var y: int = components[rope.b]
			if x != y:
				for i in components.size():
					if components[i] == y: components[i] = x

# A slider and its intact guide form one connected collision network.
	for joint in sliding_joints:
		if not joint.active or joint.guide < 0 or joint.guide >= links.size() or not links[joint.guide].active: continue
		var x:int=components[links[joint.guide].a]
		var y:int=components[joint.body]
		if x!=y:
			for i in components.size():
				if components[i]==y:components[i]=x
	for pivot in pivots:
		if not pivot.active:continue
		for endpoint in [pivot.a,pivot.b]:
			var x:int=components[pivot.p]
			var y:int=components[endpoint]
			if x!=y:
				for i in components.size():
					if components[i]==y:components[i]=x

func break_rope(index: int) -> void:
	if not ropes[index].active: return
	# Existing overlaps after a split are ignored until the pair separates.
	var before := components.duplicate()
	ropes[index].active = false
	rebuild_networks()
	_suppress_split_overlaps(before)

# Links share the same component and post-split collision rules as ropes.
# They never break from forces: only explicitly breakable links may be removed.
func break_link(index: int) -> void:
	if not links[index].active or not link_has(links[index],"breakable"): return
	for bi in bodies.size():
		if bodies[bi].get("rocket",false) and int(bodies[bi].get("thrust_mount_link",-1))==index:
			RocketEngine.direction(bodies,bi,links)
	var before := components.duplicate()
	links[index].active = false
	for joint in sliding_joints:
		if joint.guide == index: joint.active = false
	rebuild_networks()
	_suppress_split_overlaps(before)

func _suppress_split_overlaps(before: Array) -> void:
	for ri in ropes.size():
		if not ropes[ri].active: continue
		for bi in bodies.size():
			if before[ropes[ri].a] == before[bi] and components[ropes[ri].a] != components[bi] and rope_overlaps_body(ropes[ri], bodies[bi]):
				suppressed_body["%d:%d" % [ri,bi]] = true
	for i in ropes.size():
		for j in range(i + 1, ropes.size()):
			if ropes[i].active and ropes[j].active and before[ropes[i].a] == before[ropes[j].a] and components[ropes[i].a] != components[ropes[j].a]:
				suppressed["%d:%d" % [i,j]] = true

func rope_overlaps_body(rope: Dictionary, body: Dictionary) -> bool:
	for i in rope.n:
		var a := point(rope,i)
		var d := point(rope,i+1)-a
		var t := clampf((body.p-a).dot(d)/maxf(EPS,d.length_squared()),0,1)
		if body.p.distance_to(a+d*t) < body.r + ROPE_RADIUS + 0.1: return true
	return false

func point_weight(rope: Dictionary, i: int) -> float:
	if i == 0: return bodies[rope.a].inv
	if i == rope.n: return bodies[rope.b].inv
	# Each interior particle represents one segment of deployed material.
	return 1.0 / maxf(0.002, DENSITY * rope.length / PPM / rope.n)

func point(rope: Dictionary, i: int) -> Vector2:
	if i == 0: return bodies[rope.a].p
	if i == rope.n: return bodies[rope.b].p
	return rope.p[i]

func old_point(rope: Dictionary, i: int) -> Vector2:
	if i == 0: return bodies[rope.a].old
	if i == rope.n: return bodies[rope.b].old
	return rope.old[i]

func move_point(rope: Dictionary, i: int, delta: Vector2) -> void:
	if i == 0: bodies[rope.a].p += delta
	elif i == rope.n: bodies[rope.b].p += delta
	else: rope.p[i] += delta

func acceleration_at(p: Vector2, inv_mass: float, gravity_scale := 1.0, buoyancy := 0.0) -> Vector2:
	var acceleration := gravity_at(p) * gravity_scale + Vector2(0, -buoyancy * inv_mass)
	for fan in fans:
		if fan.get("enabled",true) and fan.rect.has_point(p): acceleration += (fan.force * inv_mass).limit_length(1500.0)
	return acceleration

func gravity_at(p:Vector2)->Vector2:
	var gravity:=GRAVITY
	for zone in gravity_zones:
		if zone.rect.has_point(p):gravity=zone.gravity
	return gravity

func is_selected(selection: Variant, index: int) -> bool:
	return selection.has(index) if selection is Array else selection == index

func step(dt: float, selected: Variant, direction: float, selected_body: Variant = -1, horizontal := 0.0, pivot_direction := 0.0) -> void:
	events.clear()
	_ramp_bounds_for_step = ramp_collision_bounds()
	_ramp_bounds_active = true
	time += dt
	for moving in moving_walls:
		var offset: Vector2 = moving.offset
		walls[moving.index] = Rect2(moving.origin + offset * (0.5 - 0.5 * cos(time * moving.speed * TAU)), moving.size)
	for body in bodies:
		if body.has("rotor"):
			var rotor: Dictionary = body.rotor
			body.old = body.p
			rotor.angle = rotor.get("angle",rotor.phase) + (rotor.speed * dt if rotor.get("enabled",true) else 0.0)
			body.p = rotor.center + Vector2.RIGHT.rotated(rotor.angle) * rotor.radius
	for key in suppressed_body.keys():
		var ids: PackedStringArray = key.split(":")
		if not rope_overlaps_body(ropes[int(ids[0])], bodies[int(ids[1])]): suppressed_body.erase(key)
	Magnet.apply_forces(bodies,dt)
	for body_index in bodies.size():
		var body: Dictionary = bodies[body_index]
		body.old = body.p
		if body.inv > 0 and body.get("cap",false):
			# Caps have no external acceleration, but retain constraint-driven motion.
			body.p += body.v * dt
			continue
		if body.inv > 0:
			var player := Vector2(tuning.push_force * clampf(horizontal, -1.0, 1.0) * body.inv, 0.0) if is_selected(selected_body, body_index) else Vector2.ZERO
			body.v += (acceleration_at(body.p, body.inv, body.gravity, body.get("buoyancy", 0.0)) + player + RocketEngine.force(bodies,body_index,links)*body.inv) * dt
			body.p += body.v * dt
			if body.has("stuck_at"):
				var required: float = body.p.distance_to(body.stuck_at) / (body.inv * dt * dt)
				if required > body.get("sticky_strength", STICKY_DEFAULT_STRENGTH):
					body.erase("stuck_at")
					body.sticky_cooldown = 0.2
				else:
					body.p = body.stuck_at
					body.v = Vector2.ZERO
			if body.get("sticky_cooldown",0.0) > 0.0: body.sticky_cooldown = maxf(0.0,body.sticky_cooldown - dt)
	for ri in ropes.size():
		var rope: Dictionary = ropes[ri]
		if not rope.active: continue
		if is_selected(selected, ri) and direction != 0:
			var factor: float = 1.0 if direction > 0 else clampf(1.0 - rope.load / rope.force, 0.0, 1.0)
			# Faster commands can outrun the iterative force estimate. Limit shortening
			# when deployed material is substantially stretched, leaving time to converge.
			if direction < 0 and preset_name == "Snappy" and rope.get("type", "ordinary") != "elastic":
				var actual := 0.0
				for segment in rope.n: actual += point(rope,segment).distance_to(point(rope,segment+1))
				var tolerance: float = maxf(20.0,rope.length*0.15)
				factor = minf(factor,clampf((2.0*tolerance-(actual-rope.length))/tolerance,0.0,1.0))
			rope.reel_factor = factor
			rope.length = clampf(rope.length + direction * rope.speed * factor * dt, rope.min, rope.max)
		for i in range(1, rope.n):
			var p: Vector2 = rope.p[i]
			var velocity: Vector2 = (p - rope.old[i]) * tuning.damping
			rope.old[i] = p
			rope.p[i] = p + velocity + acceleration_at(p, point_weight(rope, i)) * dt * dt
		rope.tension = 0.0
		if rope.get("type", "ordinary") == "elastic":
			rope.lambdas = []
			rope.lambdas.resize(rope.n)
			rope.lambdas.fill(0.0)
	# Accumulated positional impulse is bounded per step, including all solver passes.
	actuator_step_dt = dt
	for link in links:
		if not link.active or not link_has(link,"extendable"): continue
		link.lambda = 0.0
		if direction != 0 and not link_has(link,"passive") and (is_selected(selected_body, link.a) or is_selected(selected_body, link.b)):
			link.length = clampf(link.length + direction * link.speed * dt, link.min, link.max)
	for link in links:
		if link_has(link,"stationary"):link.lambda_vector=Vector2.ZERO
	for joint in sliding_joints:joint.lambda_vector=Vector2.ZERO
	for pivot in pivots:
		if not pivot.active:continue
		pivot.lambda=0.0
		var raw:float=pivot_angle(pivot.a,pivot.p,pivot.b)
		if not pivot.get("automatic",false):
			pivot.angle+=wrapf(raw-float(pivot.last_raw),-PI,PI)
			pivot.last_raw=raw
		if pivot.get("automatic",false):
			if pivot_direction!=0.0 and (is_selected(selected_body,pivot.a) or is_selected(selected_body,pivot.p) or is_selected(selected_body,pivot.b)):
				pivot.rotation_speed=clampf(float(pivot.rotation_speed)+pivot_direction*float(pivot.rotation_accel)*dt,-float(pivot.rotation_ccw_max),float(pivot.rotation_cw_max))
		elif not pivot.passive and pivot_direction!=0.0 and (is_selected(selected_body,pivot.a) or is_selected(selected_body,pivot.p) or is_selected(selected_body,pivot.b)):
			pivot.target+=pivot_direction*pivot.speed*dt*(-1.0 if pivot.get("invert_rotation",false) else 1.0)
			if pivot.limits:pivot.target=clampf(pivot.target,pivot.min,pivot.max)
	# Lengths and body masses are fixed during the constraint passes. Cache their
	# weights once per step instead of recalculating them for every relaxation.
	var solver_weights: Array = []
	for rope in ropes:
		var inside_weight := 1.0 / maxf(0.002, DENSITY * rope.length / PPM / rope.n)
		var alpha: float = rope.get("compliance", 0.0003) * rope.n / (dt * dt) if rope.get("type", "ordinary") == "elastic" else 0.0
		solver_weights.append([bodies[rope.a].inv,bodies[rope.b].inv,inside_weight,alpha])
	for iteration in ITERATIONS:
		for relaxation in ROPE_RELAXATIONS:
			for ri in ropes.size():
				var rope: Dictionary = ropes[ri]
				if not rope.active: continue
				var rest: float = rope.length / rope.n
				var count: int = rope.n
				var points: Array = rope.p
				var first: Dictionary = bodies[rope.a]
				var last: Dictionary = bodies[rope.b]
				var weights: Array = solver_weights[ri]
				var is_elastic: bool = rope.get("type", "ordinary") == "elastic"
				for i in count:
					var pa:Vector2 = first.p if i == 0 else points[i]
					var pb:Vector2 = last.p if i + 1 == count else points[i+1]
					var d := pb-pa
					var dist := d.length()
					# Unilateral constraint: slack never pushes the endpoints apart.
					if dist <= rest or dist < EPS: continue
					var w1:float = weights[0] if i == 0 else weights[2]
					var w2:float = weights[1] if i + 1 == count else weights[2]
					if w1 + w2 <= EPS: continue
					var impulse := (dist - rest) / (w1 + w2)
					if is_elastic:
						# XPBD compliance, scaled per segment, with unilateral accumulated impulse.
						var alpha:float = weights[3]
						var previous: float = rope.lambdas[i]
						var next := maxf(0.0, previous + (dist - rest - alpha * previous) / (w1 + w2 + alpha))
						impulse = next - previous
						rope.lambdas[i] = next
					var correction: Vector2 = d / dist * impulse
					if i == 0: first.p += correction * w1
					else: points[i] += correction * w1
					if i + 1 == count: last.p -= correction * w2
					else: points[i+1] -= correction * w2
					rope.tension = maxf(rope.tension, absf(impulse) / (dt * dt))
		constrain_links()
		constrain_sliding_joints()
		constrain_pivots(dt)
		collide_bodies()
		collide_link_bodies()
		constrain_sliders()
		collide_rope_walls()
		collide_rope_bodies()
		collide_ropes()
		constrain_sliders()
		constrain_sticky(dt)
	for body in bodies:
		if body.inv > 0:
			# Contact capture is an inelastic attachment. Do not carry the
			# pre-contact impact velocity into the next step as a false pull.
			body.v = Vector2.ZERO if body.has("stuck_at") else (body.p - body.old) / dt * tuning.damping
	for pivot in pivots:
		if pivot.active and pivot.get("automatic",false):
			var raw:float=pivot_angle(pivot.a,pivot.p,pivot.b)
			var delta_angle:float=wrapf(raw-float(pivot.last_raw),-PI,PI)
			pivot.measured_speed=delta_angle/dt
			pivot.angle+=delta_angle
			pivot.last_raw=raw
	for ri in ropes.size():
		var rope: Dictionary = ropes[ri]
		if not rope.active: continue
		rope.load = lerpf(rope.load, rope.tension, 0.15)
	_ramp_bounds_active = false

func constrain_pivots(dt:float)->void:
	for pivot in pivots:
		if not pivot.active:continue
		var a:Dictionary=bodies[pivot.a]
		var center:Dictionary=bodies[pivot.p]
		var b:Dictionary=bodies[pivot.b]
		var u:Vector2=a.p-center.p
		var v:Vector2=b.p-center.p
		if u.length_squared()<EPS or v.length_squared()<EPS:continue
		var raw:float=atan2(u.cross(v),u.dot(v))
		var current:float=pivot.angle+wrapf(raw-float(pivot.last_raw),-PI,PI)
		var desired:float=pivot.angle+float(pivot.rotation_speed)*(-1.0 if pivot.get("invert_rotation",false) else 1.0)*dt if pivot.get("automatic",false) else clampf(current,pivot.min,pivot.max) if pivot.passive and pivot.limits else current if pivot.passive else pivot.target
		if pivot.limits and not pivot.get("automatic",false):desired=clampf(desired,pivot.min,pivot.max)
		var error:float=current-desired
		if absf(error)<0.000001:continue
		# Godot's orthogonal() turns clockwise in screen coordinates; the
		# angle derivative requires its opposite for the second arm.
		var ga:Vector2=u.orthogonal()/u.length_squared()
		var gb:Vector2=-v.orthogonal()/v.length_squared()
		var gp:Vector2=-ga-gb
		var weight:float=a.inv*ga.length_squared()+center.inv*gp.length_squared()+b.inv*gb.length_squared()
		if weight<EPS:continue
		var old_lambda:float=pivot.lambda
		var limit:float=pivot.torque*dt*dt
		pivot.lambda=clampf(old_lambda+error/weight,-limit,limit)
		var correction:float=pivot.lambda-old_lambda
		a.p-=ga*a.inv*correction
		center.p-=gp*center.inv*correction
		b.p-=gb*b.inv*correction

func constrain_links() -> void:
	for link in links:
		if not link.active:continue
		var a:Dictionary=bodies[link.a]
		var b:Dictionary=bodies[link.b]
		var d:Vector2=b.p-a.p
		var distance:=d.length()
		var weight:float=a.inv+b.inv
		if weight<EPS:continue
		var stationary:=link_has(link,"stationary")
		var extendable:=link_has(link,"extendable")
		var passive:=link_has(link,"passive")
		if stationary:
			var axis:Vector2=link.offset.normalized()
			if axis.length_squared()<EPS:continue
			var desired:Vector2=axis*(clampf(d.dot(axis),link.min,link.max) if passive else link.length)
			var old_vector:Vector2=link.lambda_vector
			var force:float=link.force if extendable and not passive else 20000.0
			var next_vector:Vector2=(old_vector+(d-desired)/weight).limit_length(force*actuator_step_dt*actuator_step_dt)
			var impulse_vector:Vector2=next_vector-old_vector
			link.lambda_vector=next_vector
			a.p+=impulse_vector*a.inv
			b.p-=impulse_vector*b.inv
			continue
		if distance<EPS:continue
		var error:float=distance-link.length
		if passive:error=distance-clampf(distance,link.min,link.max)
		var impulse:float=error/weight
		if extendable:
			var old_lambda:float=link.lambda
			var limit:float=(20000.0 if passive else link.force)*actuator_step_dt*actuator_step_dt
			link.lambda=clampf(old_lambda+impulse,-limit,limit)
			impulse=link.lambda-old_lambda
		var correction:Vector2=d/distance*impulse
		a.p+=correction*a.inv
		b.p-=correction*b.inv

# Optional capsule contact for links. Endpoint objects use the existing body
# collision path; the link interior shares a correction with both endpoints.
func collide_link_bodies() -> void:
	for link_index in links.size():
		var link:Dictionary=links[link_index]
		if not link.active or not link_has(link,"collide_with_objects"):continue
		var a:Dictionary=bodies[link.a]
		var b:Dictionary=bodies[link.b]
		for ci in bodies.size():
			if ci==link.a or ci==link.b:continue
			var attached_slider:=false
			for joint in sliding_joints:
				if joint.active and joint.guide==link_index and joint.body==ci:
					attached_slider=true
					break
			if attached_slider:continue
			var body:Dictionary=bodies[ci]
			if body.get("cap",false):continue
			var reach:float=body.r+3.0
			if body.p.x<minf(a.p.x,b.p.x)-reach or body.p.x>maxf(a.p.x,b.p.x)+reach or body.p.y<minf(a.p.y,b.p.y)-reach or body.p.y>maxf(a.p.y,b.p.y)+reach:continue
			var axis:Vector2=b.p-a.p
			if axis.length_squared()<EPS:continue
			var t:float=clampf((body.p-a.p).dot(axis)/axis.length_squared(),0.0,1.0)
			var delta:Vector2=body.p-a.p-axis*t
			var distance:float=delta.length()
			if distance>=reach:continue
			var wa:float=1.0-t
			var weight:float=body.inv+a.inv*wa*wa+b.inv*t*t
			if weight<EPS:continue
			var normal:Vector2=delta/distance if distance>EPS else axis.orthogonal().normalized()
			var correction:Vector2=normal*(reach-distance)/weight
			body.p+=correction*body.inv
			a.p-=correction*a.inv*wa
			b.p-=correction*b.inv*t

# Closest point on a finite guide. The barycentric gradients share reactions
# between the slider and both guide endpoints, including at either end stop.
func constrain_sliding_joints() -> void:
	for joint in sliding_joints:
		if not joint.active or joint.guide<0 or joint.guide>=links.size():continue
		var link:Dictionary=links[joint.guide]
		if not link.active:continue
		var a:Dictionary=bodies[link.a]
		var b:Dictionary=bodies[link.b]
		var c:Dictionary=bodies[joint.body]
		var axis:Vector2=b.p-a.p
		if axis.length_squared()<EPS:continue
		var t:float=clampf((c.p-a.p).dot(axis)/axis.length_squared(),0.0,1.0)
		var error:Vector2=c.p-(a.p+axis*t)
		var wa:float=1.0-t
		var weight:float=c.inv+a.inv*wa*wa+b.inv*t*t
		if weight<EPS:continue
		var old_lambda:Vector2=joint.lambda_vector
		var next:Vector2=(old_lambda+error/weight).limit_length(20000.0*actuator_step_dt*actuator_step_dt)
		var impulse:Vector2=next-old_lambda
		joint.lambda_vector=next
		c.p-=impulse*c.inv
		a.p+=impulse*a.inv*wa
		b.p+=impulse*b.inv*t

func constrain_sliders() -> void:
	for body in bodies:
		if not body.has("rail"): continue
		var a: Vector2 = body.rail[0]
		var b: Vector2 = body.rail[1]
		var axis := b - a
		var t := clampf((body.p - a).dot(axis) / maxf(EPS, axis.length_squared()), 0.0, 1.0)
		body.p = a + axis * t

func constrain_sticky(dt: float) -> void:
	for body in bodies:
		if not body.get("sticky",false) or body.inv <= 0: continue
		if body.has("stuck_at"):
			var required: float = body.p.distance_to(body.stuck_at) / (body.inv * dt * dt)
			if required > body.get("sticky_strength", STICKY_DEFAULT_STRENGTH):
				body.erase("stuck_at")
				body.sticky_cooldown = 0.2
			else: body.p = body.stuck_at
		elif body.get("sticky_cooldown",0.0) <= 0.0:
			for surface in adhesives:
				var capture := circle_rect_push(body.p,body.r+STICKY_CAPTURE_GAP,surface)
				if capture.length_squared() > EPS:
					var contact := circle_rect_push(body.p,body.r,surface)
					# Capture nearby approaches, but anchor at the actual collision
					# clearance so the next wall pass does not push the ball off.
					body.p += contact if contact.length_squared() > EPS else capture.normalized()*(capture.length()-STICKY_CAPTURE_GAP)
					body.stuck_at = body.p
					body.v = Vector2.ZERO
					break

func release_sticky(index:int)->bool:
	if index<0 or index>=bodies.size():return false
	var body:Dictionary=bodies[index]
	if not body.get("sticky",false) or not body.has("stuck_at"):return false
	body.erase("stuck_at")
	body.sticky_cooldown=0.2
	return true

# Conservative broad-phase bounds. Contacts still use the original narrow phase.
func ramp_collision_bounds() -> Array:
	var result: Array = []
	for ramp in ramps:
		var lo:Vector2 = ramp[0].min(ramp[1]).min(ramp[2])
		var hi:Vector2 = ramp[0].max(ramp[1]).max(ramp[2])
		var center:Vector2 = (ramp[0]+ramp[1]+ramp[2])/3.0
		var planes:Array = []
		for i in 3:
			var point_on_edge:Vector2 = ramp[i]
			var normal:Vector2 = (ramp[(i+1)%3]-point_on_edge).orthogonal().normalized()
			if normal.dot(center-point_on_edge)>0: normal = -normal
			planes.append([normal,normal.dot(point_on_edge)])
		result.append({"bounds":Rect2(lo,hi-lo),"planes":planes})
	return result

# A sweep is safely separated if both endpoints lie beyond the same expanded
# triangle face. A small tolerance retains near-boundary contacts.
func ramp_may_touch(a:Vector2,b:Vector2,radius:float,metadata:Dictionary) -> bool:
	if not swept_bounds_overlap(a,b,radius,metadata.bounds): return false
	for plane in metadata.planes:
		var normal:Vector2 = plane[0]
		if minf(a.dot(normal),b.dot(normal))-float(plane[1]) > radius+0.002: return false
	return true

# Every sampled position during the step lies in the convex hull of these four
# endpoints. A separating ramp face therefore safely rules out the segment.
func ramp_segment_may_touch(p0:Vector2,p1:Vector2,old0:Vector2,old1:Vector2,radius:float,metadata:Dictionary) -> bool:
	for plane in metadata.planes:
		var normal:Vector2 = plane[0]
		var distance:float = minf(minf(p0.dot(normal),p1.dot(normal)),minf(old0.dot(normal),old1.dot(normal)))-float(plane[1])
		if distance > radius+0.002: return false
	return true

func swept_bounds_overlap(a:Vector2,b:Vector2,radius:float,area:Rect2) -> bool:
	return not (maxf(a.x,b.x)+radius < area.position.x or minf(a.x,b.x)-radius > area.end.x or maxf(a.y,b.y)+radius < area.position.y or minf(a.y,b.y)-radius > area.end.y)

func collide_bodies() -> void:
	var ramp_bounds := _ramp_bounds_for_step if _ramp_bounds_active else ramp_collision_bounds()
	var moved_after_terrain := {}
	for i in bodies.size():
		var a: Dictionary = bodies[i]
		if a.inv > 0 and not a.get("cap",false):
			for wall in walls:
				if not swept_bounds_overlap(a.old,a.p,a.r,wall): continue
				sweep_body_wall(a,wall)
				a.p += circle_rect_push(a.p, a.r, wall)
			for ramp_index in ramps.size():
				var ramp:PackedVector2Array = ramps[ramp_index]
				if not ramp_may_touch(a.old,a.p,a.r,ramp_bounds[ramp_index]): continue
				# Resolve a pre-existing overlap without interpreting that repair as velocity.
				# This matters when a level starts with a circle partly inside a ramp.
				var embedded := Terrain.circle_push(a.old,a.r,ramp)
				if embedded.length_squared() > 0.0025:
					a.old += embedded
					a.p += embedded
				a.p = Terrain.sweep_circle(a.old,a.p,a.r,ramp)
				a.p += Terrain.circle_push(a.p,a.r,ramp)
			for gate in one_way_gates:
				resolve_gate_body(a,gate)
		for j in range(i + 1, bodies.size()):
			var b: Dictionary = bodies[j]
			if a.get("cap",false) or b.get("cap",false):continue
			var d: Vector2 = b.p - a.p
			var l := d.length()
			var w: float = a.inv + b.inv
			if l < a.r + b.r and w > EPS:
				var n := d / l if l > EPS else Vector2.RIGHT
				var c: Vector2 = n * (a.r + b.r - l) / w
				if a.inv > 0 and not moved_after_terrain.has(i): moved_after_terrain[i] = a.p
				a.p -= c * a.inv
				b.p += c * b.inv
	# A later body can push an earlier one into terrain after its terrain pass.
	# Recheck only those earlier bodies, sweeping from their last safe position.
	for index in moved_after_terrain:
		var body: Dictionary = bodies[index]
		var saved_old: Vector2 = body.old
		body.old = moved_after_terrain[index]
		for wall in walls:
			if not swept_bounds_overlap(body.old,body.p,body.r,wall): continue
			sweep_body_wall(body,wall)
			body.p += circle_rect_push(body.p,body.r,wall)
		for ramp_index in ramps.size():
			if not ramp_may_touch(body.old,body.p,body.r,ramp_bounds[ramp_index]): continue
			var ramp: PackedVector2Array = ramps[ramp_index]
			body.p = Terrain.sweep_circle(body.old,body.p,body.r,ramp)
			body.p += Terrain.circle_push(body.p,body.r,ramp)
		for gate in one_way_gates: resolve_gate_body(body,gate)
		body.old = saved_old

# Conservative swept-circle test against static axis-aligned walls.
# The radius-expanded box includes its square corners, so it may block early there.
func sweep_body_wall(body: Dictionary, wall: Rect2) -> void:
	var box := wall.grow(body.r)
	var start: Vector2 = body.old
	var finish: Vector2 = body.p
	if box.has_point(start): return
	var movement := finish-start
	var entry := 0.0
	var leave := 1.0
	var normal := Vector2.ZERO
	for axis in 2:
		var origin: float = start[axis]
		var v: float = movement[axis]
		if absf(v) < EPS:
			if origin < box.position[axis] or origin > box.end[axis]: return
			continue
		var t1: float = (box.position[axis]-origin)/v
		var t2: float = (box.end[axis]-origin)/v
		var near := minf(t1,t2)
		var far := maxf(t1,t2)
		if near > entry:
			entry = near
			normal = Vector2.ZERO
			normal[axis] = -signf(v)
		leave = minf(leave,far)
		if entry > leave: return
	if entry < 0 or entry > 1 or normal == Vector2.ZERO: return
	var contact := start + movement*entry
	var remainder := finish-contact
	body.p = contact + remainder - normal * minf(0.0,remainder.dot(normal))

func resolve_gate_body(body: Dictionary, gate: Dictionary) -> void:
	var normal: Vector2 = gate.normal
	var movement: Vector2 = body.p - body.old
	if movement.dot(normal) >= -EPS: return
	var r: Rect2 = gate.rect.grow(body.r)
	var old: Vector2 = body.old
	var p: Vector2 = body.p
	# Clamp at the entry face when crossing, including complete traversal in one tick.
	if absf(normal.x) > 0.999:
		var face: float = r.end.x if normal.x > 0 else r.position.x
		if (old.x-face)*normal.x >= 0 and (p.x-face)*normal.x < 0 and absf(movement.x) > EPS:
			var t := (face-old.x)/movement.x
			var y := old.y + movement.y*t
			if y >= r.position.y and y <= r.end.y:
				body.p.x = face
				return
	elif absf(normal.y) > 0.999:
		var face: float = r.end.y if normal.y > 0 else r.position.y
		if (old.y-face)*normal.y >= 0 and (p.y-face)*normal.y < 0 and absf(movement.y) > EPS:
			var t := (face-old.y)/movement.y
			var x := old.x + movement.x*t
			if x >= r.position.x and x <= r.end.x:
				body.p.y = face
				return
	body.p += circle_rect_push(body.p,body.r,gate.rect)

func circle_rect_push(p: Vector2, radius: float, rect: Rect2) -> Vector2:
	var q := p.clamp(rect.position, rect.end)
	var d := p - q
	var l := d.length()
	if l >= radius: return Vector2.ZERO
	if l > EPS: return d / l * (radius - l)
	var distances := [p.x - rect.position.x, rect.end.x - p.x, p.y - rect.position.y, rect.end.y - p.y]
	var k := 0
	for i in range(1, 4):
		if distances[i] < distances[k]: k = i
	var normals := [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]
	return normals[k] * (radius + distances[k])

func collide_rope_walls() -> void:
	var ramp_bounds := _ramp_bounds_for_step if _ramp_bounds_active else ramp_collision_bounds()
	for rope in ropes:
		if not rope.active: continue
		for i in rope.n:
			# If the entire swept segment is far from every obstacle, none of its
			# samples or the full-segment check can produce a correction.
			var p0 := point(rope,i)
			var p1 := point(rope,i+1)
			var old0 := old_point(rope,i)
			var old1 := old_point(rope,i+1)
			var lo := Vector2(minf(minf(p0.x,p1.x),minf(old0.x,old1.x))-ROPE_RADIUS,minf(minf(p0.y,p1.y),minf(old0.y,old1.y))-ROPE_RADIUS)
			var hi := Vector2(maxf(maxf(p0.x,p1.x),maxf(old0.x,old1.x))+ROPE_RADIUS,maxf(maxf(p0.y,p1.y),maxf(old0.y,old1.y))+ROPE_RADIUS)
			var possible := false
			for wall in walls:
				if hi.x >= wall.position.x and lo.x <= wall.end.x and hi.y >= wall.position.y and lo.y <= wall.end.y:
					possible = true
					break
			if not possible:
				for metadata in ramp_bounds:
					var bounds:Rect2 = metadata.bounds
					if hi.x >= bounds.position.x and lo.x <= bounds.end.x and hi.y >= bounds.position.y and lo.y <= bounds.end.y and ramp_segment_may_touch(p0,p1,old0,old1,ROPE_RADIUS,metadata):
						possible = true
						break
			if not possible:
				for gate in one_way_gates:
					var bounds: Rect2 = gate.rect
					if hi.x >= bounds.position.x and lo.x <= bounds.end.x and hi.y >= bounds.position.y and lo.y <= bounds.end.y:
						possible = true
						break
			if not possible: continue
			# Sample segment endpoints and midpoint; this is discrete, not swept collision detection.
			for t in [0.0, 0.5, 1.0]:
				var p := point(rope, i).lerp(point(rope, i + 1), t)
				for wall in walls:
					if p.x+ROPE_RADIUS < wall.position.x or p.x-ROPE_RADIUS > wall.end.x or p.y+ROPE_RADIUS < wall.position.y or p.y-ROPE_RADIUS > wall.end.y: continue
					var push := circle_rect_push(p, ROPE_RADIUS, wall)
					resolve_segment(rope, i, t, push)
				for ramp_index in ramps.size():
					var ramp:PackedVector2Array = ramps[ramp_index]
					var current := point(rope,i).lerp(point(rope,i+1),t)
					var previous := old_point(rope,i).lerp(old_point(rope,i+1),t)
					if not ramp_may_touch(previous,current,ROPE_RADIUS,ramp_bounds[ramp_index]): continue
					var swept := Terrain.sweep_circle(previous,current,ROPE_RADIUS,ramp)
					resolve_segment(rope,i,t,swept-current)
					current = point(rope,i).lerp(point(rope,i+1),t)
					resolve_segment(rope,i,t,Terrain.circle_push(current,ROPE_RADIUS,ramp))
				for gate in one_way_gates:
					var previous := old_point(rope,i).lerp(old_point(rope,i+1),t)
					if (p-previous).dot(gate.normal) < -EPS:
						var probe := {"p":p,"old":previous,"r":ROPE_RADIUS}
						resolve_gate_body(probe,gate)
						resolve_segment(rope,i,t,probe.p-p)
			# Test the complete segment, including narrow triangles between sample points.
			for ramp_index in ramps.size():
				var ramp:PackedVector2Array = ramps[ramp_index]
				var a := point(rope,i)
				var b := point(rope,i+1)
				if not ramp_may_touch(a,b,ROPE_RADIUS,ramp_bounds[ramp_index]): continue
				var interval := Terrain.segment_polygon_interval(a,b,ramp)
				if interval.x >= 0 and interval.y-interval.x > 0.00001:
					var t := (interval.x+interval.y)*0.5
					resolve_segment(rope,i,t,Terrain.circle_push(a.lerp(b,t),ROPE_RADIUS,ramp))
			if precise_segment_walls:
				for wall in walls:
					resolve_segment_wall(rope,i,wall)

func segment_box_interval(a: Vector2,b: Vector2,rect: Rect2) -> Vector2:
	var delta := b-a
	var low := 0.0
	var high := 1.0
	for axis in 2:
		var v: float = delta[axis]
		if absf(v) < EPS:
			if a[axis] < rect.position[axis] or a[axis] > rect.end[axis]: return Vector2(-1,-1)
			continue
		var t1: float = (rect.position[axis]-a[axis])/v
		var t2: float = (rect.end[axis]-a[axis])/v
		low = maxf(low,minf(t1,t2))
		high = minf(high,maxf(t1,t2))
		if low > high: return Vector2(-1,-1)
	return Vector2(low,high)

func resolve_segment_wall(rope: Dictionary,i: int,wall: Rect2) -> void:
	var a := point(rope,i)
	var b := point(rope,i+1)
	var bounds := Rect2(Vector2(minf(a.x,b.x),minf(a.y,b.y)),Vector2(absf(a.x-b.x),absf(a.y-b.y))).grow(ROPE_RADIUS)
	if not bounds.intersects(wall,true): return
	var interval := segment_box_interval(a,b,wall.grow(ROPE_RADIUS))
	if interval.x < 0: return
	var t := (interval.x+interval.y)*0.5
	var correction := circle_rect_push(a.lerp(b,t),ROPE_RADIUS,wall)
	resolve_segment(rope,i,t,correction)

func resolve_segment(rope: Dictionary, i: int, t: float, push: Vector2) -> void:
	if push.length_squared() < EPS: return
	var w1 := point_weight(rope, i) * (1.0 - t)
	var w2 := point_weight(rope, i + 1) * t
	var denom := w1 * (1.0 - t) + w2 * t
	if denom < EPS: return
	move_point(rope, i, push * w1 / denom)
	move_point(rope, i + 1, push * w2 / denom)

func collide_rope_bodies() -> void:
	for ri in ropes.size():
		var rope: Dictionary = ropes[ri]
		if not rope.active: continue
		var bounds_valid := false
		var lo := Vector2.ZERO
		var hi := Vector2.ZERO
		for bi in bodies.size():
			if components[bi] == components[rope.a] or suppressed_body.has("%d:%d" % [ri,bi]): continue
			var body: Dictionary = bodies[bi]
			if body.get("cap",false):continue
			# Reuse bounds until a contact actually moves this rope.
			if not bounds_valid:
				lo = point(rope,0)
				hi = lo
				for pi in range(1,rope.n+1):
					var p := point(rope,pi)
					lo = lo.min(p)
					hi = hi.max(p)
				bounds_valid = true
			var reach:float = body.r+ROPE_RADIUS
			if body.p.x < lo.x-reach or body.p.x > hi.x+reach or body.p.y < lo.y-reach or body.p.y > hi.y+reach: continue
			for i in rope.n:
				var a := point(rope, i)
				var b := point(rope, i + 1)
				if body.p.x < minf(a.x,b.x)-reach or body.p.x > maxf(a.x,b.x)+reach or body.p.y < minf(a.y,b.y)-reach or body.p.y > maxf(a.y,b.y)+reach: continue
				var ab := b - a
				var t := clampf((body.p - a).dot(ab) / maxf(EPS, ab.length_squared()), 0.0, 1.0)
				var d: Vector2 = body.p - a.lerp(b, t)
				var l := d.length()
				var depth: float = body.r + ROPE_RADIUS - l
				if depth <= 0: continue
				var n := d / l if l > EPS else Vector2.UP
				var wr := point_weight(rope, i) * (1-t)*(1-t) + point_weight(rope, i+1)*t*t
				var total: float = wr + body.inv
				if total <= EPS: continue
				body.p += n * depth * body.inv / total
				resolve_segment(rope, i, t, -n * depth * wr / total)
				bounds_valid = false

func collide_ropes() -> void:
	# No cross-network rope contact is possible when fewer than two networks have ropes.
	var first_component := -1
	var multiple := false
	for rope in ropes:
		if not rope.active: continue
		var component: int = components[rope.a]
		if first_component < 0: first_component = component
		elif component != first_component:
			multiple = true
			break
	if not multiple and suppressed.is_empty(): return
	# Grid buckets provide a broad phase; segment pairs are checked once per iteration.
	var grid := {}
	var checked := {}
	for ri in ropes.size():
		var rope: Dictionary = ropes[ri]
		if not rope.active: continue
		for si in rope.n:
			var a := point(rope, si)
			var b := point(rope, si+1)
			var lo := Vector2i(floori((minf(a.x,b.x)-4)/32), floori((minf(a.y,b.y)-4)/32))
			var hi := Vector2i(floori((maxf(a.x,b.x)+4)/32), floori((maxf(a.y,b.y)+4)/32))
			for x in range(lo.x, hi.x+1):
				for y in range(lo.y, hi.y+1):
					var key := Vector2i(x,y)
					if not grid.has(key): grid[key] = []
					for entry in grid[key]:
						var rj: int = entry.x
						var sj: int = entry.y
						if components[rope.a] == components[ropes[rj].a]: continue
						var pair := Vector4i(rj,sj,ri,si)
						if checked.has(pair): continue
						checked[pair] = true
						var suppress_key := "%d:%d" % [rj,ri]
						if suppressed.has(suppress_key): continue
						segment_contact(ropes[rj], sj, rope, si)
					grid[key].append(Vector2i(ri,si))
	# Suppression lasts until entire ropes have separated.
	for key in suppressed.keys():
		var ids: PackedStringArray = key.split(":")
		var r1: Dictionary = ropes[int(ids[0])]
		var r2: Dictionary = ropes[int(ids[1])]
		# A disjoint pair of whole-rope bounds proves separation without an
		# otherwise quadratic segment-by-segment scan.
		var lo1 := point(r1,0)
		var hi1 := lo1
		for i in range(1,r1.n+1):
			var p := point(r1,i)
			lo1 = lo1.min(p)
			hi1 = hi1.max(p)
		var lo2 := point(r2,0)
		var hi2 := lo2
		for i in range(1,r2.n+1):
			var p := point(r2,i)
			lo2 = lo2.min(p)
			hi2 = hi2.max(p)
		var margin := ROPE_RADIUS*2.0
		if hi1.x+margin < lo2.x or hi2.x+margin < lo1.x or hi1.y+margin < lo2.y or hi2.y+margin < lo1.y:
			suppressed.erase(key)
			continue
		var overlap := false
		for i in r1.n:
			for j in r2.n:
				var closest := closest_segments(point(r1,i),point(r1,i+1),point(r2,j),point(r2,j+1))
				if closest[2] < ROPE_RADIUS * 2.0:
					overlap = true
					break
			if overlap: break
		if not overlap: suppressed.erase(key)

func closest_segments(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> Array:
	var u := b-a
	var v := d-c
	var w := a-c
	var aa := u.dot(u)
	var bb := u.dot(v)
	var cc := v.dot(v)
	var dd := u.dot(w)
	var ee := v.dot(w)
	var den := aa*cc-bb*bb
	var s := clampf((bb*ee-cc*dd)/den,0,1) if absf(den)>EPS else 0.0
	var t := clampf((bb*s+ee)/maxf(cc,EPS),0,1)
	s = clampf((bb*t-dd)/maxf(aa,EPS),0,1)
	return [s,t,(a+u*s-c-v*t).length()]

func segment_contact(r1: Dictionary, i: int, r2: Dictionary, j: int) -> void:
	var c := closest_segments(point(r1,i),point(r1,i+1),point(r2,j),point(r2,j+1))
	var s: float = c[0]
	var t: float = c[1]
	var dist: float = c[2]
	if dist >= ROPE_RADIUS*2: return
	var delta := point(r2,j).lerp(point(r2,j+1),t)-point(r1,i).lerp(point(r1,i+1),s)
	var n := delta / dist if dist > EPS else (point(r1,i+1)-point(r1,i)).orthogonal().normalized()
	var w1 := point_weight(r1,i)*(1-s)*(1-s)+point_weight(r1,i+1)*s*s
	var w2 := point_weight(r2,j)*(1-t)*(1-t)+point_weight(r2,j+1)*t*t
	if w1+w2 < EPS: return
	var depth := ROPE_RADIUS*2-dist
	resolve_segment(r1,i,s,-n*depth*w1/(w1+w2))
	resolve_segment(r2,j,t,n*depth*w2/(w1+w2))
