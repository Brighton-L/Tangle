extends SceneTree
const World=preload("res://scripts/world.gd")
const Levels=preload("res://scripts/levels.gd")
const Mechanisms=preload("res://scripts/mechanisms.gd")
func _initialize()->void:
	var d:Dictionary=Levels.all()[39]
	var w:=World.new()
	w.set_preset(d.preset)
	var target:=Levels.populate(w,d)
	var m:=Mechanisms.new()
	m.configure(w,d.mechanisms)
	var start:=Time.get_ticks_usec()
	for tick in 240:
		m.step(w,1.0/120)
		w.step(1.0/120,[0],-1,[target],1)
	print("Knot: %.3fs wall / 2 simulated seconds, headless" % ((Time.get_ticks_usec()-start)/1000000.0))
	quit()
