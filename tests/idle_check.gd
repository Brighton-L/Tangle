extends SceneTree
const World = preload("res://scripts/world.gd")
const Levels = preload("res://scripts/levels.gd")
func _initialize() -> void:
	var data := Levels.all()
	for index in data.size():
		var w := World.new()
		var target := Levels.populate(w,data[index])
		var g: Array = data[index].goal
		var center := Vector2(g[0],g[1])
		var dwell := 0.0
		var best := 0.0
		for tick in 360:
			w.step(1.0/120,-1,0)
			if w.bodies[target].p.distance_to(center) <= g[2]+w.bodies[target].r:
				dwell += 1.0/120
				best = maxf(best,dwell)
			else: dwell = 0.0
			if best >= 0.2: break
		print("%s %s idle %.2fs" % ["AUTO" if best>=0.2 else "PASS",data[index].title,best])
	quit()
