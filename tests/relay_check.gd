extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var p = root.get_node("Progress")
	p.current_level = 23
	p.save_path = "/tmp/tangle-relay-test.json"
	p.completed.clear()
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.selected_bodies.append(2)
	Input.action_press("ui_right")
	for tick in 450: g._physics_process(1.0/120)
	var plate: bool = g.mechanisms.signals.get("plate",false)
	g.selected_bodies.clear()
	g.selected_bodies.append(g.target)
	Input.action_press("ui_down")
	var relay := false
	var second := false
	for tick in 1500:
		g._physics_process(1.0/120)
		if g.mechanisms.signals.get("relay",false): relay = true
		if g.mechanisms.doors[1].fraction > 0.5: second = true
		if g.won: break
	Input.action_release("ui_right")
	Input.action_release("ui_down")
	var completed: bool = g.won and p.completed.has(23)
	g.reset_level()
	var reset: bool = not g.mechanisms.switches[0].active and g.mechanisms.doors[0].fraction == 0 and g.mechanisms.doors[1].fraction == 0
	print("plate=%s relay=%s second=%s goal=%s reset=%s" % [plate,relay,second,completed,reset])
	var ok := plate and relay and second and completed and reset
	print("%s The Relay" % ("PASS" if ok else "FAIL"))
	g.queue_free()
	if FileAccess.file_exists(p.save_path): DirAccess.remove_absolute(p.save_path)
	quit(0 if ok else 1)
