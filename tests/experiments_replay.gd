extends SceneTree
var index := 0
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	index = int(args[0]) if not args.is_empty() else 0
	call_deferred("run")
func run() -> void:
	var p = root.get_node("Progress")
	p.save_path = "/tmp/tangle-experiment-progression.json"
	p.completed = [0]
	var g = load("res://scenes/experimental_lab.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.experiment_index = index
	g.reset_level()
	var dwell_start: bool = g.world.bodies[g.target].p.distance_to(g.goal.get_center()) <= g.world.bodies[g.target].r+g.goal.size.x*0.5
	var stage := false
	var stage2 := false
	var max_penetration := 0.0
	if index == 0:
		g.selected_bodies.append(g.target)
		Input.action_press("ui_right")
		for tick in 72: g._physics_process(1.0/120)
		Input.action_press("ui_up")
		for tick in 95:
			g._physics_process(1.0/120)
			if g.won: break
		stage = g.world.ropes[0].length < 209
		var before: float = g.world.ropes[0].length
		Input.action_release("ui_up")
		Input.action_release("ui_right")
		for tick in 1000:
			if g.won: break
			g._physics_process(1.0/120)
			if tick == 5: stage2 = g.world.ropes[0].length > before
	elif index == 1:
		g.selected_bodies.append(0)
		Input.action_press("ui_up")
		for tick in 100: g._physics_process(1.0/120)
		Input.action_release("ui_up")
		stage = g.world.ropes[0].length < 40 and g.world.ropes[1].length < 40
		g.selected_bodies.append(1)
		g.selected_bodies.append(2)
		Input.action_press("ui_right")
		for tick in 1400:
			g._physics_process(1.0/120)
			for body in g.world.bodies:
				for wall in g.world.walls.slice(3):
					max_penetration=maxf(max_penetration,g.world.circle_rect_push(body.p,body.r,wall).length())
			if tick%240==0: print("Squeeze t=%.1f target=%s bodies=%s,%s" % [tick/120.0,g.world.bodies[0].p,g.world.bodies[1].p,g.world.bodies[2].p])
			if g.world.bodies[0].p.x > 430 and g.world.bodies[1].p.x > 430 and g.world.bodies[2].p.x > 430: stage2=true
			if g.won: break
		Input.action_release("ui_right")
	else:
		g.selected_bodies.append(3)
		Input.action_press("ui_down")
		Input.action_press("ui_right")
		for tick in 360: g._physics_process(1.0/120)
		Input.action_release("ui_down")
		Input.action_release("ui_right")
		stage = g.world.bodies[3].p.x > 500
		g.selected_bodies.clear()
		g.selected_bodies.append(g.target)
		Input.action_press("ui_down")
		Input.action_press("ui_right")
		for tick in 1400:
			g._physics_process(1.0/120)
			if tick%240==0: print("Interlock t=%.1f target=%s barrier=%s" % [tick/120.0,g.world.bodies[g.target].p,g.world.bodies[3].p])
			if g.world.bodies[g.target].p.x > 360: stage2=true
			if g.won: break
		Input.action_release("ui_down")
		Input.action_release("ui_right")
	var done: bool = g.won
	var untouched: bool = p.completed == [0] and not FileAccess.file_exists(p.save_path)
	print("experiment=%s initial=%s stage=%s stage2=%s completion=%s progress_unchanged=%s max_wall_penetration=%.2f target=%s" % [g.experiment_data.title,dwell_start,stage,stage2,done,untouched,max_penetration,g.world.bodies[g.target].p])
	g.reset_level()
	var reset: bool = not g.won and g.selected_bodies.is_empty()
	print("%s experiment %d reset=%s" % ["PASS" if not dwell_start and stage and stage2 and done and untouched and reset else "FAIL",index,reset])
	g.queue_free()
	quit(0 if not dwell_start and stage and stage2 and done and untouched and reset else 1)
