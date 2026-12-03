extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	for index in 3:
		var g=load("res://scenes/experimental_lab.tscn").instantiate()
		root.add_child(g)
		g.set_physics_process(false)
		g.experiment_index=index
		g.reset_level()
		for i in g.world.bodies.size():
			if g.world.bodies[i].inv>0: g.selected_bodies.append(i)
		Input.action_press("ui_up")
		Input.action_press("ui_right")
		var start:=Time.get_ticks_usec()
		for tick in 240:
			g._physics_process(1.0/120)
			# Continue only while simulation is active, and record that count separately.
			if g.won: break
		var elapsed:float=(Time.get_ticks_usec()-start)/1000000.0
		print("%s: %.3f s headless for up to 240 ticks, complete=%s" % [g.experiment_data.title,elapsed,g.won])
		Input.action_release("ui_up")
		Input.action_release("ui_right")
		g.queue_free()
	quit()
