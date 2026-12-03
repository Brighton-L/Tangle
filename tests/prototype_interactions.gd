extends SceneTree
const World=preload("res://scripts/world.gd")
const Mechanisms=preload("res://scripts/mechanisms.gd")
var which:="ramp"
func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():which=args[0]
	match which:
		"ramp": ramp()
		"pulley": pulley(true)
		"pulley_baseline": pulley(false)
		"deflector": deflector(false)
		"deflector_input": deflector(true)

func ramp()->void:
	var w:=World.new()
	var left:=w.add_body(Vector2(180,200),8,1,Color.WHITE,true)
	var carrier:=w.add_body(Vector2(600,300),14,1,Color.CORNFLOWER_BLUE)
	w.bodies[carrier].rail=[Vector2(600,100),Vector2(600,340)]
	var ceiling:=w.add_body(Vector2(600,60),8,1,Color.WHITE,true)
	var gold:=w.add_body(Vector2(300,150),15,1,Color.GOLD)
	w.add_rope(left,carrier,440,420,480)
	w.add_rope(ceiling,carrier,240,60,300)
	var contact:=false
	var best:=INF
	var initial_shape:=Vector2.ZERO
	var start_x:=0.0
	var last_x:=0.0
	var different:bool=w.components[gold]!=w.components[left]
	var moving_contacts:=0
	var start_vx:=0.0
	var end_vx:=0.0
	for tick in 720:
		w.step(1.0/120,[0,1] if tick>=180 and tick<420 else [],-1)
		var rope:Dictionary=w.ropes[0]
		var distance:=INF
		for i in rope.n:
			var a:=w.point(rope,i)
			var delta:=w.point(rope,i+1)-a
			var t:=clampf((w.bodies[gold].p-a).dot(delta)/maxf(World.EPS,delta.length_squared()),0,1)
			distance=minf(distance,w.bodies[gold].p.distance_to(a+delta*t))
		best=minf(best,distance)
		if distance <= w.bodies[gold].r+World.ROPE_RADIUS+0.5:
			contact=true
			if tick>=180 and tick<420:moving_contacts+=1
		if tick==179:
			initial_shape=w.point(rope,int(rope.n/2))
			start_x=w.bodies[gold].p.x
			start_vx=w.bodies[gold].v.x
		if tick==419:
			last_x=w.bodies[gold].p.x
			end_vx=w.bodies[gold].v.x
		if tick%120==0:print("ramp %.1f ball=%s carrier=%s distance=%.2f"%[tick/120.0,w.bodies[gold].p,w.bodies[carrier].p,distance])
	var shape:float=w.point(w.ropes[0],int(w.ropes[0].n/2)).distance_to(initial_shape)
	print("ramp: separate=%s contact=%s moving_contact_ticks=%d closest=%.2f midpoint_change=%.1f gold_delta=%.1f vx=%.1f -> %.1f"%[different,contact,moving_contacts,best,shape,last_x-start_x,start_vx,end_vx])
	quit(0 if different and contact and moving_contacts>10 and shape>15 and absf(last_x-start_x)>20 and start_vx*end_vx<0 else 1)

func polyline_point(points: Array, t: float) -> Vector2:
	var total:=0.0
	for i in range(points.size()-1): total+=points[i].distance_to(points[i+1])
	var remaining:=t*total
	for i in range(points.size()-1):
		var length:float=points[i].distance_to(points[i+1])
		if remaining<=length:return points[i].lerp(points[i+1],remaining/length)
		remaining-=length
	return points[-1]

