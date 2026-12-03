extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
	var p=root.get_node("Progress")
	var before:Array=p.completed.duplicate(true)
	var g=load("res://scenes/physics_prototypes.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	var first:bool=g.prototype_data.title=="Traveling Ramp" and not g.world.precise_segment_walls
	g.change_prototype(1)
	var second:bool=g.prototype_data.title=="Borrowed Pulley" and g.world.precise_segment_walls
	g.change_prototype(1)
	var third:bool=g.prototype_data.title=="Rope Deflector" and not g.world.precise_segment_walls
	g.change_prototype(1)
	var wrap:bool=g.prototype_data.title=="Traveling Ramp" and g.selected_bodies.is_empty()
	var unchanged:bool=p.completed==before
	var ok:=first and second and third and wrap and unchanged
	print("%s prototype navigation, opt-in isolation and progress"%["PASS" if ok else "FAIL"])
	g.free()
	quit(0 if ok else 1)
