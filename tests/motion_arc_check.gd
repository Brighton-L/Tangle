extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var p = root.get_node("Progress")
	p.save_path = "/tmp/tangle-arc-test.json"
	p.current_level = 28
	p.completed.clear()
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.selected_bodies.append(g.target)
	Input.action_press("ui_right")
	for tick in 1200:
		if tick == 72: Input.action_press("ui_up")
		if tick == 144: Input.action_release("ui_right")
		if tick == 168: Input.action_release("ui_up")
		g._physics_process(1.0/120)
		if tick % 60 == 0: print("t=%.1f p=%s v=%s rope=%.1f" % [tick/120.0,g.world.bodies[g.target].p,g.world.bodies[g.target].v,g.world.ropes[0].length])
		if g.won: break
	Input.action_release("ui_right")
	Input.action_release("ui_up")
	print("%s arc reached actual completion; target %s" % ["PASS" if g.won else "FAIL",g.world.bodies[g.target].p])
	var won: bool = g.won and p.completed.has(28)
	g.reset_level()
	var reset: bool = not g.won and g.world.bodies[g.target].p.is_equal_approx(Vector2(260,300)) and g.selected_bodies.is_empty()
	print("%s arc restart restores starting state" % ["PASS" if reset else "FAIL"])
	g.queue_free()
	if FileAccess.file_exists(p.save_path): DirAccess.remove_absolute(p.save_path)
	quit(0 if won and reset else 1)
