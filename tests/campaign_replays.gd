extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var p = root.get_node("Progress")
	p.save_path = "/tmp/tangle-campaign-replays.json"
	var failures := 0
	for level in range(20):
		# Redesigned levels 1 and 3 use staged inputs in overhaul_replays.gd.
		if level in [0,2]: continue
		p.current_level = level
		p.completed.clear()
		var g = load("res://scenes/main.tscn").instantiate()
		root.add_child(g)
		g.set_physics_process(false)
		g.selected_bodies.append(1 if level in [3,6,9,17] else g.target)
		Input.action_press("ui_up")
		for tick in 720:
			# Sideways reaches its goal with a short tug under Snappy.
			if level == 7 and tick == 12: Input.action_release("ui_up")
			g._physics_process(1.0/120)
			if g.won: break
		Input.action_release("ui_up")
		var ok: bool = g.won
		print("%s %02d %s" % ["PASS" if ok else "FAIL",level+1,g.level_data.title])
		if not ok: failures += 1
		g.queue_free()
	print("RESULT: %d/18 unchanged-level replays completed" % (18-failures))
	if FileAccess.file_exists(p.save_path): DirAccess.remove_absolute(p.save_path)
	quit(1 if failures else 0)
