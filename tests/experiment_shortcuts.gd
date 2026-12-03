extends SceneTree
var index := 0
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	index = int(args[0]) if not args.is_empty() else 0
	call_deferred("run")
func run() -> void:
	for trial in ["idle","target_W","target_D","all_D","all_WD"]:
		var g = load("res://scenes/experimental_lab.tscn").instantiate()
		root.add_child(g)
		g.set_physics_process(false)
		g.experiment_index = index
		g.reset_level()
		if trial.begins_with("all"):
			for i in g.world.bodies.size():
				if g.world.bodies[i].inv > 0: g.selected_bodies.append(i)
		else: g.selected_bodies.append(g.target)
		if trial.ends_with("W") or trial.ends_with("WD"): Input.action_press("ui_up")
		if trial.ends_with("D"): Input.action_press("ui_right")
		for tick in 600:
			g._physics_process(1.0/120)
			if g.won: break
		Input.action_release("ui_up")
		Input.action_release("ui_right")
		print("%s %s %s" % [g.experiment_data.title,trial,"BYPASS" if g.won else "no goal in 5s"])
		g.queue_free()
	quit()
