extends SceneTree
const World = preload("res://scripts/world.gd")
const Levels = preload("res://scripts/levels.gd")
const Mechanisms = preload("res://scripts/mechanisms.gd")
func _initialize() -> void:
	var data := Levels.all()
	var failures := 0
	for index in range(28,40):
		var d: Dictionary = data[index]
		var w := World.new()
		w.set_preset(d.get("preset","Snappy"))
		var target := Levels.populate(w,d)
		var m := Mechanisms.new()
		m.configure(w,d.get("mechanisms",{}))
		var center := Vector2(d.goal[0],d.goal[1])
		var dwell := 0.0
		var finite := true
		for tick in 240:
			m.step(w,1.0/120)
			w.step(1.0/120,[] ,0)
			if not w.bodies[target].p.is_finite(): finite=false
			if w.bodies[target].p.distance_to(center) <= w.bodies[target].r + d.goal[2]: dwell += 1.0/120
			else: dwell=0
			if dwell >= 0.2: break
		var ok := finite and dwell < 0.2
		if not ok: failures+=1
		print("%s %02d %s: no completion during 2s idle; finite=%s" % ["PASS" if ok else "FAIL",index+1,d.title,finite])
	print("RESULT %d/12" % [12-failures])
	quit(1 if failures else 0)
