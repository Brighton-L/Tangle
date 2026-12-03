extends SceneTree
const World = preload("res://scripts/world.gd")
var failures := 0
func check(ok: bool, label: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL",label])
	if not ok: failures += 1
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var game = load("res://scenes/fun_lab.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.lab_index = 2
	game.reset_level()
	game.select_at(game.world.bodies[1].p)
	game.select_at(game.world.bodies[2].p,true)
	check(game.selected_bodies.size() == 2 and game.attached_ropes() == [0,1],"two objects select two connected ropes without duplication")
	var first: float = game.world.ropes[0].length
	var second: float = game.world.ropes[1].length
	Input.action_press("ui_up")
	Input.action_press("ui_right")
	for i in 20: game._physics_process(1.0/120)
	Input.action_release("ui_up")
	Input.action_release("ui_right")
	check(game.world.ropes[0].length < first and game.world.ropes[1].length < second,"multiple attached ropes reel with object force")
	game.select_at(game.world.bodies[2].p,true)
	check(game.selected_bodies == [1],"shift toggles only clicked object")
	game.world.break_rope(0)
	check(not game.attached_ropes().has(0),"broken rope is excluded")
	game.reset_level()
	check(game.selected_bodies.is_empty(),"restart clears selection")
	game.queue_free()
	print("RESULT: %d failure(s)" % failures)
	quit(1 if failures else 0)
