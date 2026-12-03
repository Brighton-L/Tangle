extends SceneTree
const World = preload("res://scripts/world.gd")
const Levels = preload("res://scripts/levels.gd")
const Mechanisms = preload("res://scripts/mechanisms.gd")
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var index := int(args[0]) if not args.is_empty() else 28
	var data: Dictionary = Levels.all()[index]
	var bypasses: Array = []
	for control in ["W","S","A","D"]:
		var w := World.new()
		w.set_preset(data.get("preset","Snappy"))
		var target := Levels.populate(w,data)
		var m := Mechanisms.new()
		m.configure(w,data.get("mechanisms",{}))
		var bodies: Array = []
		for i in w.bodies.size():
			if w.bodies[i].inv > 0: bodies.append(i)
		var ropes: Array = []
		for i in w.ropes.size():
			if w.ropes[i].get("reelable",true) and (bodies.has(w.ropes[i].a) or bodies.has(w.ropes[i].b)): ropes.append(i)
		var dwell := 0.0
		var reel := -1.0 if control=="W" else 1.0 if control=="S" else 0.0
		var push := -1.0 if control=="A" else 1.0 if control=="D" else 0.0
		for tick in 480:
			m.step(w,1.0/120)
			w.step(1.0/120,ropes,reel,bodies,push)
			if w.bodies[target].p.distance_to(Vector2(data.goal[0],data.goal[1])) <= w.bodies[target].r+data.goal[2]: dwell += 1.0/120
			else: dwell = 0
			if dwell >= 0.2: break
		if dwell >= 0.2: bypasses.append(control)
	print("%02d %s: single-key bypasses in 4s %s" % [index+1,data.title,bypasses])
	quit()
