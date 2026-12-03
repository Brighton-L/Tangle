extends SceneTree
const World = preload("res://scripts/world.gd")
var failures := 0
func check(ok: bool, label: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL",label])
	if not ok: failures += 1
func _initialize() -> void:
	var w := World.new()
	var b := w.add_body(Vector2(80,80),10,1,Color.WHITE)
	w.bodies[b].buoyancy = 700.0
	w.gravity_zones.append({"rect":Rect2(0,0,300,300),"gravity":Vector2(0,700)})
	w.fans.append({"rect":Rect2(0,0,300,300),"force":Vector2(100,0)})
	for t in 60: w.step(1.0/120,-1,0,b,1)
	check(w.bodies[b].p.x > 100 and w.bodies[b].p.is_finite(),"force with buoyancy, fan and gravity zone")
	var c := World.new()
	var a := c.add_body(Vector2(100,100),5,1,Color.WHITE,true)
	var d := c.add_body(Vector2(100,200),10,1,Color.WHITE)
	var other := c.add_body(Vector2(145,200),10,1,Color.WHITE)
	c.bodies[d].gravity = 0
	c.bodies[other].gravity = 0
	c.add_rope(a,d,100,80,150)
	for t in 100: c.step(1.0/120,0,0,d,1)
	check(c.bodies[other].p.x > 145 and c.components[d] != c.components[other],"pushing transfers motion to another network")
	var e := World.new()
	var e1 := e.add_body(Vector2(100,100),5,1,Color.WHITE,true)
	var e2 := e.add_body(Vector2(100,220),10,1,Color.WHITE)
	var ri := e.add_rope(e1,e2,120,60,200)
	e.ropes[ri].type = "elastic"
	e.ropes[ri].compliance = 0.00005
	for t in 90: e.step(1.0/120,ri,-1,e2,1)
	check(e.bodies[e2].p.is_finite() and e.components[e1] == e.components[e2],"elastic reel with object force stays finite and connected")
	print("RESULT: %d failure(s)" % failures)
	quit(1 if failures else 0)
