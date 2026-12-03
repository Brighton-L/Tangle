extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var p = root.get_node("Progress")
	p.current_level = 22
	p.save_path = "/tmp/tangle-double-key.json"
	p.completed.clear()
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.selected_bodies.append(2)
	Input.action_press("ui_right")
	for tick in 600:
		g._physics_process(1.0/120)
		if g.mechanisms.signals.get("right",false): break
	Input.action_release("ui_right")
	var right: bool = g.mechanisms.signals.get("right",false)
	var first_only: bool = not g.mechanisms.signals.get("both",false)
	Input.action_press("ui_left")
	for tick in 1200:
		g._physics_process(1.0/120)
		if g.mechanisms.signals.get("left",false): break
	Input.action_release("ui_left")
	var left: bool = g.mechanisms.signals.get("left",false)
	for tick in 300: g._physics_process(1.0/120)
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
	var done: bool = g.won and p.completed.has(22)
	g.reset_level()
	var reset: bool = not g.mechanisms.switches[0].active and not g.mechanisms.switches[1].active and g.mechanisms.doors[0].fraction == 0
	print("right=%s first-only=%s left=%s opened=%s goal=%s reset=%s" % [right,first_only,left,opened,done,reset])
	var ok := right and first_only and left and opened and done and reset
	print("%s Double Key" % ("PASS" if ok else "FAIL"))
	g.queue_free()
	if FileAccess.file_exists(p.save_path): DirAccess.remove_absolute(p.save_path)
	quit(0 if ok else 1)
