extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var progress = root.get_node("Progress")
	progress.current_level = 0
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.selected_bodies.append(g.target)
	var initial:float=g.world.ropes[0].length
	Input.action_press("ui_up")
	for tick in 30: g._physics_process(1.0/120)
	Input.action_release("ui_up")
	var contracted:float=g.world.ropes[0].length
	for tick in 60: g._physics_process(1.0/120)
	var held:float=g.world.ropes[0].length
	var ok:=contracted < initial and absf(held-contracted)<0.001
	print("%s campaign rope holds its commanded length on W release: %.2f -> %.2f -> %.2f" % ["PASS" if ok else "FAIL",initial,contracted,held])
	g.queue_free()
	quit(0 if ok else 1)
