extends SceneTree
const Mechanisms=preload("res://scripts/mechanisms.gd")
var index:=0
func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	index=int(args[0]) if not args.is_empty() else 0
	call_deferred("run")
func run()->void:
	var progress=root.get_node("Progress")
	var completed_before:Array=progress.completed.duplicate(true)
	var achievements_before:Array=progress.achievements.duplicate(true)
	var g=load("res://scenes/physics_prototypes.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.prototype_index=index
	g.reset_level()
	var initial_goal:bool=g.world.bodies[g.target].p.distance_to(g.goal.get_center())<=g.world.bodies[g.target].r+g.goal.size.x/2
	var stage:=false
	var touched:=false
	var segment_crossings:=0
	var m:=Mechanisms.new()
	var tick_count:=0
	if index==0:
		for tick in 180:
			g._physics_process(1.0/120)
			if g.world.rope_overlaps_body(g.world.ropes[0],g.world.bodies[g.target]):touched=true
		var old_mid:Vector2=g.world.point(g.world.ropes[0],int(g.world.ropes[0].n/2))
		g.select_at(g.world.bodies[1].p)
		Input.action_press("ui_up")
		for tick in 800:
			g._physics_process(1.0/120)
			tick_count=tick
			if g.world.rope_overlaps_body(g.world.ropes[0],g.world.bodies[g.target]):touched=true
			if g.won:break
		Input.action_release("ui_up")
		stage=touched and old_mid.distance_to(g.world.point(g.world.ropes[0],int(g.world.ropes[0].n/2)))>15 and g.world.components[0]!=g.world.components[g.target]
	elif index==1:
		var start_y:float=g.world.bodies[g.target].p.y
		g.select_at(g.world.bodies[0].p)
		Input.action_press("ui_left")
		for tick in 900:
			g._physics_process(1.0/120)
			tick_count=tick
			var rope:Dictionary=g.world.ropes[0]
			for i in rope.n:
				if m.segment_overlap(g.world.point(rope,i),g.world.point(rope,i+1),g.world.walls[3].grow(-0.1))>=0:segment_crossings+=1
			if g.won:break
		Input.action_release("ui_left")
		stage=start_y-g.world.bodies[g.target].p.y>20 and g.world.bodies[0].p.x<230 and segment_crossings==0
	else:
		g.select_at(g.world.bodies[g.target].p)
		Input.action_press("ui_right")
		var contact_ticks:=0
		var min_along:=1.0
		var max_along:=0.0
		var launched:=false
		for tick in 600:
			if tick==60:Input.action_release("ui_right")
			g._physics_process(1.0/120)
			tick_count=tick
			var rope:Dictionary=g.world.ropes[0]
			var nearest:=INF
			var along:=0.0
			for i in rope.n:
				var a:Vector2=g.world.point(rope,i)
				var d:Vector2=g.world.point(rope,i+1)-a
				var t:=clampf((g.world.bodies[g.target].p-a).dot(d)/maxf(0.00001,d.length_squared()),0,1)
				var dist:float=g.world.bodies[g.target].p.distance_to(a+d*t)
				if dist<nearest:
					nearest=dist
					along=(i+t)/rope.n
			if nearest<=g.world.bodies[g.target].r+2.5:
				contact_ticks+=1
				min_along=minf(min_along,along)
				max_along=maxf(max_along,along)
			elif contact_ticks>10 and nearest>40:launched=true
			if g.won:break
		Input.action_release("ui_right")
		stage=contact_ticks>10 and max_along-min_along>0.15 and launched and g.world.components[0]!=g.world.components[g.target]
		print("deflector contact_ticks=%d span=%.2f left_rope=%s"%[contact_ticks,max_along-min_along,launched])
	var completed:bool=g.won
	var unchanged:bool=progress.completed==completed_before and progress.achievements==achievements_before
	var position:Vector2=g.world.bodies[g.target].p
	g.reset_level()
	var reset:bool=not g.won and g.selected_bodies.is_empty()
	print("%s %s initial=%s physical_stage=%s goal=%s reset=%s save_unchanged=%s t=%.2fs final=%s crossings=%d"%["PASS" if not initial_goal and stage and completed and unchanged and reset else "FAIL",g.prototype_data.title,initial_goal,stage,completed,reset,unchanged,tick_count/120.0,position,segment_crossings])
	g.queue_free()
	quit(0 if not initial_goal and stage and completed and unchanged and reset else 1)
