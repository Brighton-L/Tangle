extends SceneTree
const World = preload("res://scripts/world.gd")
var failures := 0
func check(ok: bool, name: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", name])
	if not ok: failures += 1
func _initialize() -> void:
	var w := World.new()
	var a := w.add_body(Vector2(100,100),5,1,Color.WHITE,true)
	var b := w.add_body(Vector2(100,250),10,1,Color.WHITE)
	w.bodies[b].gravity = 0.0
	var r := w.add_rope(a,b,100,60,200)
	w.ropes[r].type = "elastic"
	w.ropes[r].compliance = 0.0001
	var before: float = w.bodies[b].p.distance_to(w.bodies[a].p)
	for tick in 60: w.step(1.0/120,-1,0)
	var after: float = w.bodies[b].p.distance_to(w.bodies[a].p)
	check(after < before and is_finite(after),"elastic stretched rope restores and stays finite")
	var length: float = w.ropes[r].length
	w.step(1.0/120,r,-1)
	check(w.ropes[r].length < length,"elastic rest length reels")
	var broken := World.new()
	var x := broken.add_body(Vector2(100,100),5,1,Color.WHITE,true)
	var y := broken.add_body(Vector2(100,280),10,1,Color.WHITE)
	var rope := broken.add_rope(x,y,100,80,200)
	broken.ropes[rope].type = "breakable"
	broken.ropes[rope].break_force = 0.001
	broken.ropes[rope].break_delay = 0.05
	for tick in 30:
		broken.step(1.0/120,-1,0)
	check(broken.ropes[rope].active and broken.components[x] == broken.components[y] and broken.events.is_empty(),"sustained overload does not break a string")
	broken.break_rope(rope)
	check(not broken.ropes[rope].active and broken.components[x] != broken.components[y],"explicit break still splits the network")
	print("RESULT: %d failure(s)" % failures)
	quit(1 if failures else 0)
