extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var p = root.get_node("Progress")
	p.current_level = 29
	p.save_path = "/tmp/tangle-trace.json"
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.selected_bodies.append(g.target)
	var action := "ui_up" if OS.get_cmdline_user_args().has("up") else "ui_right"
	Input.action_press(action)
	for tick in 960:
		g._physics_process(1.0/120)
		if tick % 60 == 0: print("t %.1f p=%s" % [tick/120.0,g.world.bodies[g.target].p])
		if g.won:
			print("WIN at %.2fs %s" % [tick/120.0,g.world.bodies[g.target].p])
			break
	Input.action_release(action)
	g.queue_free()
	if FileAccess.file_exists(p.save_path): DirAccess.remove_absolute(p.save_path)
	quit()
