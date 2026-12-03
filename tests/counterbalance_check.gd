extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var p=root.get_node("Progress")
	p.current_level=34
	p.save_path="/tmp/tangle-counterbalance.json"
	p.completed.clear()
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.selected_bodies.append(1)
	Input.action_press("ui_up")
	for tick in 180: g._physics_process(1.0/120)
	Input.action_release("ui_up")
	var lifted: bool = g.world.bodies[g.target].p.y < 280
	g.selected_bodies.clear()
	g.selected_bodies.append(g.target)
	Input.action_press("ui_right")
	for tick in 900:
		g._physics_process(1.0/120)
		if tick % 120 == 0: print("t %.1f target %s" % [tick/120.0,g.world.bodies[g.target].p])
		if g.won: break
	Input.action_release("ui_right")
	var won: bool = g.won and p.completed.has(34)
	g.reset_level()
	var reset: bool = not g.won and g.world.bodies[g.target].p.is_equal_approx(Vector2(300,310))
	print("%s Counterbalance lift=%s goal=%s reset=%s" % ["PASS" if lifted and won and reset else "FAIL",lifted,won,reset])
	g.queue_free()
	if FileAccess.file_exists(p.save_path): DirAccess.remove_absolute(p.save_path)
	quit(0 if lifted and won and reset else 1)
