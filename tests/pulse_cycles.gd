extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var g=load("res://scenes/experimental_lab.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.selected_bodies.append(g.target)
	var rest:float=g.world.ropes[0].length
	var valid:=true
	for cycle in 3:
		Input.action_press("ui_up")
		for tick in 20: g._physics_process(1.0/120)
		Input.action_release("ui_up")
		var contracted:float=g.world.ropes[0].length
		for tick in 80: g._physics_process(1.0/120)
		var restored:float=g.world.ropes[0].length
		print("Cycle %d: rest %.2f contracted %.2f restored %.2f" % [cycle+1,rest,contracted,restored])
		if contracted >= rest-1 or absf(restored-rest)>0.01: valid=false
	var original_count: int=g.world.bodies.size()
	g.change_experiment(1)
	var switched:bool=g.experiment_index==1 and g.world.bodies.size()!=original_count and g.selected_bodies.is_empty()
	g.change_experiment(-1)
	var reset:bool=g.experiment_index==0 and absf(g.world.ropes[0].length-rest)<0.01
	print("%s repeated pulse and experiment navigation" % ("PASS" if valid and switched and reset else "FAIL"))
	g.queue_free()
	quit(0 if valid and switched and reset else 1)
