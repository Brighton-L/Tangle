extends SceneTree
const World = preload("res://scripts/world.gd")
func _initialize() -> void:
	var w := World.new()
	var a := w.add_body(Vector2(100,100),5,1,Color.WHITE,true)
	var b := w.add_body(Vector2(110,100),5,1,Color.WHITE)
	w.add_link(a,b,50)
	w.constrain_links()
	var pushed: bool = is_equal_approx(w.bodies[a].p.distance_to(w.bodies[b].p),50)
	w.bodies[b].p = Vector2(200,100)
	w.constrain_links()
	var pulled: bool = is_equal_approx(w.bodies[a].p.distance_to(w.bodies[b].p),50)
	var connected: bool = w.components[a] == w.components[b]
	print("%s rigid link pushes, pulls and connects networks" % ("PASS" if pushed and pulled and connected else "FAIL"))
	quit(0 if pushed and pulled and connected else 1)
