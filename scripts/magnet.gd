extends RefCounted

const DEFAULT_FORCE:=2500.0
const DEFAULT_RANGE:=180.0
const MAX_FORCE:=20000.0
const MAX_RANGE:=800.0

static func configure(body:Dictionary,definition:Dictionary)->void:
	body.magnetic=bool(definition.get("magnetic",false))
	if not definition.get("magnet",false) or body.inv<=0.0 or body.get("cap",false):return
	body.magnet=true
	body.magnetic=true
	body.magnet_force=float(definition.get("magnet_force",DEFAULT_FORCE))
	body.magnet_range=float(definition.get("magnet_range",DEFAULT_RANGE))
	body.magnet_start=float(definition.get("magnet_start",100.0))
	body.magnet_power=body.magnet_start
	body.magnet_min=float(definition.get("magnet_min",0.0))
	body.magnet_max=float(definition.get("magnet_max",100.0))
	body.magnet_speed=float(definition.get("magnet_speed",100.0))
	body.magnet_repulse_start=bool(definition.get("magnet_repulse",false))
	body.magnet_repulse=body.magnet_repulse_start

static func contribution(source:Dictionary,distance:float)->float:
	if not source.get("magnet",false) or float(source.get("magnet_power",0.0))<=0.0:return 0.0
	var radius:float=float(source.magnet_range)
	if distance>=radius:return 0.0
	var fraction:float=1.0-distance/radius
	var amount:float=minf(float(source.magnet_force),float(source.magnet_force)*float(source.magnet_power)/100.0)*fraction*fraction
	return -amount if source.get("magnet_repulse",false) else amount

# Returns force on a, along the vector from a toward b. Force on b is its negative.
static func pair_force(a:Dictionary,b:Dictionary)->Vector2:
	if a.get("cap",false) or b.get("cap",false):return Vector2.ZERO
	if not (a.get("magnet",false) or b.get("magnet",false)):return Vector2.ZERO
	if not (a.get("magnetic",false) or a.get("magnet",false)) or not (b.get("magnetic",false) or b.get("magnet",false)):return Vector2.ZERO
	var delta:Vector2=b.p-a.p
	var distance:float=delta.length()
	if distance<0.000001:return Vector2.ZERO
	var strength:float=contribution(a,distance)+contribution(b,distance)
	return delta/distance*strength

static func apply_forces(bodies:Array,dt:float)->void:
	var candidates:Array[int]=[]
	var sources:Array[int]=[]
	for i in bodies.size():
		var body:Dictionary=bodies[i]
		if body.get("cap",false):continue
		if body.get("magnet",false):sources.append(i);candidates.append(i)
		elif body.get("magnetic",false):candidates.append(i)
	if sources.is_empty():return
	for a_index in sources:
		var a:Dictionary=bodies[a_index]
		for b_index in candidates:
			if b_index==a_index:continue
			var b:Dictionary=bodies[b_index]
			if b.get("magnet",false) and b_index<a_index:continue
			var radius:float=maxf(float(a.magnet_range),float(b.magnet_range)) if b.get("magnet",false) else float(a.magnet_range)
			if a.p.distance_squared_to(b.p)>=radius*radius:continue
			var force:Vector2=pair_force(a,b)
			if force==Vector2.ZERO:continue
			if a.inv>0.0:a.v+=force*a.inv*dt
			if b.inv>0.0:b.v-=force*b.inv*dt

static func adjust_selected(bodies:Array,selected:Array[int],direction:float,dt:float)->void:
	if direction==0.0 or dt<=0.0:return
	var seen:Dictionary={}
	for index in selected:
		if seen.has(index) or index<0 or index>=bodies.size():continue
		seen[index]=true
		var body:Dictionary=bodies[index]
		if body.get("magnet",false):
			body.magnet_power=clampf(float(body.magnet_power)+direction*float(body.magnet_speed)*dt,float(body.magnet_min),float(body.magnet_max))
			if absf(body.magnet_power)<0.000001:body.magnet_power=0.0

static func toggle_selected(bodies:Array,selected:Array[int])->void:
	var seen:Dictionary={}
	for index in selected:
		if seen.has(index) or index<0 or index>=bodies.size():continue
		seen[index]=true
		var body:Dictionary=bodies[index]
		if body.get("magnet",false):body.magnet_repulse=not body.magnet_repulse

static func reset_selected(bodies:Array,selected:Array[int])->void:
	var seen:Dictionary={}
	for index in selected:
		if seen.has(index) or index<0 or index>=bodies.size():continue
		seen[index]=true
		var body:Dictionary=bodies[index]
		if body.get("magnet",false):body.magnet_power=body.magnet_start;body.magnet_repulse=body.magnet_repulse_start
