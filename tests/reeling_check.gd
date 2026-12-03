extends SceneTree
const World = preload("res://scripts/world.gd")
var failures := 0
func check(ok: bool, label: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL",label])
	if not ok: failures += 1
func _initialize() -> void:
	var w := World.new()
	var anchor := w.add_body(Vector2(300,65),8,1,Color.WHITE,true)
	var target := w.add_body(Vector2(300,295),16,1,Color.WHITE)
	w.add_rope(anchor,target,230,75,330)
	var downward := 0
	var slow_reel := 0
	var max_gap := 0.0
	for tick in 170:
		var prev: float = w.ropes[0].length
		w.step(1.0/120,0,-1)
		var actual := 0.0
		for i in w.ropes[0].n: actual += w.point(w.ropes[0],i).distance_to(w.point(w.ropes[0],i+1))
		max_gap = maxf(max_gap,actual-w.ropes[0].length)
		if tick >= 36 and w.bodies[target].v.y > 1: downward += 1
		if (prev-w.ropes[0].length)*120 < 80: slow_reel += 1
	check(downward == 0 and slow_reel == 0,"normal lift rises continuously after startup, without reel stops")
	print("Normal lift: max material-length error %.2f px, y %.2f, target %.2f, load %.2f" % [max_gap,w.bodies[target].p.y,w.ropes[0].length,w.ropes[0].load])
	var blocked := World.new()
	var a := blocked.add_body(Vector2(200,60),5,1,Color.WHITE,true)
	var b := blocked.add_body(Vector2(200,200),15,1000,Color.WHITE)
	blocked.add_rope(a,b,140,40,200)
	blocked.ropes[0].force = 25.0
	var min_speed := 100.0
	for tick in 240:
		var prev: float = blocked.ropes[0].length
		blocked.step(1.0/120,0,-1)
		if tick > 60: min_speed = minf(min_speed,(prev-blocked.ropes[0].length)*120)
	check(min_speed < 1 and blocked.ropes[0].length > blocked.ropes[0].min+1,"excessive load stalls before minimum length")
	print("Overload min reel speed %.2f, load %.2f, length %.2f" % [min_speed,blocked.ropes[0].load,blocked.ropes[0].length])
	var slack := World.new()
	var c := slack.add_body(Vector2(100,100),5,1,Color.WHITE,true)
	var d := slack.add_body(Vector2(130,150),10,1,Color.WHITE)
	slack.add_rope(c,d,150,50,200)
	slack.bodies[d].v = Vector2(100,0)
	for tick in 120: slack.step(1.0/120,0,-1)
	check(slack.bodies[d].p.is_finite() and absf(slack.bodies[d].p.x-130)>1,"slack swinging rope remains finite")
	print("RESULT: %d failure(s)" % failures)
	quit(1 if failures else 0)
