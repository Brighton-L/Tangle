extends SceneTree
const World = preload("res://scripts/world.gd")
const Levels = preload("res://scripts/levels.gd")
const Mechanisms = preload("res://scripts/mechanisms.gd")
func _initialize() -> void:
	var failed := 0
	var level_index := 21 if OS.get_cmdline_user_args().has("second") else 22 if OS.get_cmdline_user_args().has("double") else 23 if OS.get_cmdline_user_args().has("relay") else 24 if OS.get_cmdline_user_args().has("weights") else 25 if OS.get_cmdline_user_args().has("rising") else 26 if OS.get_cmdline_user_args().has("west") else 27 if OS.get_cmdline_user_args().has("latch") else 20
	for direction in ["idle","W","S","A","D"]:
		var d: Dictionary = Levels.all()[level_index]
		var w := World.new()
		var target := Levels.populate(w,d)
		var m := Mechanisms.new()
		m.configure(w,d.mechanisms)
		var selected_bodies: Array = []
		var selected_ropes: Array = []
		for i in w.bodies.size():
			if w.bodies[i].inv > 0: selected_bodies.append(i)
		for i in w.ropes.size(): selected_ropes.append(i)
		var dwell := 0.0
		for tick in 960:
			m.step(w,1.0/120)
			var reel := -1.0 if direction == "W" else 1.0 if direction == "S" else 0.0
			var push := -1.0 if direction == "A" else 1.0 if direction == "D" else 0.0
			w.step(1.0/120,selected_ropes,reel,selected_bodies,push)
			if w.bodies[target].p.distance_to(Vector2(d.goal[0],d.goal[1])) <= w.bodies[target].r+d.goal[2]: dwell += 1.0/120
			else: dwell=0.0
			if dwell >= 0.2: break
		print("%s all-selected %s held for %.1fs" % ["FAIL" if dwell >= 0.2 else "PASS",direction,8.0])
		if dwell >= 0.2: failed += 1
	print("RESULT: %d failure(s)" % failed)
	quit(1 if failed else 0)
