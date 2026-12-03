extends SceneTree
const World=preload("res://scripts/world.gd")
const Levels=preload("res://scripts/levels.gd")
const Mechanisms=preload("res://scripts/mechanisms.gd")
var candidate_id:=0
func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	candidate_id=int(args[0]) if not args.is_empty() else 0
	call_deferred("run")
func run()->void:
	var candidates: Array=JSON.parse_string(FileAccess.get_file_as_string("res://reports/overhaul_candidates.json"))
	var data:Dictionary=candidates[candidate_id]
	var p=root.get_node("Progress")
	p.current_level=0
	p.save_path="/tmp/tangle-shortcut-%d.json"%candidate_id
	var movable:Array=[]
	for i in data.bodies.size():
		if not data.bodies[i].get("fixed",false):movable.append(i)
	var modes:Array=[{"name":"idle","keys":[],"selection":"target"},{"name":"target W","keys":["ui_up"],"selection":"target"}]
	for i in movable:
		if not data.bodies[i].get("target",false):modes.append({"name":"object %d W" % i,"keys":["ui_up"],"selection":i})
	modes += [{"name":"all W","keys":["ui_up"],"selection":"all"},{"name":"all S","keys":["ui_down"],"selection":"all"},{"name":"all A","keys":["ui_left"],"selection":"all"},{"name":"all D","keys":["ui_right"],"selection":"all"},{"name":"all W+A","keys":["ui_up","ui_left"],"selection":"all"},{"name":"all W+D","keys":["ui_up","ui_right"],"selection":"all"},{"name":"all W+S","keys":["ui_up","ui_down"],"selection":"all"}]
	for spec in [{"name":"target S","keys":["ui_down"]},{"name":"target A","keys":["ui_left"]},{"name":"target D","keys":["ui_right"]},{"name":"target W+A","keys":["ui_up","ui_left"]},{"name":"target W+D","keys":["ui_up","ui_right"]},{"name":"target W+S","keys":["ui_up","ui_down"]}]:
		modes.append({"name":spec.name,"keys":spec.keys,"selection":"target"})
	var outcomes:Array=[]
	for trial in modes:
		p.completed.clear()
		var g=load("res://scenes/main.tscn").instantiate()
		root.add_child(g)
		g.set_physics_process(false)
		g.world=World.new()
		g.level_data=data
		g.target=Levels.populate(g.world,data)
		g.mechanisms=Mechanisms.new()
		g.mechanisms.configure(g.world,data.get("mechanisms",{}))
		g.goal=Rect2(data.goal[0]-data.goal[2],data.goal[1]-data.goal[2],data.goal[2]*2,data.goal[2]*2)
		if trial.selection is String and trial.selection=="target":g.selected_bodies.append(g.target)
		elif trial.selection is String and trial.selection=="all":
			for i in movable:g.selected_bodies.append(i)
		else:g.selected_bodies.append(int(trial.selection))
		for k in trial.keys:Input.action_press(k)
		var steps:=0
		for tick in 1800:
			g._physics_process(1.0/120)
			steps+=1
			if g.won:break
		for k in trial.keys:Input.action_release(k)
		outcomes.append({"strategy":trial.name,"won":g.won,"seconds":steps/120.0})
		print("%s -> %s %.2fs" % [trial.name,g.won,steps/120.0])
		g.free()
	var f=FileAccess.open("res://reports/candidate_strategies_%d.json"%data.id,FileAccess.WRITE)
	f.store_string(JSON.stringify(outcomes,"  "))
	if FileAccess.file_exists(p.save_path):DirAccess.remove_absolute(p.save_path)
	quit()
