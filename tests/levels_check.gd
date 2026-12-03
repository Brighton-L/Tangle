extends SceneTree
const World = preload("res://scripts/world.gd")
const Levels = preload("res://scripts/levels.gd")

func _initialize() -> void:
	var data := Levels.all().slice(0,20)
	var failed := 0
	for index in data.size():
		# Redesigned levels use staged game-loop replays instead of the old hold-W check.
		if index in [0,2]: continue
		var w := World.new()
		var target := Levels.populate(w,data[index])
		var g: Array = data[index].goal
		var center := Vector2(g[0],g[1])
		var radius: float = g[2]
		var start: Vector2 = w.bodies[target].p
		var initially_overlapping: bool = start.distance_to(center) <= radius + w.bodies[target].r
		var dwell := 0.0
		var best := 0.0
		var begin := Time.get_ticks_msec()
		for tick in 720:
			var selected := 0
			if index == 2: selected = (tick / 60) % 2
			w.step(1.0/120.0,selected,-1.0)
			if w.bodies[target].p.distance_to(center) <= radius + w.bodies[target].r:
				dwell += 1.0/120.0
				best = maxf(best,dwell)
			else: dwell = 0.0
			if best >= 0.2: break
		var pass_test: bool = not initially_overlapping and best >= 0.2
		if not pass_test: failed += 1
		print("%s %s: overlap %.3fs, end %s, %.2fs wall time" % ["PASS" if pass_test else "FAIL",data[index].title,best,w.bodies[target].p,(Time.get_ticks_msec()-begin)/1000.0])
	print("RESULT: %d/%d scripted solutions" % [data.size()-2-failed,data.size()-2])
	quit(1 if failed else 0)
