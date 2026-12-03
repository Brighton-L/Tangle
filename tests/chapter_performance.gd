extends SceneTree
const World = preload("res://scripts/world.gd")
const Levels = preload("res://scripts/levels.gd")
const Mechanisms = preload("res://scripts/mechanisms.gd")
func _initialize() -> void:
	for index in range(28,40):
		var data: Dictionary=Levels.all()[index]
		var w:=World.new()
		w.set_preset(data.get("preset","Snappy"))
		var target:=Levels.populate(w,data)
		var m:=Mechanisms.new()
		m.configure(w,data.get("mechanisms",{}))
		var ropes:Array=[]
		for i in w.ropes.size():
			if w.ropes[i].a==target or w.ropes[i].b==target: ropes.append(i)
		var start:=Time.get_ticks_usec()
		for tick in 240:
			m.step(w,1.0/120)
			w.step(1.0/120,ropes,-1,[target],1)
		print("%02d %s: %.3fs wall / 2 simulated seconds" % [index+1,data.title,(Time.get_ticks_usec()-start)/1000000.0])
	quit()
