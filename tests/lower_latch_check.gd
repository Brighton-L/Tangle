extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var p = root.get_node("Progress")
	p.current_level = 27
	p.save_path = "/tmp/tangle-latch.json"
	p.completed.clear()
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.selected_bodies.append(3)
	Input.action_press("ui_down")
	for tick in 650: g._physics_process(1.0/120)
	var plate: bool = g.mechanisms.signals.get("plate",false)
	var door: bool = g.mechanisms.doors[0].fraction > 0.98
	g.selected_bodies.clear()
	g.selected_bodies.append(g.target)
	Input.action_press("ui_right")
	for tick in 1400:
		g._physics_process(1.0/120)
		if g.won: break
	Input.action_release("ui_right")
	Input.action_release("ui_down")
	var done: bool = g.won and p.completed.has(27)
	print("plate=%s door=%s goal=%s target=%s" % [plate,door,done,g.world.bodies[g.target].p])
	g.reset_level()
	var reset: bool = g.mechanisms.doors[0].fraction == 0 and not g.mechanisms.signals.get("plate",false)
	var ok := plate and door and done and reset
	print("%s Lower the Latch" % ("PASS" if ok else "FAIL"))
	g.queue_free()
	if FileAccess.file_exists(p.save_path): DirAccess.remove_absolute(p.save_path)
	quit(0 if ok else 1)
