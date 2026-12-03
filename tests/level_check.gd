extends SceneTree
const World=preload("res://scripts/world.gd")
const Levels=preload("res://scripts/levels.gd")
const Mechanisms=preload("res://scripts/mechanisms.gd")
func _initialize()->void:
	var d:Dictionary=Levels.all()[0]
	var w:=World.new()
	var target:=Levels.populate(w,d)
	var m:=Mechanisms.new()
	m.configure(w,d.get("mechanisms",{}))
	var start:=Time.get_ticks_msec()
	for tick in 360:
		m.step(w,1.0/120)
		w.step(1.0/120,[],0,[2],-1)
	var stage:bool=m.signals.get("open",false) and m.doors[0].fraction>0.98
	var dwell:=0.0
	for tick in 1200:
		m.step(w,1.0/120)
		var reel:float=-1 if tick>=60 and tick<150 else 0
		w.step(1.0/120,[0],reel,[target],1)
		if w.bodies[target].p.distance_to(Vector2(d.goal[0],d.goal[1])) <= w.bodies[target].r+d.goal[2]:dwell+=1.0/120
		else:dwell=0
		if dwell>=0.2:break
	var ok:=stage and dwell>=0.2
	print("%s First Tug stage and overlap %.3f seconds; %.2fs wall time"%["PASS" if ok else "FAIL",dwell,(Time.get_ticks_msec()-start)/1000.0])
	quit(0 if ok else 1)
