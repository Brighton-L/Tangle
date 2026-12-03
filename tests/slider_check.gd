extends SceneTree
const World = preload("res://scripts/world.gd")
func _initialize() -> void:
	var w := World.new()
	var i := w.add_body(Vector2(150,300),10,1,Color.WHITE)
	w.bodies[i].rail = [Vector2(100,100),Vector2(200,100)]
	w.step(1.0/120.0,-1,0)
	var p: Vector2 = w.bodies[i].p
	var within := is_equal_approx(p.y,100) and p.x >= 100 and p.x <= 200
	w.bodies[i].p = Vector2(300,50)
	w.constrain_sliders()
	var endpoint: bool = w.bodies[i].p.is_equal_approx(Vector2(200,100))
	print("%s rail projection and endpoint clamp" % ("PASS" if within and endpoint else "FAIL"))
	quit(0 if within and endpoint else 1)
