extends SceneTree
const World = preload("res://scripts/world.gd")
const Levels = preload("res://scripts/levels.gd")
const Mechanisms = preload("res://scripts/mechanisms.gd")
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var f=FileAccess.open("res://reports/overhaul_candidates.json",FileAccess.READ)
	var data:Dictionary=JSON.parse_string(f.get_as_text())[0]
	var p=root.get_node("Progress")
	p.current_level=0
	p.save_path="/tmp/tangle-candidate-progress.json"
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.world=World.new()
	g.level_data=data
	g.target=Levels.populate(g.world,data)
	g.mechanisms=Mechanisms.new()
	g.mechanisms.configure(g.world,data.get("mechanisms",{}))
	g.goal=Rect2(data.goal[0]-data.goal[2],data.goal[1]-data.goal[2],data.goal[2]*2,data.goal[2]*2)
	g.selected_bodies.append(2)
	Input.action_press("ui_left")
	for i in 360: g._physics_process(1.0/120)
	Input.action_release("ui_left")
	print("switch=%s door=%.2f" % [g.mechanisms.signals.get("open",false),g.mechanisms.doors[0].fraction])
	g.selected_bodies.clear()
	g.selected_bodies.append(g.target)
	Input.action_press("ui_right")
	for tick in 1200:
		if tick==60: Input.action_press("ui_up")
		if tick==360: Input.action_release("ui_right")
		if tick==150: Input.action_release("ui_up")
		g._physics_process(1.0/120)
		if tick%120==0: print("%.1f p=%s v=%s" % [tick/120.0,g.world.bodies[g.target].p,g.world.bodies[g.target].v])
		if g.won:
			print("PASS intended completion at %.2fs" % [tick/120.0])
			break
	Input.action_release("ui_up")
	Input.action_release("ui_right")
	if not g.won: print("FAIL intended solution")
	g.free()
	if FileAccess.file_exists(p.save_path):DirAccess.remove_absolute(p.save_path)
	quit()
