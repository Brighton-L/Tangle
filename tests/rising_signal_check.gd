extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var p = root.get_node("Progress")
	p.current_level = 25
	p.save_path = "/tmp/tangle-rising-test.json"
	p.completed.clear()
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.selected_bodies.append(2)
	Input.action_press("ui_left")
	for tick in 600:
		g._physics_process(1.0/120)
		if g.mechanisms.signals.get("safety",false): break
	Input.action_release("ui_left")
	var safety: bool = g.mechanisms.signals.get("safety",false)
	Input.action_press("ui_right")
	for tick in 650: g._physics_process(1.0/120)
	Input.action_release("ui_right")
	var plate: bool = g.mechanisms.signals.get("power",false)
	var triggered: bool = g.mechanisms.signals.get("exit",false)
	for tick in 900:
		if triggered: break
		g._physics_process(1.0/120)
		triggered = g.mechanisms.signals.get("exit",false)
	for tick in 240: g._physics_process(1.0/120)
	var opened: bool = g.mechanisms.doors[0].fraction >= 0.98
	g.selected_bodies.clear()
	g.selected_bodies.append(g.target)
	Input.action_press("ui_right")
	Input.action_press("ui_down")
	for tick in 1200:
		g._physics_process(1.0/120)
		if g.won: break
	Input.action_release("ui_right")
	Input.action_release("ui_down")
	var done: bool = g.won and p.completed.has(25)
	print("plate=%s switch=%s opened=%s goal=%s target=%s" % [plate,triggered,opened,done,g.world.bodies[g.target].p])
	g.reset_level()
	var reset: bool = not g.mechanisms.switches[1].active and g.mechanisms.doors[0].fraction == 0
	var ok := safety and plate and triggered and opened and done and reset
	print("%s Rising Signal" % ("PASS" if ok else "FAIL"))
	g.queue_free()
	if FileAccess.file_exists(p.save_path): DirAccess.remove_absolute(p.save_path)
	quit(0 if ok else 1)