func pulley(precise: bool)->void:
	var w:=World.new()
	w.precise_segment_walls=precise
	w.set_preset("Snappy")
	var driver:=w.add_body(Vector2(260,260),16,3,Color.CORNFLOWER_BLUE)
	var load:=w.add_body(Vector2(500,260),16,0.2,Color.GOLD)
	w.bodies[driver].rail=[Vector2(80,260),Vector2(260,260)]
	w.bodies[load].rail=[Vector2(500,100),Vector2(500,400)]
	w.walls=[Rect2(0,420,800,30),Rect2(350,180,60,240)]
	var path: Array=[Vector2(260,260),Vector2(345,175),Vector2(415,175),Vector2(500,260)]
	var ri:=w.add_rope(driver,load,360,260,400)
	var rope:Dictionary=w.ropes[ri]
	for i in range(1,rope.n):
		rope.p[i]=polyline_point(path,float(i)/rope.n)
		rope.old[i]=rope.p[i]
	var nearest_initial := 0
	var nearest_final := 0
	var initial_distance := INF
	for i in rope.n+1:
		var distance:float=w.point(rope,i).distance_to(Vector2(350,180))
		if distance<initial_distance:
			initial_distance=distance
			nearest_initial=i
	var start_y:float=w.bodies[load].p.y
	var start_x:float=w.bodies[driver].p.x
	var worst:=0.0
	var segment_penetrations:=0
	var max_overlap:=0.0
	var m:=Mechanisms.new()
	var min_y:=start_y
	var finite:=true
	for tick in 600:
		w.step(1.0/120,[],0,[driver],-1)
		for i in range(1,rope.n):
			worst=maxf(worst,w.circle_rect_push(w.point(rope,i),World.ROPE_RADIUS,w.walls[1]).length())
		for i in rope.n:
			var overlap:=m.segment_overlap(w.point(rope,i),w.point(rope,i+1),w.walls[1].grow(-0.1))
			if overlap>=0.0:
				segment_penetrations+=1
				max_overlap=maxf(max_overlap,overlap)
		if not w.bodies[load].p.is_finite():finite=false
		min_y=minf(min_y,w.bodies[load].p.y)
		if tick%120==0:print("pulley %.1f driver=%s load=%s tension=%.1f"%[tick/120.0,w.bodies[driver].p,w.bodies[load].p,rope.load])
	var final_distance := INF
	for i in rope.n+1:
		var distance:float=w.point(rope,i).distance_to(Vector2(350,180))
		if distance<final_distance:
			final_distance=distance
			nearest_final=i
	print("corner particle index %d -> %d, distance %.2f -> %.2f" % [nearest_initial,nearest_final,initial_distance,final_distance])
	var dx:float=start_x-w.bodies[driver].p.x
	print("pulley: driver_dx=%.1f load_rise=%.1f end=%s max_particle_penetration=%.2f segment_crossings=%d max_overlap=%.2f finite=%s"%[dx,start_y-min_y,w.bodies[load].p,worst,segment_penetrations,max_overlap,finite])
	quit(0 if finite and dx>30 and start_y-min_y>20 and worst<2.5 and segment_penetrations==0 else 1)

func deflector(use_input: bool)->void:
	var w:=World.new()
	if use_input: w.set_preset("Snappy")
	var a:=w.add_body(Vector2(220,220),8,1,Color.WHITE,true)
	var b:=w.add_body(Vector2(560,300),8,1,Color.WHITE,true)
	var ball:=w.add_body(Vector2(230,120),14,1,Color.GOLD)
	if not use_input: w.bodies[ball].v=Vector2(300,0)
	w.add_rope(a,b,360,350,380)
	var touched:=false
	var released:=false
	var min_t:=1.0
	var max_t:=0.0
	var vy_before:=0.0
	var vy_after:=0.0
	var count:=0
	for tick in 900:
		if tick==20:vy_before=w.bodies[ball].v.y
		w.step(1.0/120,[],0,[ball] if use_input and tick<60 else [],1 if use_input and tick<60 else 0)
		var rope:Dictionary=w.ropes[0]
		var nearest:=INF
		var along:=0.0
		for i in rope.n:
			var p:=w.point(rope,i)
			var delta:=w.point(rope,i+1)-p
			var t:=clampf((w.bodies[ball].p-p).dot(delta)/maxf(World.EPS,delta.length_squared()),0,1)
			var dist:float=w.bodies[ball].p.distance_to(p+delta*t)
			if dist<nearest:
				nearest=dist
				along=(i+t)/rope.n
		if nearest<=w.bodies[ball].r+World.ROPE_RADIUS+0.5:
			touched=true
			count+=1
			min_t=minf(min_t,along)
			max_t=maxf(max_t,along)
		elif touched and count>10 and nearest>40 and not released:
			released=true
			vy_after=w.bodies[ball].v.y
			print("released at %.2f p=%s v=%s"%[tick/120.0,w.bodies[ball].p,w.bodies[ball].v])
		if released and tick>300:break
		if tick%120==0:print("deflector %.1f p=%s v=%s distance=%.1f along=%.2f"%[tick/120.0,w.bodies[ball].p,w.bodies[ball].v,nearest,along])
	print("deflector: separate=%s contact_ticks=%d span=%.2f released=%s vy_before=%.1f vy_after=%.1f"%[w.components[ball]!=w.components[a],count,max_t-min_t,released,vy_before,vy_after])
	quit(0 if count>10 and max_t-min_t>0.15 and released else 1)
