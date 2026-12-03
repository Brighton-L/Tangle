extends SceneTree
const World = preload("res://scripts/world.gd")
const Levels = preload("res://scripts/levels.gd")
func _initialize() -> void:
	for index in [28,29]:
		var d: Dictionary = Levels.all()[index]
		var w := World.new()
		w.set_preset(d.get("preset","Snappy"))
		var target := Levels.populate(w,d)
		var begin := Time.get_ticks_usec()
		for tick in 240:
			var attached: Array = []
			for i in w.ropes.size():
				if w.ropes[i].active and (w.ropes[i].a == target or w.ropes[i].b == target): attached.append(i)
			w.step(1.0/120,attached,-1,[target],1)
		print("%s: %.3fs wall for 2s simulated (headless)" % [d.title,(Time.get_ticks_usec()-begin)/1000000.0])
	quit()
