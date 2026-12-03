extends SceneTree
const World = preload("res://scripts/world.gd")
const Levels = preload("res://scripts/levels.gd")
const Mechanisms = preload("res://scripts/mechanisms.gd")
func _initialize() -> void:
	var d: Dictionary = Levels.all()[21]
	var w := World.new()
	var target := Levels.populate(w,d)
	var m := Mechanisms.new()
	m.configure(w,d.mechanisms)
	var activated := false
	var opened := false
	var dwell := 0.0
	for tick in 1800:
		m.step(w,1.0/120)
		if tick < 240: w.step(1.0/120,[],0,[2],1)
		else: w.step(1.0/120,[0],1,[target],1)
		if m.signals.get("switch",false): activated = true
		if m.doors[0].fraction >= 0.98: opened = true
		if w.bodies[target].p.distance_to(Vector2(d.goal[0],d.goal[1])) <= w.bodies[target].r+d.goal[2]: dwell += 1.0/120
		else: dwell = 0.0
		if tick % 240 == 0: print("t %.1f target %s blue %s switch %s door %.2f" % [tick/120.0,w.bodies[target].p,w.bodies[2].p,m.signals.get("switch",false),m.doors[0].fraction])
		if dwell >= 0.2: break
	var ok := activated and opened and dwell >= 0.2
	print("%s Updraft Switch: switch %s door %s goal %.2fs" % ["PASS" if ok else "FAIL",activated,opened,dwell])
	quit(0 if ok else 1)
