extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var p = root.get_node("Progress")
	p.current_level = 29 if OS.get_cmdline_user_args().has("elastic") else 28
	p.save_path = "/tmp/tangle-motion-shortcuts.json"
	for action in ["idle","ui_up","ui_down","ui_left","ui_right"]:
		p.completed.clear()
		var g = load("res://scenes/main.tscn").instantiate()
		root.add_child(g)
		g.set_physics_process(false)
		for i in g.world.bodies.size():
			if g.world.bodies[i].inv > 0: g.selected_bodies.append(i)
		if action != "idle": Input.action_press(action)
		for tick in 960:
			g._physics_process(1.0/120)
			if g.won: break
		if action != "idle": Input.action_release(action)
		print("%s held %s for up to 8s" % ["BYPASS" if g.won else "PASS",action])
		g.queue_free()
	if FileAccess.file_exists(p.save_path): DirAccess.remove_absolute(p.save_path)
	quit()
