extends SceneTree
const World = preload("res://scripts/world.gd")
var failures := 0
func check(ok: bool, name: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL",name])
	if not ok: failures += 1
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var w := World.new()
	var light := w.add_body(Vector2(100,100),10,1,Color.WHITE)
	var heavy := w.add_body(Vector2(200,100),10,2,Color.WHITE)
	w.bodies[light].gravity = 0.0
	w.bodies[heavy].gravity = 0.0
	w.step(1.0/120,-1,0,light,1)
	var v: float = w.bodies[light].v.x
	check(v > 0,"right applies force")
	w.step(1.0/120,-1,0,heavy,1)
	check(w.bodies[heavy].v.x > 0 and w.bodies[heavy].v.x < v * 0.55,"same force accelerates heavy body less")
	var prev: float = w.bodies[light].v.x
	w.step(1.0/120,-1,0,light,0)
	check(w.bodies[light].v.x > prev * 0.99,"release preserves momentum")
	w.bodies[light].v = Vector2.ZERO
	w.step(1.0/120,-1,0,light,-1)
	check(w.bodies[light].v.x < 0,"left applies force")
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.select_at(game.world.bodies[game.target].p)
	check(game.selected_bodies == [game.target],"object selection takes precedence")
	game.select_at(Vector2(300,120))
	check(game.selected_bodies.is_empty(),"clicking rope clears object selection")
	game.select_at(Vector2(30,110))
	check(game.selected_bodies.is_empty(),"empty click deselects")
	game.select_at(game.world.bodies[game.target].p)
	game.paused = true
	var position: Vector2 = game.world.bodies[game.target].p
	Input.action_press("ui_left")
	Input.action_press("ui_right")
	game._physics_process(1.0/120)
	check(game.world.bodies[game.target].p == position,"pause stops simulation")
	game.paused = false
	game._physics_process(1.0/120)
	check(is_zero_approx(game.horizontal_input),"opposite directions cancel")
	Input.action_release("ui_left")
	Input.action_release("ui_right")
	game.reset_level()
	check(game.selected_bodies.is_empty(),"restart clears selection")
	game.queue_free()
	var track := World.new()
	var slider := track.add_body(Vector2(100,100),10,1,Color.WHITE)
	track.bodies[slider].rail = [Vector2(100,80),Vector2(100,160)]
	for i in 60: track.step(1.0/120,-1,0,slider,1)
	check(absf(track.bodies[slider].p.x - 100) < 0.01,"force respects slider rail")
	var wall := World.new()
	wall.walls.append(Rect2(120,-1000,20,3000))
	var ball := wall.add_body(Vector2(100,100),10,1,Color.WHITE)
	for i in 120: wall.step(1.0/120,-1,0,ball,1)
	check(wall.bodies[ball].p.x <= 110.01,"ordinary wall blocks sustained push")
	var tether := World.new()
	var anchor := tether.add_body(Vector2(100,100),5,1,Color.WHITE,true)
	var target := tether.add_body(Vector2(100,200),10,1,Color.WHITE)
	tether.add_rope(anchor,target,100,100,100)
	for i in 120: tether.step(1.0/120,-1,0,target,1)
	check(tether.bodies[target].p.distance_to(tether.bodies[anchor].p) < 130 and tether.components[anchor] == tether.components[target],"taut rope resists push and connectivity remains")
	print("RESULT: %d failure(s)" % failures)
	quit(1 if failures else 0)
