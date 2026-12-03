extends SceneTree
const World = preload("res://scripts/world.gd")
const Mechanisms = preload("res://scripts/mechanisms.gd")
var failed := 0
func check(ok: bool, label: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL",label])
	if not ok: failed += 1
func _initialize() -> void:
	var w := World.new()
	var m := Mechanisms.new()
	var touch := w.add_body(Vector2(20,20),5,1,Color.WHITE)
	var rotor := w.add_body(Vector2(220,200),5,1,Color.WHITE,true)
	w.bodies[rotor].rotor = {"center":Vector2(200,200),"radius":20.0,"phase":0.0,"speed":1.0}
	w.fans.append({"rect":Rect2(0,0,100,100),"force":Vector2(200,0)})
	m.configure(w,{"switches":[{"id":"s","rect":[10,10,20,20],"mode":"once"}],"bindings":[{"source":"s","kind":"fan","index":0},{"source":"s","kind":"rotor","index":rotor}]})
	m.step(w,0.01)
	check(m.signals.s and w.fans[0].enabled and w.bodies[rotor].rotor.enabled,"switch routes signal to fan and rotor")
	w.bodies[touch].p = Vector2(150,20)
	m.step(w,0.01)
	w.bodies[touch].p = Vector2(20,20)
	m.step(w,0.01)
	check(m.signals.s,"one-shot switch stays activated on second contact")
	var doorworld := World.new()
	var dm := Mechanisms.new()
	var a := doorworld.add_body(Vector2(250,90),5,1,Color.WHITE,true)
	var b := doorworld.add_body(Vector2(350,90),5,1,Color.WHITE,true)
	doorworld.add_rope(a,b,100,100,120)
	dm.configure(doorworld,{"doors":[{"id":"door","source":"signal","rect":[295,0,10,110],"offset":[0,-50],"speed":100}]})
	dm.signals.signal = true
	dm.doors[0].fraction = 1.0
	doorworld.walls[0] = Rect2(295,-50,10,110)
	dm.signals.signal = false
	for tick in 120: dm.step(doorworld,1.0/120)
	# A closing door can approach, but must not move into the horizontal rope at y=90.
	check(dm.doors[0].blocked and doorworld.walls[0].end.y <= 92.1,"closing door stops at rope sample")
	print("RESULT: %d failure(s)" % failed)
	quit(1 if failed else 0)
