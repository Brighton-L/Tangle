extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var p = root.get_node("Progress")
	p.save_path = "/tmp/tangle-return-test.json"
	p.current_level = 29
	p.completed.clear()
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.selected_bodies.append(g.target)
	Input.action_press("ui_left")
	var x_min := 1000.0
	var reached_after_release := false
	for tick in 1200:
		if tick == 90: Input.action_release("ui_left")
		g._physics_process(1.0/120)
		x_min = minf(x_min,g.world.bodies[g.target].p.x)
		if tick % 60 == 0: print("t %.1f p=%s v=%s" % [tick/120.0,g.world.bodies[g.target].p,g.world.bodies[g.target].v])
		if g.won:
			reached_after_release = tick > 90
			break
	Input.action_release("ui_left")
	print("%s elastic return: min x=%.1f goal=%s" % ["PASS" if reached_after_release else "FAIL",x_min,reached_after_release])
	var completed: bool = reached_after_release and p.completed.has(29)
	g.reset_level()
	var reset: bool = not g.won and g.world.bodies[g.target].p.is_equal_approx(Vector2(260,260)) and g.selected_bodies.is_empty()
	print("%s elastic restart restores starting state" % ["PASS" if reset else "FAIL"])
	g.queue_free()
	if FileAccess.file_exists(p.save_path): DirAccess.remove_absolute(p.save_path)
	quit(0 if completed and reset else 1)
