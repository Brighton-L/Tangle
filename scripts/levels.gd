extends RefCounted

const ObjectStyle = preload("res://scripts/object_style.gd")
const WorldTerrain = preload("res://scripts/terrain.gd")
const AdjustableBuoyancy = preload("res://scripts/adjustable_buoyancy.gd")
const RocketEngine = preload("res://scripts/rocket_engine.gd")
const Magnet = preload("res://scripts/magnet.gd")
const PATH := "res://levels/levels.json"

static func all() -> Array:
	var file := FileAccess.open(PATH, FileAccess.READ)
	if file == null: return []
	var data: Variant = JSON.parse_string(file.get_as_text())
	return data if data is Array else []

static func vec(v: Array) -> Vector2:
	return Vector2(float(v[0]), float(v[1]))

# Pits that cross y=420 cut the built-in floor; other pits are nonsolid regions.
static func base_walls(pits:Array) -> Array:
	var gaps:Array=[]
	for pit in pits:
		if pit[1]<=420 and pit[1]+pit[3]>420:
			var lo:=clampf(float(pit[0]),0,800)
			var hi:=clampf(float(pit[0]+pit[2]),0,800)
			if hi>lo:gaps.append(Vector2(lo,hi))
	if gaps.is_empty():return [Rect2(0,420,800,30),Rect2(-20,0,20,450),Rect2(800,0,20,450)]
	gaps.sort_custom(func(a,b):return a.x<b.x)
	var result:Array=[]
	var cursor:=0.0
	for gap in gaps:
		if gap.x>cursor:result.append(Rect2(cursor,420,gap.x-cursor,30))
		cursor=maxf(cursor,gap.y)
	if cursor<800:result.append(Rect2(cursor,420,800-cursor,30))
	result.append(Rect2(-20,0,20,450));result.append(Rect2(800,0,20,450))
	return result

