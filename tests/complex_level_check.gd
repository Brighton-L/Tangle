extends SceneTree
const World = preload("res://scripts/world.gd")
const Levels = preload("res://scripts/levels.gd")
const Mechanisms = preload("res://scripts/mechanisms.gd")
func _initialize() -> void:
	var data: Dictionary = Levels.all()[20]
	var w := World.new()
	var target := Levels.populate(w,data)
	var m := Mechanisms.new()
	m.configure(w,data.mechanisms)
	var center := Vector2(data.goal[0],data.goal[1])
	var initial: bool = w.bodies[target].p.distance_to(center) <= w.bodies[target].r + data.goal[2]
	var activated := false
	var opened := false
	var reached := 0.0
	for tick in 3000:
		m.step(w,1.0/120)
		if m.signals.get("plate",false): activated = true
		if m.doors[0].fraction >= 0.98: opened = true
		if tick < 450:
			w.step(1.0/120,[],0,[2],1)
		else:
			w.step(1.0/120,[0],1,[target],1)
		if w.bodies[target].p.distance_to(center) <= w.bodies[target].r + data.goal[2]: reached += 1.0/120
		else: reached = 0
		if tick % 240 == 0: print("t=%.1f weight=%s target=%s plate=%s door=%.2f targetlength=%.1f" % [tick/120.0,w.bodies[2].p,w.bodies[target].p,m.signals.get("plate",false),m.doors[0].fraction,w.ropes[0].length])
		if reached >= 0.2: break
	print("%s The Lock: initial=%s plate=%s door=%s goal=%.2fs" % ["PASS" if not initial and activated and opened and reached >= 0.2 else "FAIL",initial,activated,opened,reached])
	quit(0 if not initial and activated and opened and reached >= 0.2 else 1)
