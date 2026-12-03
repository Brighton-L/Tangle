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
	check(game.world.preset_name == "Snappy", "lab defaults to Snappy")
	var initial: Vector2 = game.world.bodies[1].p
	game.reset_level()
	check(game.world.preset_name == "Snappy" and game.world.bodies[1].p == initial and game.world.ropes[0].speed == 200, "restart retains Snappy and initial geometry")
	game.lab_index = 2
	game.reset_level()
	game.select_at(game.world.bodies[1].p)
	check(game.selected_bodies == [1] and game.attached_ropes() == [0,1], "one object selects its two directly attached ropes")
	game.select_at(game.world.bodies[2].p,true)
	check(game.selected_bodies.size() == 2 and game.attached_ropes() == [0,1], "two selected endpoints do not duplicate shared rope")
	var old0: float = game.world.ropes[0].length
	var old1: float = game.world.ropes[1].length
	Input.action_press("ui_up")
	Input.action_press("ui_right")
	game._physics_process(1.0/120)
	Input.action_release("ui_up")
	Input.action_release("ui_right")
	var movement: float = old1 - game.world.ropes[1].length
	check(absf(movement - 200.0/120) < 0.01 and old0 > game.world.ropes[0].length, "each attached rope reels once with simultaneous push")
	game.world.ropes[1].reelable = false
	check(game.attached_ropes() == [0], "explicitly non-reelable rope is excluded")
	game.world.ropes[1].reelable = true
	game.world.ropes[0].load = game.world.ropes[0].force
	var stalled: float = game.world.ropes[0].length
	var moving: float = game.world.ropes[1].length
	game.world.step(1.0/120,game.attached_ropes(),-1)
	check(is_equal_approx(game.world.ropes[0].length,stalled) and game.world.ropes[1].length < moving, "stalled rope does not stop another")
	game.select_at(game.world.bodies[2].p,true)
	check(game.selected_bodies == [1], "shift-click toggles an object off")
	game.select_at(Vector2(20,110))
	check(game.selected_bodies.is_empty(), "empty click clears selection")
	game.select_at(game.world.bodies[0].p)
	check(game.selected_bodies.is_empty(), "fixed anchor cannot be selected")
	game.select_at(game.world.point(game.world.ropes[0],int(game.world.ropes[0].n/2)))
	check(game.selected_bodies.is_empty(), "clicking a rope does not select it")
	game.select_at(game.world.bodies[1].p)
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_ESCAPE
	game._unhandled_input(key)
	check(game.selected_bodies.is_empty(), "Escape clears selection")
	game.selected_bodies.append(1)
	game.paused = true
	var before: Vector2 = game.world.bodies[1].p
	game._physics_process(1.0/120)
	check(game.world.bodies[1].p == before, "pause freezes physics")
	game.reset_level()
	check(game.selected_bodies.is_empty() and not game.paused, "restart clears selection and pause")
	game.selected_bodies.append(999)
	game._physics_process(1.0/120)
	check(game.selected_bodies.is_empty(), "out-of-range deleted selection is pruned")
	for i in 5:
		game.lab_index = i
		game.reset_level()
		check(not game.world.ropes.is_empty(), "lab scenario %d loads a rope" % i)
	var world := World.new()
	var body := world.add_body(Vector2(100,100),10,1,Color.WHITE)
	world.bodies[body].gravity = 0
	for tick in 30: world.step(1.0/120,-1,0,body,1)
	check(world.tuning.push_force == 700.0 and world.bodies[body].p.x > 100, "default Snappy push produces movement")
	game.queue_free()
	print("RESULT: %d failure(s)" % failures)
	quit(1 if failures else 0)
