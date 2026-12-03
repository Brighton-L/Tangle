extends SceneTree
const World = preload("res://scripts/world.gd")
var failures := 0
func check(ok: bool, name: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL",name])
	if not ok: failures += 1
func _initialize() -> void:
	var w := World.new()
	var i := w.add_body(Vector2(100,89),10,1,Color.WHITE)
	w.bodies[i].sticky = true
	w.bodies[i].sticky_strength = 1500.0
	w.adhesives.append(Rect2(0,100,200,20))
	w.walls.append(w.adhesives[0])
	for t in 40: w.step(1.0/120,-1,0)
	check(w.bodies[i].has("stuck_at"),"sticky attaches on designated surface")
	w.bodies[i].sticky_strength = 10.0
	w.step(1.0/120,-1,0,i,1)
	check(not w.bodies[i].has("stuck_at"),"sticky releases above force threshold")
	var ordinary := World.new()
	var o := ordinary.add_body(Vector2(100,89),10,1,Color.WHITE)
	ordinary.bodies[o].sticky = true
	ordinary.walls.append(Rect2(0,100,200,20))
	for t in 40: ordinary.step(1.0/120,-1,0)
	check(not ordinary.bodies[o].has("stuck_at"),"ordinary wall does not attach")
	var rotor := World.new()
	var r := rotor.add_body(Vector2(120,100),5,1,Color.WHITE,true)
	rotor.bodies[r].rotor = {"center":Vector2(100,100),"radius":20.0,"phase":0.0,"speed":1.0}
	rotor.moving_walls.append({"index":0,"origin":Vector2(300,100),"size":Vector2(20,100),"offset":Vector2(80,0),"speed":0.5})
	rotor.walls.append(Rect2(300,100,20,100))
	for t in 60: rotor.step(1.0/120,-1,0)
	check(rotor.bodies[r].p.y > 105 and absf(rotor.bodies[r].p.distance_to(Vector2(100,100))-20) < 0.01,"rotor attachment follows circular path")
	check(rotor.walls[0].position.x > 300,"moving wall follows path")
	print("RESULT: %d failure(s)" % failures)
	quit(1 if failures else 0)
