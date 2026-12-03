extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var p = root.get_node("Progress")
	p.current_level = 33
	p.save_path = "/tmp/tangle-split-level.json"
	p.completed.clear()
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.selected_bodies.append(g.target)
	Input.action_press("ui_up")
	for tick in 600:
		g._physics_process(1.0/120)
		if not g.world.ropes[0].active: break
	Input.action_release("ui_up")
	var split: bool = not g.world.ropes[0].active and g.world.components[0] != g.world.components[1]
	g.selected_bodies.clear()
	g.selected_bodies.append(2)
	Input.action_press("ui_right")
	for tick in 450: g._physics_process(1.0/120)
	var switch: bool = g.mechanisms.signals.get("switch",false)
	g.selected_bodies.clear()
	g.selected_bodies.append(g.target)
	for tick in 1200:
		g._physics_process(1.0/120)
		if g.won: break
	Input.action_release("ui_right")
	var done: bool = g.won and p.completed.has(33)
	print("position=%s door=%.2f" % [g.world.bodies[g.target].p,g.mechanisms.doors[0].fraction])
	g.reset_level()
	var reset: bool = g.world.ropes[0].active and not g.mechanisms.switches[0].active
	var ok := split and switch and done and reset
	print("%s The Split break=%s switch=%s goal=%s reset=%s" % ["PASS" if ok else "FAIL",split,switch,done,reset])
	g.queue_free()
	if FileAccess.file_exists(p.save_path): DirAccess.remove_absolute(p.save_path)
	quit(0 if ok else 1)
