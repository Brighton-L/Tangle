extends SceneTree
const W=preload("res://scripts/world.gd")
const L=preload("res://scripts/levels.gd")
func _initialize()->void:
	var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/traveling_ramp_candidate.json"))
	for mode in ["idle","target_A","target_D","carrier_now","carrier_1s","carrier_2s"]:
		var w:=W.new()
		w.set_preset(d.get("preset","Snappy"))
		var target:=L.populate(w,d)
		var at_w:=Vector2.ZERO
		var best:=INF
		var bestpos:=Vector2.ZERO
		var contact:=0
		var goal:=Vector2(d.goal[0],d.goal[1])
		for tick in 960:
			var reels:Array=[]
			var objs:Array=[]
			var dir:=0.0
			var force:=0.0
			var start:=0 if mode=="carrier_now" else 120 if mode=="carrier_1s" else 240
			if mode.begins_with("carrier") and tick>=start and tick<start+360:
				reels=[0,1]
				dir=-1
				if tick==start:at_w=w.bodies[target].p
			if mode=="target_A" or mode=="target_D":
				objs=[target]
				force=-1 if mode=="target_A" else 1
			w.step(1.0/120,reels,dir,objs,force)
			if w.rope_overlaps_body(w.ropes[0],w.bodies[target]):contact+=1
			var dist:float=w.bodies[target].p.distance_to(goal)
			if dist<best:
				best=dist
				bestpos=w.bodies[target].p
			if tick%240==0:print("%s %.1f gold=%s blue=%s" % [mode,tick/120.0,w.bodies[target].p,w.bodies[1].p])
		print("RESULT %s contact=%d reel_start=%s min_goal_dist=%.1f p=%s threshold=%.1f"%[mode,contact,at_w,best,bestpos,d.goal[2]+w.bodies[target].r])
	quit()
