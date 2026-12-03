extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var p = root.get_node("Progress")
	p.current_level = 24
	p.save_path = "/tmp/tangle-two-weights.json"
	p.completed.clear()
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.selected_bodies.append(2)
	Input.action_press("ui_right")
	for tick in 400: g._physics_process(1.0/120)
	Input.action_release("ui_right")
	var left: bool = g.mechanisms.signals.get("left",false)
	var closed: bool = not g.mechanisms.signals.get("both",false)
	g.selected_bodies.clear()
	g.selected_bodies.append(3)
	Input.action_press("ui_left")
	for tick in 400: g._physics_process(1.0/120)
	Input.action_release("ui_left")
	var right: bool = g.mechanisms.signals.get("right",false)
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
	var done: bool = g.won and p.completed.has(24)
	g.reset_level()
	var reset: bool = g.mechanisms.doors[0].fraction == 0 and not g.mechanisms.signals.get("both",false)
	print("left=%s closed=%s right=%s opened=%s goal=%s reset=%s" % [left,closed,right,opened,done,reset])
	var ok := left and closed and right and opened and done and reset
	print("%s Two Weights" % ("PASS" if ok else "FAIL"))
	g.queue_free()
	if FileAccess.file_exists(p.save_path): DirAccess.remove_absolute(p.save_path)
	quit(0 if ok else 1)
