extends SceneTree
const World = preload("res://scripts/world.gd")

func _initialize() -> void:
	var w := World.new()
	var i := w.add_body(Vector2(50,50),10,2,Color.WHITE)
	w.bodies[i].buoyancy = 2800.0
	w.step(1.0/120.0,-1,0)
	var buoyant: bool = w.bodies[i].v.y < 0
	var p := Vector2(100,100)
	w.gravity_zones.append({"rect":Rect2(0,0,200,200),"gravity":Vector2(300,0)})
	w.fans.append({"rect":Rect2(0,0,200,200),"force":Vector2(0,-100)})
	var accel := w.acceleration_at(p,0.5)
	var forces := accel.is_equal_approx(Vector2(300,-50))
	var inside := w.acceleration_at(p,1.0).is_equal_approx(Vector2(300,-100))
	var outside := w.acceleration_at(Vector2(300,300),1.0).is_equal_approx(World.GRAVITY)
	print("%s buoyancy respects mass" % ("PASS" if buoyant else "FAIL"))
	print("%s zone overrides gravity and fan uses inverse mass" % ("PASS" if forces and inside and outside else "FAIL"))
	quit(0 if buoyant and forces and inside and outside else 1)
