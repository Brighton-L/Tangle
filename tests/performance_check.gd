extends SceneTree
const World = preload("res://scripts/world.gd")
const Levels = preload("res://scripts/levels.gd")
func _initialize() -> void:
	for index in [0,15,19]:
		var data: Dictionary = Levels.all()[index]
		var w := World.new()
		Levels.populate(w,data)
		var start := Time.get_ticks_usec()
		for tick in 240: w.step(1.0/120,[0],-1)
		print("%s: %.3f s wall / 2 simulated s (headless)" % [data.title,(Time.get_ticks_usec()-start)/1000000.0])
	quit()
