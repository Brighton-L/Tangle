extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
	var p=root.get_node("Progress")
	p.save_path="/tmp/tangle-campaign-check.json"
	var failed:=0
	var total:=0
	for i in 40:
		p.current_level=i
		var g=load("res://scenes/main.tscn").instantiate()
		root.add_child(g)
		g.set_physics_process(false)
		g._physics_process(1.0/120)
		var ok:bool=g.world!=null and g.target>=0 and g.target<g.world.bodies.size() and g.world.bodies[g.target].p.is_finite() and not g.won
		if not ok:
			failed+=1
			print("FAIL level %d"%[i+1])
		g.free()
		total+=1
	print("%s campaign load and initial step: %d/%d"%["PASS" if failed==0 else "FAIL",total-failed,total])
	if FileAccess.file_exists(p.save_path):DirAccess.remove_absolute(p.save_path)
	quit(1 if failed else 0)
