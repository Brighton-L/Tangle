extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var g=load("res://scenes/experimental_lab.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.experiment_index=2
	g.reset_level()
	g.selected_bodies.append(g.target)
	Input.action_press("ui_down")
	Input.action_press("ui_right")
	var min_distance := 10000.0
	for tick in 960:
		g._physics_process(1.0/120)
		if tick%10 == 0:
			var r1: Dictionary=g.world.ropes[0]
			var r2: Dictionary=g.world.ropes[1]
			for i in r1.n:
				for j in r2.n:
					var c: Array=g.world.closest_segments(g.world.point(r1,i),g.world.point(r1,i+1),g.world.point(r2,j),g.world.point(r2,j+1))
					min_distance=minf(min_distance,c[2])
		if g.won: break
	Input.action_release("ui_down")
	Input.action_release("ui_right")
	print("Target-only S+D: won=%s position=%s blue=%s closest_rope_distance=%.2f" % [g.won,g.world.bodies[g.target].p,g.world.bodies[3].p,min_distance])
	g.queue_free()
	quit()
