extends SceneTree

const World = preload("res://scripts/world.gd")
var failures := 0

func check(condition: bool, label: String) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	if not condition: failures += 1

func _initialize() -> void:
	var world := World.new()
	var anchor := world.add_body(Vector2(300,65),8,1,Color.WHITE,true)
	var target := world.add_body(Vector2(300,295),16,1,Color.GOLD)
	world.walls = [Rect2(0,420,800,30)]
	world.add_rope(anchor,target,230,75,330)
	for i in 360: world.step(1.0/120.0,0,-1.0)
	var p: Vector2 = world.bodies[target].p
	check(p.is_finite() and p.y < 218 and p.y > 65, "target reaches the goal height by reeling")
	check(world.ropes[0].length >= 75 and world.ropes[0].length <= 330, "reel respects length limits")
	var other := world.add_body(Vector2(600,100),8,1,Color.WHITE,true)
	world.add_rope(target,other,310,200,350)
	check(world.components[anchor] == world.components[other], "connected bodies share a network")
	world.break_rope(1)
	check(world.components[anchor] != world.components[other], "breaking a connection splits the network")
	var rect := Rect2(10,10,20,20)
	check(world.circle_rect_push(Vector2(20,9),2,rect).y < 0, "wall contact pushes outward")
	print("RESULT: %d failure(s)" % failures)
	quit(1 if failures else 0)
