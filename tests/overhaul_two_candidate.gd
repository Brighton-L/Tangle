extends SceneTree
const World=preload("res://scripts/world.gd")
const Levels=preload("res://scripts/levels.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
	var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://reports/overhaul_candidates.json"))[1]
	var p=root.get_node("Progress")
	p.current_level=2
	p.save_path="/tmp/tangle-candidate-two.json"
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.world=World.new()
	g.level_data=d
	g.target=Levels.populate(g.world,d)
	g.goal=Rect2(d.goal[0]-d.goal[2],d.goal[1]-d.goal[2],d.goal[2]*2,d.goal[2]*2)
	g.selected_bodies.append(g.target)
	Input.action_press("ui_down")
	for tick in 144: g._physics_process(1.0/120)
	Input.action_release("ui_down")
	Input.action_press("ui_right")
	for tick in 1200:
		if tick==120:Input.action_press("ui_up")
		if tick==285:Input.action_release("ui_up")
		g._physics_process(1.0/120)
		if tick%120==0:print("%.1f p=%s L=%s,%s" % [tick/120.0,g.world.bodies[g.target].p,g.world.ropes[0].length,g.world.ropes[1].length])
		if g.won:
			print("PASS Two Strings at %.2fs target=%s"%[tick/120.0+1.2,g.world.bodies[g.target].p])
			break
	Input.action_release("ui_right")
	Input.action_release("ui_up")
	if not g.won:print("FAIL Two Strings")
	g.free()
	if FileAccess.file_exists(p.save_path):DirAccess.remove_absolute(p.save_path)
	quit()
