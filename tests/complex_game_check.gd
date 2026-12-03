extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var progress = root.get_node("Progress")
	progress.current_level = 20
	progress.save_path = "/tmp/tangle-complex-test-save.json"
	progress.completed.clear()
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.selected_bodies.append(2)
	Input.action_press("ui_right")
	for tick in 450: game._physics_process(1.0/120)
	var activated: bool = game.mechanisms.signals.get("plate",false)
	game.selected_bodies.clear()
	game.selected_bodies.append(game.target)
	Input.action_press("ui_down")
	for tick in 900:
		game._physics_process(1.0/120)
		if game.won: break
	Input.action_release("ui_down")
	Input.action_release("ui_right")
	var complete: bool = activated and game.won and progress.completed.has(20)
	game.reset_level()
	var reset: bool = game.mechanisms.doors[0].fraction == 0 and not game.mechanisms.signals.get("plate",false) and not game.won
	print("%s staged play uses actual game completion" % ("PASS" if complete else "FAIL"))
	print("%s restart resets mechanisms and win state" % ("PASS" if reset else "FAIL"))
	game.queue_free()
	if FileAccess.file_exists(progress.save_path): DirAccess.remove_absolute(progress.save_path)
	quit(0 if complete and reset else 1)