static func populate(world: TangleWorld, data: Dictionary) -> int:
	world.walls = base_walls(data.get("death_pits",[]))
	for pit in data.get("death_pits",[]): world.death_pits.append(Rect2(pit[0],pit[1],pit[2],pit[3]))
	for ramp in data.get("ramps",[]): world.ramps.append(world.Terrain.ramp_polygon(vec(ramp.a),vec(ramp.b)))
	for w in data.get("walls", []): world.walls.append(Rect2(w[0],w[1],w[2],w[3]))
	for a in data.get("adhesives", []):
		var rect := Rect2(a[0],a[1],a[2],a[3])
		world.adhesives.append(rect)
		world.walls.append(rect)
	for m in data.get("moving_walls", []):
		var rect: Array = m.rect
		var wall := Rect2(rect[0],rect[1],rect[2],rect[3])
		world.moving_walls.append({"index":world.walls.size(),"origin":wall.position,"size":wall.size,"offset":vec(m.offset),"speed":float(m.get("speed",0.25))})
		world.walls.append(wall)
	var target := -1
	for b in data.bodies:
		var is_target: bool = b.get("target", false)
		var color := ObjectStyle.definition_color(b)
		var index := world.add_cap(vec(b.p)) if b.get("cap",false) else world.add_body(vec(b.p),float(b.get("r",8)),float(b.get("mass",1)),color,b.get("fixed",false))
		world.bodies[index].buoyancy = float(b.get("buoyancy",0.0))
		AdjustableBuoyancy.configure(world.bodies[index],b)
		RocketEngine.configure(world.bodies[index],b)
		Magnet.configure(world.bodies[index],b)
		world.bodies[index].light = b.get("light",false)
		world.bodies[index].sticky = b.get("sticky",false)
		world.bodies[index].sticky_strength = float(b.get("sticky_strength",world.STICKY_DEFAULT_STRENGTH))
		if b.has("rotor"):
			var r: Dictionary = b.rotor
			var center := vec(r.center)
			var radius: float = r.radius
			var phase: float = r.get("phase",0.0)
			world.bodies[index].rotor = {"center":center,"radius":radius,"phase":phase,"speed":float(r.get("speed",1.0))}
			world.bodies[index].p = center + Vector2.RIGHT.rotated(phase)*radius
			world.bodies[index].old = world.bodies[index].p
		if b.has("rail"): world.bodies[index].rail = [vec(b.rail[0]),vec(b.rail[1])]
		if is_target: target = index
	for r in data.ropes:
		var ri := world.add_rope(r.a,r.b,r.length,r.min,r.max)
		world.ropes[ri].type = r.get("type", "ordinary")
		world.ropes[ri].reelable = r.get("reelable", true)
		world.ropes[ri].compliance = float(r.get("compliance",0.0003))
		world.ropes[ri].break_force = float(r.get("break_force",1500))
		world.ropes[ri].break_delay = float(r.get("break_delay",0.3))
	for link in data.get("links", []):
		var modifiers:Array=link.get("modifiers",[]).duplicate()
		if not link.has("modifiers"):
			if link.get("breakable",false):modifiers.append("breakable")
			if link.get("type","")=="actuator":modifiers.append("extendable")
			if link.get("type","")=="stationary":modifiers.append("stationary")
		for joint in data.get("sliding_joints",[]):
			if int(joint.get("guide",-1))==world.links.size() and not modifiers.has("sliding"):modifiers.append("sliding")
		var offset:=vec(link.offset) if link.has("offset") else vec(data.bodies[link.b].p)-vec(data.bodies[link.a].p)
		world.add_configured_link(link.a,link.b,link.length,modifiers,float(link.get("min",maxf(1.0,link.length*0.4))),float(link.get("max",link.length*1.5)),float(link.get("speed",100.0)),float(link.get("force",8750.0)),offset)
	for bi in world.bodies.size():
		if not world.bodies[bi].get("rocket",false):continue
		if int(world.bodies[bi].get("thrust_mount_link",-1))<0 and int(world.bodies[bi].get("thrust_reference",-1))<0 and not data.bodies[bi].get("thrust_mount_cleared",false):
			for li in world.links.size():
				var link:Dictionary=world.links[li]
				if int(link.a)==bi or int(link.b)==bi:
					RocketEngine.set_definition_mount(world.bodies,world.links,bi,li)
					break
		RocketEngine.direction(world.bodies,bi,world.links)
	for joint in data.get("sliding_joints", []):
		if joint is Dictionary: world.add_sliding_joint(int(joint.get("guide",-1)),int(joint.get("body",-1)))
	for pivot in data.get("pivots",[]):
		if pivot is Dictionary:
			var torque:float=float(pivot.get("torque",1000000.0))
			if not pivot.has("torque_version") and is_equal_approx(torque,20000.0):torque=1000000.0
			var pivot_index:int=world.add_pivot(int(pivot.a),int(pivot.p),int(pivot.b),float(pivot.get("angle",0.0)),float(pivot.get("speed",1.0)),torque,float(pivot.get("min",-PI)),float(pivot.get("max",PI)),bool(pivot.get("limits",false)),bool(pivot.get("passive",false)),bool(pivot.get("breakable",false)))
			if pivot_index>=0:world.pivots[pivot_index].invert_rotation=bool(pivot.get("invert_rotation",false))
			if pivot_index>=0 and pivot.get("automatic",false):
				world.pivots[pivot_index].automatic=true
				world.pivots[pivot_index].rotation_start=float(pivot.get("rotation_start",1.0))
				world.pivots[pivot_index].rotation_speed=world.pivots[pivot_index].rotation_start
				world.pivots[pivot_index].rotation_cw_max=float(pivot.get("rotation_cw_max",3.0))
				world.pivots[pivot_index].rotation_ccw_max=float(pivot.get("rotation_ccw_max",3.0))
				world.pivots[pivot_index].rotation_accel=float(pivot.get("rotation_accel",1.0))
				world.pivots[pivot_index].measured_speed=0.0
	for f in data.get("fans", []):
		var rect: Array = f.rect
		world.fans.append({"rect":Rect2(rect[0],rect[1],rect[2],rect[3]),"force":vec(f.force)})
	for z in data.get("gravity_zones", []):
		var rect: Array = z.rect
		world.gravity_zones.append({"rect":Rect2(rect[0],rect[1],rect[2],rect[3]),"gravity":vec(z.gravity)})
	return target
