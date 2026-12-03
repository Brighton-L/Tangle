extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var p = root.get_node("Progress")
	p.current_level = 30
	p.save_path = "/tmp/tangle-domino.json"
	p.completed.clear()
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.selected_bodies.append(1)
	Input.action_press("ui_right")
	var activated := false
	for tick in 1200:
		g._physics_process(1.0/120)
		if g.mechanisms.signals.get("relay",false):
			activated = true
			break
	Input.action_release("ui_right")
	for tick in 240: g._physics_process(1.0/120)
	var opened: bool = g.mechanisms.doors[0].fraction > 0.98
	g.selected_bodies.clear()
	g.selected_bodies.append(g.target)
	Input.action_press("ui_right")
	Input.action_press("ui_down")
	for tick in 1600:
		g._physics_process(1.0/120)
		if g.won: break
	Input.action_release("ui_right")
	Input.action_release("ui_down")
	var won: bool = g.won and p.completed.has(30)
	g.reset_level()
	var reset: bool = not g.mechanisms.switches[0].active and g.mechanisms.doors[0].fraction == 0
	print("%s Domino Swing: impact=%s door=%s goal=%s reset=%s" % ["PASS" if activated and opened and won and reset else "FAIL",activated,opened,won,reset])
	g.queue_free()
	if FileAccess.file_exists(p.save_path): DirAccess.remove_absolute(p.save_path)
	quit(0 if activated and opened and won and reset else 1)
