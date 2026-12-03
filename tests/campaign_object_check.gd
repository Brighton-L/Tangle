extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var progress = root.get_node("Progress")
	progress.save_path = "/tmp/tangle-object-campaign.json"
	var failures := 0
	for index in [2,19]:
		progress.current_level = index
		progress.completed.clear()
		var game = load("res://scenes/main.tscn").instantiate()
		root.add_child(game)
		game.set_physics_process(false)
		game.selected_bodies.append(game.target)
		if index == 2:
			Input.action_press("ui_down")
			for tick in 144: game._physics_process(1.0/120)
			Input.action_release("ui_down")
			Input.action_press("ui_right")
			for tick in 1200:
				if tick==120: Input.action_press("ui_up")
				if tick==285: Input.action_release("ui_up")
				game._physics_process(1.0/120)
				if game.won: break
			Input.action_release("ui_right")
		else:
			Input.action_press("ui_up")
			for tick in 1200:
				game._physics_process(1.0/120)
				if game.won: break
		Input.action_release("ui_up")
		var ok: bool = game.won and progress.completed.has(index)
		print("%s level %d (%s): target %s" % ["PASS" if ok else "FAIL",index+1,game.level_data.title,game.world.bodies[game.target].p])
		if not ok: failures += 1
		game.queue_free()
	if FileAccess.file_exists(progress.save_path): DirAccess.remove_absolute(progress.save_path)
	print("RESULT: %d failure(s)" % failures)
	quit(1 if failures else 0)
