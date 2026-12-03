extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
	for index in 3:
		var g=load("res://scenes/physics_prototypes.tscn").instantiate()
		root.add_child(g)
		g.set_physics_process(false)
		g.prototype_index=index
		g.reset_level()
		g.select_at(g.world.bodies[1 if index==0 else 0 if index==1 else g.target].p)
		var action := "ui_up" if index==0 else "ui_left" if index==1 else "ui_right"
		Input.action_press(action)
		var begin:=Time.get_ticks_usec()
		var steps:=0
		for tick in 240:
			g._physics_process(1.0/120)
			steps+=1
			if g.won:break
		Input.action_release(action)
		print("%s: %.3f s wall / %.3f s simulated, goal=%s" % [g.prototype_data.title,(Time.get_ticks_usec()-begin)/1000000.0,steps/120.0,g.won])
		g.free()
	quit()
