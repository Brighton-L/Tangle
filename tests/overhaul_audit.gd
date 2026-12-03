extends SceneTree
var start_index := 0
var stop_index := 0
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	start_index = int(args[0]) if args.size()>0 else 0
	stop_index = int(args[1]) if args.size()>1 else start_index+1
	call_deferred("run")
func run() -> void:
	var p=root.get_node("Progress")
	p.save_path="/tmp/tangle-audit-%d.json" % start_index
	var results: Array = []
	for index in range(start_index,stop_index):
		p.current_level=index
		p.completed.clear()
		p.achievements.clear()
		var g=load("res://scenes/main.tscn").instantiate()
		root.add_child(g)
		g.set_physics_process(false)
		var initial: Vector2=g.world.bodies[g.target].p
		g.selected_bodies.append(g.target)
		Input.action_press("ui_up")
		var steps:=0
		var finite:=true
		for tick in 1800:
			g._physics_process(1.0/120)
			steps+=1
			if not g.world.bodies[g.target].p.is_finite():
				finite=false
				break
			if g.won: break
		Input.action_release("ui_up")
		var item={"id":index+1,"title":g.level_data.title,"completed":g.won,"seconds":steps/120.0,"finite":finite,"target_start":[initial.x,initial.y]}
		results.append(item)
		print("%02d %s target-W=%s %.2fs finite=%s" % [index+1,g.level_data.title,g.won,steps/120.0,finite])
		g.free()
		var f=FileAccess.open("res://reports/current_w_%d.json" % start_index,FileAccess.WRITE)
		f.store_string(JSON.stringify(results,"  "))
	if FileAccess.file_exists(p.save_path): DirAccess.remove_absolute(p.save_path)
	quit()
