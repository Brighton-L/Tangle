extends SceneTree
const World = preload("res://scripts/world.gd")
const Mechanisms = preload("res://scripts/mechanisms.gd")
var failures := 0
func check(ok: bool, label: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL",label])
	if not ok: failures += 1
func _initialize() -> void:
	var m := Mechanisms.new()
	var w := World.new()
	m.configure(w,{"doors":[{"id":"d","source":"off","rect":[100,0,10,100],"offset":[200,0],"speed":10000}]})
	m.doors[0].fraction = 1.0
	w.walls[0] = Rect2(300,0,10,100)
	w.add_body(Vector2(200,50),5,1,Color.WHITE)
	m.step(w,0.1)
	check(m.doors[0].blocked and m.doors[0].fraction == 1.0,"fast door detects body across swept path")
	var m2 := Mechanisms.new()
	var w2 := World.new()
	var a := w2.add_body(Vector2(197,49),1,1,Color.WHITE,true)
	var b := w2.add_body(Vector2(203,51),1,1,Color.WHITE,true)
	w2.add_rope(a,b,6,6,6)
	m2.configure(w2,{"doors":[{"id":"d","source":"off","rect":[100,0,10,100],"offset":[200,0],"speed":10000}]})
	m2.doors[0].fraction = 1.0
	w2.walls[0] = Rect2(300,0,10,100)
	m2.step(w2,0.1)
	check(m2.doors[0].blocked,"fast door detects entire rope segment across swept path")
	var g := World.new()
	g.one_way_gates.append({"rect":Rect2(200,0,3,400),"normal":Vector2.RIGHT})
	var body := g.add_body(Vector2(220,100),5,1,Color.WHITE)
	g.bodies[body].gravity = 0.0
	g.bodies[body].v = Vector2(-6000,0)
	g.step(1.0/120,-1,0)
	check(g.bodies[body].p.x >= 207.9,"fast circle cannot cross gate in blocked direction in one tick")
	print("RESULT: %d failure(s)" % failures)
	quit(1 if failures else 0)
