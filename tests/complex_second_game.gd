extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var progress = root.get_node("Progress")
	progress.current_level = 21
	progress.save_path = "/tmp/tangle-second-test-save.json"
	progress.completed.clear()
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.selected_bodies.append(2)
	Input.action_press("ui_right")
	for tick in 240: game._physics_process(1.0/120)
	var triggered: bool = game.mechanisms.signals.get("switch",false)
	game.selected_bodies.clear()
	game.selected_bodies.append(game.target)
	Input.action_press("ui_down")
	for tick in 1200:
		game._physics_process(1.0/120)
		if game.won: break
	Input.action_release("ui_down")
	Input.action_release("ui_right")
	var complete: bool = triggered and game.won and progress.completed.has(21)
	game.reset_level()
	var reset: bool = not game.mechanisms.signals.get("switch",false) and not game.mechanisms.switches[0].active and not game.won
	print("%s switch puzzle triggers real completion" % ("PASS" if complete else "FAIL"))
	print("%s switch puzzle restart resets state" % ("PASS" if reset else "FAIL"))
	game.queue_free()
	if FileAccess.file_exists(progress.save_path): DirAccess.remove_absolute(progress.save_path)
	quit(0 if complete and reset else 1)
