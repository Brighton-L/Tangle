extends "res://scripts/game.gd"

const PROTOTYPES_PATH := "res://levels/physics_prototypes.json"
var prototype_index := 0
var prototype_data: Dictionary = {}

func _ready() -> void:
	scenario = "prototype_lab"
	reset_level()
	var previous := Button.new()
	previous.text = "◀ Test"
	previous.position = Vector2(520,10)
	previous.pressed.connect(func(): change_prototype(-1))
	add_child(previous)
	var next := Button.new()
	next.text = "Test ▶"
	next.position = Vector2(605,10)
	next.pressed.connect(func(): change_prototype(1))
	add_child(next)
	var menu := Button.new()
	menu.text = "Menu"
	menu.position = Vector2(735,10)
	menu.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/menu.tscn"))
	add_child(menu)

func data_list() -> Array:
	var file := FileAccess.open(PROTOTYPES_PATH,FileAccess.READ)
	if not file: return []
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	return parsed if parsed is Array else []

func change_prototype(direction: int) -> void:
	prototype_index = posmod(prototype_index+direction,data_list().size())
	reset_level()
	queue_redraw()

func reset_level() -> void:
	world = World.new()
	mechanisms = Mechanisms.new()
	selected_bodies.clear()
	active_ropes.clear()
	horizontal_input=0.0
	paused=false
	won=false
	failed=false
	goal_time=0.0
	var data := data_list()
	if prototype_index >= data.size(): return
	prototype_data=data[prototype_index]
	world.set_preset(prototype_data.get("preset","Snappy"))
	world.precise_segment_walls=prototype_data.get("precise_segment_walls",false)
	target=Levels.populate(world,prototype_data)
	for ri in prototype_data.ropes.size():
		if prototype_data.ropes[ri].has("initial_path"):
			var points:Array=[]
			for p in prototype_data.ropes[ri].initial_path:points.append(Levels.vec(p))
			var rope:Dictionary=world.ropes[ri]
			for i in range(1,rope.n):
				var position:=point_along_path(points,float(i)/rope.n)
				rope.p[i]=position
				rope.old[i]=position
	var g:Array=prototype_data.goal
	goal=Rect2(g[0]-g[2],g[1]-g[2],g[2]*2,g[2]*2)

func point_along_path(points:Array,t:float)->Vector2:
	var length:=0.0
	for i in range(points.size()-1):length+=points[i].distance_to(points[i+1])
	var remaining:=t*length
	for i in range(points.size()-1):
		var segment:float=points[i].distance_to(points[i+1])
		if remaining<=segment:return points[i].lerp(points[i+1],remaining/segment)
		remaining-=segment
	return points[-1]

func _physics_process(delta:float)->void:
	if paused or won or failed:return
	super._physics_process(delta)
	if failed:return
	var body:Dictionary=world.bodies[target]
	if body.p.distance_to(goal.get_center())<=body.r+goal.size.x*0.5:
		goal_time+=delta
		if goal_time>=0.2:won=true
	else:goal_time=0.0
	queue_redraw()

func _unhandled_input(event:InputEvent)->void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_BRACKETLEFT:
			change_prototype(-1)
			return
		if event.keycode==KEY_BRACKETRIGHT:
			change_prototype(1)
			return
	super._unhandled_input(event)

func _draw()->void:
	if world==null:return
	var font:=ThemeDB.fallback_font
	draw_circle(goal.get_center(),goal.size.x*0.5,Color(0.35,0.85,0.72,0.12))
	draw_arc(goal.get_center(),goal.size.x*0.5,0,TAU,48,Color("70dfbd"),2,true)
	for i in world.fans.size():
		var fan:Dictionary=world.fans[i]
		var phase:float=fan_visual_phases[i] if i<fan_visual_phases.size() else 0.0
		FanVisual.draw(self,fan.rect,fan.force,phase,fan.get("enabled",true))
	for body in world.bodies:
		if body.has("rail"): draw_line(body.rail[0],body.rail[1],Color("a7a5ce"),4,true)
	for pit in world.death_pits:
		draw_rect(pit,Color(0.8,0.2,0.25,0.22));draw_rect(pit,Color("ec686e"),false,2)
	for ramp in world.ramps:
		draw_colored_polygon(ramp,Color("35414d"));draw_polyline(PackedVector2Array([ramp[0],ramp[1],ramp[2],ramp[0]]),Color("52616d"),1,true)
	for wall in world.walls:
		draw_rect(wall,Color("35414d"))
		draw_rect(wall,Color("52616d"),false,1)
	for link in world.links:
		if not link.active: continue
		var a:Vector2=world.bodies[link.a].p
		var b:Vector2=world.bodies[link.b].p
		draw_line(a,b,Color("c4b7da"),6,true)
		if link.get("type","")=="actuator": LinkVisual.draw_actuator(self,a,b)
		if link.get("type","")=="stationary": LinkVisual.draw_stationary(self,a,b)
		if link.get("breakable",false): LinkVisual.draw_markings(self,a,b)
	for joint in world.sliding_joints:
		if not joint.active: continue
		var pos:Vector2=world.bodies[joint.body].p
		draw_arc(pos,world.bodies[joint.body].r+4,0,TAU,24,Color("66e2e4"),2,true)
	for ri in world.ropes.size():
		var rope:Dictionary=world.ropes[ri]
		if not rope.active:continue
		var points:=PackedVector2Array()
		for i in range(rope.n+1): points.append(world.point(rope,i))
		var load:float=clampf(rope.load/rope.force,0,1)
		var color:=Color("72d69e").lerp(Color("f0d36f"),minf(1,load*2)) if load<0.5 else Color("f0d36f").lerp(Color("ef7575"),(load-0.5)*2)
		if active_ropes.has(ri):draw_polyline(points,Color(0.72,0.9,1,0.35),6,true)
		draw_polyline(points,color,3,true)
	for i in world.bodies.size():
		var body:Dictionary=world.bodies[i]
		if i==target:draw_arc(body.p,body.r+5,0,TAU,40,Color("f8e7a5"),2,true)
		if selected_bodies.has(i):draw_arc(body.p,body.r+8,0,TAU,40,Color.WHITE,2,true)
		draw_circle(body.p,body.r,ObjectStyle.runtime_color(body))
	draw_string(font,Vector2(25,30),"PHYSICS PROTOTYPES · "+prototype_data.get("title",""),HORIZONTAL_ALIGNMENT_LEFT,-1,19,Color("e8f1f2"))
	draw_string(font,Vector2(25,52),"Click object · Shift-click add · W/S reel · A/D push · Space pause · R restart",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("aab9c1"))
	draw_string(font,Vector2(25,72),prototype_data.get("hint",""),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("aab9c1"))
	draw_string(font,Vector2(25,94),"L: Break attached breakable strings and links",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("aab9c1"))
	if failed:
		draw_string(font,Vector2(260,233),"FAILED · R restart",HORIZONTAL_ALIGNMENT_CENTER,280,18,Color("ff9a9d"))
	elif paused or won:
		var message:="COMPLETE · R restart · [ / ] switch" if won else "PAUSED · Space resume"
		draw_rect(Rect2(220,205,360,44),Color(0.04,0.07,0.08,0.9))
		draw_string(font,Vector2(240,233),message,HORIZONTAL_ALIGNMENT_CENTER,320,18,Color.WHITE)
