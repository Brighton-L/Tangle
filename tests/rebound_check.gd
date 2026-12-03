extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var p = root.get_node("Progress")
	p.current_level = 32
	p.save_path = "/tmp/tangle-rebound.json"
	p.completed.clear()
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.selected_bodies.append(g.target)
	Input.action_press("ui_right")
	var maxx := 0.0
	for tick in 1200:
		if tick == 100:
			Input.action_release("ui_right")
			Input.action_press("ui_up")
		if tick == 180: Input.action_release("ui_up")
		g._physics_process(1.0/120)
		maxx=maxf(maxx,g.world.bodies[g.target].p.x)
		if tick%120==0: print("%.1f %s" % [tick/120.0,g.world.bodies[g.target].p])
		if g.won: break
	Input.action_release("ui_right")
	Input.action_release("ui_up")
	var done: bool = g.won and p.completed.has(32) and maxx >= 353.0
	print("%s Rebound maxx=%.1f goal=%s" % ["PASS" if done else "FAIL",maxx,done])
	g.reset_level()
	var reset: bool = not g.won and g.world.bodies[g.target].p.is_equal_approx(Vector2(300,300)) and g.selected_bodies.is_empty()
	print("%s rebound restart" % ("PASS" if reset else "FAIL"))
	done = done and reset
	g.queue_free()
	if FileAccess.file_exists(p.save_path): DirAccess.remove_absolute(p.save_path)
	quit(0 if done else 1)
