extends SceneTree
const World = preload("res://scripts/world.gd")
const M = preload("res://scripts/mechanisms.gd")
func _initialize() -> void:
	var w := World.new()
	w.walls = [Rect2(0,420,800,30)]
	var a := w.add_body(Vector2(220,100),7,1,Color.WHITE,true)
	var b := w.add_body(Vector2(250,280),16,1,Color.WHITE)
	var c := w.add_body(Vector2(450,100),7,1,Color.WHITE,true)
	w.bodies[c].rotor = {"center":Vector2(450,100),"radius":15.0,"phase":0.0,"speed":0.5}
	var d := w.add_body(Vector2(430,270),16,1,Color.WHITE)
	w.add_rope(a,b,200,100,250)
	w.add_rope(c,d,190,100,250)
	w.ropes[1].type = "breakable"
	w.ropes[1].break_force = 60.0
	w.ropes[1].break_delay = 0.3
	w.moving_walls.append({"index":w.walls.size(),"origin":Vector2(330,280),"size":Vector2(50,140),"offset":Vector2(40,0),"speed":0.25})
	w.walls.append(Rect2(330,280,50,140))
	var m := M.new()
	m.configure(w,{"switches":[{"id":"s","rect":[300,250,20,20],"mode":"once"}],"doors":[{"id":"d","source":"s","rect":[550,260,20,160],"offset":[0,-180],"speed":120}]})
	var started := Time.get_ticks_msec()
	var valid := true
	var broke := false
	var max_speed := 0.0
	for tick in 360:
		m.step(w,1.0/120)
		w.step(1.0/120,[0,1],-1,[b,d],1)
		for e in w.events:
			if e.type == "break": broke = true
		for body in w.bodies:
			if not body.p.is_finite() or not body.v.is_finite(): valid = false
			max_speed = maxf(max_speed,body.v.length())
	var secs := (Time.get_ticks_msec()-started)/1000.0
	print("%s 3s combined scenario finite=%s max_speed=%.1f break=%s wall=%.3fs" % ["PASS" if valid else "FAIL",valid,max_speed,broke,secs])
	quit(0 if valid else 1)
