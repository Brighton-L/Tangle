extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var progress = root.get_node("Progress")
	var path := "/tmp/tangle-integration-progress.json"
	if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
	progress.save_path = path
	progress.completed.clear()
	progress.achievements.clear()
	progress.current_level = 0
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var initial: Vector2 = game.world.bodies[game.target].p
	game.selected_bodies.append(2)
	Input.action_press("ui_left")
	for tick in 360: game._physics_process(1.0/120.0)
	Input.action_release("ui_left")
	game.selected_bodies.clear()
	game.selected_bodies.append(game.target)
	Input.action_press("ui_right")
	for tick in 1200:
		if tick==60: Input.action_press("ui_up")
		if tick==150: Input.action_release("ui_up")
		game._physics_process(1.0/120.0)
		if game.won: break
	Input.action_release("ui_up")
	Input.action_release("ui_right")
	var complete: bool = game.won and progress.completed.has(0) and progress.unlocked(1)
	game.reset_level()
	var reset: bool = not game.won and game.world.bodies[game.target].p.is_equal_approx(initial)
	print("%s game win triggers sequential unlock" % ("PASS" if complete else "FAIL"))
	print("%s restart restores starting state" % ("PASS" if reset else "FAIL"))
	game.queue_free()
	if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
	quit(0 if complete and reset else 1)
