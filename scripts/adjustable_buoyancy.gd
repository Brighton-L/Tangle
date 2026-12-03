extends RefCounted
const RocketEngine=preload("res://scripts/rocket_engine.gd")

const DEFAULT_BASE := 1000.0
const MAX_PERCENT := 2000.0
const MAX_SPEED := 2000.0

static func configure(body:Dictionary,definition:Dictionary)->void:
	if not definition.get("adjustable_buoyancy",false):return
	if body.inv<=0.0 or body.get("cap",false):return
	body.adjustable_buoyancy=true
	body.buoyancy_base=float(definition.get("buoyancy",DEFAULT_BASE))
	body.buoyancy_percent=float(definition.get("buoyancy_start",100.0))
	body.buoyancy_start=body.buoyancy_percent
	body.buoyancy_min=float(definition.get("buoyancy_min",0.0))
	body.buoyancy_max=float(definition.get("buoyancy_max",500.0))
	body.buoyancy_speed=float(definition.get("buoyancy_speed",100.0))
	body.buoyancy=body.buoyancy_base*body.buoyancy_percent/100.0

static func adjust_selected(bodies:Array,selected:Array[int],direction:float,delta:float)->void:
	if direction==0.0 or delta<=0.0:return
	for index in selected:
		if index<0 or index>=bodies.size():continue
		var body:Dictionary=bodies[index]
		if not body.get("adjustable_buoyancy",false) or body.inv<=0.0 or body.get("cap",false):continue
		body.buoyancy_percent=clampf(float(body.buoyancy_percent)+direction*float(body.buoyancy_speed)*delta,float(body.buoyancy_min),float(body.buoyancy_max))
		body.buoyancy=float(body.buoyancy_base)*float(body.buoyancy_percent)/100.0

static func reset_selected(bodies:Array,selected:Array[int])->void:
	var seen:Dictionary={}
	for index in selected:
		if seen.has(index) or index<0 or index>=bodies.size():continue
		seen[index]=true
		var body:Dictionary=bodies[index]
		if not body.get("adjustable_buoyancy",false) or body.inv<=0.0 or body.get("cap",false):continue
		body.buoyancy_percent=body.buoyancy_start
		body.buoyancy=float(body.buoyancy_base)*float(body.buoyancy_percent)/100.0

# Balance the vertical gravity, buoyancy, and rocket terms in world.step.
# Fans, contacts and constraints with the environment are external supports.
static func neutral_selected(world:TangleWorld,selected:Array[int])->void:
	var groups:Dictionary={}
	var seen:Dictionary={}
	for index in selected:
		if seen.has(index) or index<0 or index>=world.bodies.size():continue
		seen[index]=true
		var body:Dictionary=world.bodies[index]
		if body.inv<=0.0 or body.get("cap",false):continue
		var component:int=world.components[index]
		if not groups.has(component):groups[component]=[]
		if body.get("adjustable_buoyancy",false):groups[component].append({"body":index,"key":"buoyancy_percent","coefficient":float(body.buoyancy_base)/100.0,"min":float(body.buoyancy_min),"max":float(body.buoyancy_max)})
		if body.get("rocket",false):
			var vertical:float=-RocketEngine.direction(world.bodies,index,world.links).y*float(body.thrust_max)/100.0
			if absf(vertical)>0.001:groups[component].append({"body":index,"key":"throttle_percent","coefficient":vertical,"min":float(body.throttle_min),"max":float(body.throttle_max)})
	for component in groups:
		var controls:Array=groups[component]
		if controls.is_empty():continue
		var weight:=0.0
		var upward:=0.0
		for index in world.bodies.size():
			if world.components[index]!=component:continue
			var body:Dictionary=world.bodies[index]
			if body.inv<=0.0 or body.get("cap",false) or body.has("rotor"):continue
			weight+=world.gravity_at(body.p).y*float(body.get("gravity",1.0))/body.inv
			upward+=float(body.get("buoyancy",0.0))-RocketEngine.force(world.bodies,index,world.links).y
		for rope in world.ropes:
			if not rope.active or world.components[rope.a]!=component:continue
			var particle_mass:float=maxf(0.002,world.DENSITY*float(rope.length)/world.PPM/int(rope.n))
			for particle in range(1,int(rope.n)):
				weight+=world.gravity_at(rope.p[particle]).y*particle_mass
		var needed:float=weight-upward
		if absf(needed)<0.00001:continue
		var room:=0.0
		var upward_needed:bool=needed>0.0
		for control in controls:
			var body:Dictionary=world.bodies[control.body]
			var bound:float=control.max if upward_needed==(control.coefficient>0.0) else control.min
			room+=absf((bound-float(body[control.key]))*float(control.coefficient))
		if room<=0.00001:continue
		var fraction:float=clampf(absf(needed)/room,0.0,1.0)
		for control in controls:
			var body:Dictionary=world.bodies[control.body]
			var bound:float=control.max if upward_needed==(control.coefficient>0.0) else control.min
			body[control.key]=lerpf(float(body[control.key]),bound,fraction)
			if control.key=="buoyancy_percent":body.buoyancy=float(body.buoyancy_base)*float(body.buoyancy_percent)/100.0
