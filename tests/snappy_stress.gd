extends SceneTree
const World = preload("res://scripts/world.gd")
var failures := 0
func check(ok: bool, label: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL",label])
	if not ok: failures += 1
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var w := World.new()
	w.set_preset("Snappy")
	var a := w.add_body(Vector2(200,60),5,1,Color.WHITE,true)
	var b := w.add_body(Vector2(200,200),15,1000,Color.WHITE)
	w.add_rope(a,b,140,40,200)
	var slow := 250.0
	for tick in 240:
		var prev: float = w.ropes[0].length
		w.step(1.0/120,[0],-1)
		if tick > 60: slow = minf(slow,(prev-w.ropes[0].length)*120)
	print("overload min speed=%.2f length=%.2f load=%.2f" % [slow,w.ropes[0].length,w.ropes[0].load])
	check(slow < 1 and w.ropes[0].length > w.ropes[0].min+1, "Snappy stalls on 1000 kg overload")
	var light := World.new()
	var heavy := World.new()
	light.set_preset("Snappy")
	heavy.set_preset("Snappy")
	light.add_body(Vector2(100,100),10,1,Color.WHITE)
	heavy.add_body(Vector2(100,100),10,2,Color.WHITE)
	for tick in 60:
		light.step(1.0/120,-1,0,0,1)
		heavy.step(1.0/120,-1,0,0,1)
	check(light.bodies[0].p.x-100 > (heavy.bodies[0].p.x-100)*1.9, "heavier object accelerates less")
	var g = load("res://scenes/fun_lab.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	var started := Time.get_ticks_msec()
	for experiment in 5:
		g.lab_index = experiment
		g.reset_level()
		for tick in 240:
			var selected: Array = []
			for i in g.world.bodies.size():
				if g.world.bodies[i].inv > 0: selected.append(i)
			g.world.step(1.0/120,range(g.world.ropes.size()),-1,selected,1)
		var finite := true
		for body in g.world.bodies:
			if not body.p.is_finite() or not body.v.is_finite(): finite = false
		for rope in g.world.ropes:
			for point in rope.p:
				if not point.is_finite(): finite = false
		check(finite,"Snappy lab %d remains finite for 2 seconds" % experiment)
	print("Five lab scenarios: %.3fs wall time for 10 simulated seconds (headless)" % ((Time.get_ticks_msec()-started)/1000.0))
	g.queue_free()
	print("RESULT: %d failure(s)" % failures)
	quit(1 if failures else 0)
