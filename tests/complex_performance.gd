extends SceneTree
const World = preload("res://scripts/world.gd")
const Levels = preload("res://scripts/levels.gd")
const Mechanisms = preload("res://scripts/mechanisms.gd")
func _initialize() -> void:
	for index in [20,21]:
		var data: Dictionary = Levels.all()[index]
		var w := World.new()
		var target := Levels.populate(w,data)
		var m := Mechanisms.new()
		m.configure(w,data.mechanisms)
		var start := Time.get_ticks_usec()
		for tick in 240:
			m.step(w,1.0/120)
			w.step(1.0/120,[0],1,[target],1)
		print("%s: %.3fs wall for 2s simulated, headless" % [data.title,(Time.get_ticks_usec()-start)/1000000.0])
	quit()
