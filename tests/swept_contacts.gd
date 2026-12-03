extends SceneTree
const World = preload("res://scripts/world.gd")
var failures := 0
func check(ok: bool, label: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL",label])
	if not ok: failures += 1
func _initialize() -> void:
	var w := World.new()
	w.walls = [Rect2(200,0,3,400)]
	var body := w.add_body(Vector2(170,100),5,1,Color.WHITE)
	w.bodies[body].gravity = 0.0
	w.bodies[body].v = Vector2(6000,0)
	w.step(1.0/120,-1,0)
	check(w.bodies[body].p.x <= 195.01,"fast circle blocked by thin wall")
	var slide := World.new()
	slide.walls = [Rect2(200,0,3,400)]
	var x := slide.add_body(Vector2(170,100),5,1,Color.WHITE)
	slide.bodies[x].gravity = 0.0
	slide.bodies[x].v = Vector2(6000,600)
	slide.step(1.0/120,-1,0)
	check(slide.bodies[x].p.x <= 195.01 and slide.bodies[x].p.y > 100.1,"wall collision preserves tangential displacement")
	var world := World.new()
	var anchor := world.add_body(Vector2(230,100),5,1,Color.WHITE,true)
	var b := world.add_body(Vector2(230,180),5,1,Color.WHITE)
	var ri := world.add_rope(anchor,b,80,80,100)
	var rope: Dictionary = world.ropes[ri]
	var mid: int = rope.n / 2
	rope.old[mid] = Vector2(230,140)
	rope.p[mid] = Vector2(180,140)
	world.one_way_gates.append({"rect":Rect2(200,0,3,300),"normal":Vector2.RIGHT})
	world.collide_rope_walls()
	check(rope.p[mid].x > 180,"swept rope sample corrected at blocked gate")
	print("RESULT: %d failure(s)" % failures)
	quit(1 if failures else 0)
