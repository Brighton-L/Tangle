extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var p = root.get_node("Progress")
	p.current_level = 26
	p.save_path = "/tmp/tangle-westbound.json"
	p.completed.clear()
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.selected_bodies.append(2)
	Input.action_press("ui_left")
	for tick in 450: g._physics_process(1.0/120)
	Input.action_release("ui_left")
	var triggered: bool = g.mechanisms.signals.get("unlock",false)
	var opened: bool = g.mechanisms.doors[0].fraction >= 0.98
	g.selected_bodies.clear()
	g.selected_bodies.append(g.target)
	Input.action_press("ui_left")
	Input.action_press("ui_down")
	var crossed := false
	for tick in 1500:
		g._physics_process(1.0/120)
		if g.world.bodies[g.target].p.x < 475: crossed = true
		if g.won: break
	Input.action_release("ui_left")
	Input.action_release("ui_down")
	var completed: bool = g.won and p.completed.has(26)
	print("switch=%s door=%s gate-crossed=%s goal=%s pos=%s" % [triggered,opened,crossed,completed,g.world.bodies[g.target].p])
	g.reset_level()
	var reset: bool = not g.mechanisms.switches[0].active and g.mechanisms.doors[0].fraction == 0
	var ok := triggered and opened and crossed and completed and reset
	print("%s Westbound" % ("PASS" if ok else "FAIL"))
	g.queue_free()
	if FileAccess.file_exists(p.save_path): DirAccess.remove_absolute(p.save_path)
	quit(0 if ok else 1)
