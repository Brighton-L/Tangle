extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var p = root.get_node("Progress")
	p.current_level = 38
	p.save_path = "/tmp/tangle-transfer.json"
	p.completed.clear()
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	var maxy := 0.0
	var contact := false
	var second := false
	for tick in 240:
		g._physics_process(1.0/120)
		maxy=maxf(maxy,g.world.bodies[g.target].p.y)
		if g.world.rope_overlaps_body(g.world.ropes[0],g.world.bodies[g.target]): contact = true
		if tick % 60 == 0: print("idle %.1f target %s carrier %s" % [tick/120.0,g.world.bodies[g.target].p,g.world.bodies[1].p])
	var idle_won: bool = g.won
	g.selected_bodies.append(1)
	Input.action_press("ui_up")
	for tick in 90:
		g._physics_process(1.0/120)
		if g.world.rope_overlaps_body(g.world.ropes[2],g.world.bodies[g.target]): second = true
		if g.won: break
	Input.action_release("ui_up")
	g.selected_bodies.clear()
	g.selected_bodies.append(g.target)
	Input.action_press("ui_right")
	for tick in 720:
		if g.won: break
		g._physics_process(1.0/120)
		if g.world.rope_overlaps_body(g.world.ropes[2],g.world.bodies[g.target]): second = true
		if tick % 120 == 0: print("push %.1f target %s" % [tick/120.0,g.world.bodies[g.target].p])
	Input.action_release("ui_right")
	var ok: bool = g.won and p.completed.has(38) and not idle_won and contact and second
	print("%s The Transfer max_y=%.1f goal=%s first=%s second=%s idle=%s target=%s" % ["PASS" if ok else "FAIL",maxy,g.won,contact,second,idle_won,g.world.bodies[g.target].p])
	g.reset_level()
	var reset: bool = not g.won and g.world.bodies[g.target].p.is_equal_approx(Vector2(400,120)) and g.selected_bodies.is_empty()
	print("%s restart restores state" % ("PASS" if reset else "FAIL"))
	ok = ok and reset
	g.queue_free()
	if FileAccess.file_exists(p.save_path): DirAccess.remove_absolute(p.save_path)
	quit(0 if ok else 1)
