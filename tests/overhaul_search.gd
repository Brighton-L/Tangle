extends SceneTree
const World=preload("res://scripts/world.gd")
const Levels=preload("res://scripts/levels.gd")
func _initialize()->void:
	var f=FileAccess.open("res://reports/overhaul_candidates.json",FileAccess.READ)
	var data:Dictionary=JSON.parse_string(f.get_as_text())[0]
	var best := []
	for start_reel in [30,60,90,120,150]:
		for stop_reel in [150,210,300,480]:
			var w:=World.new()
			var target:=Levels.populate(w,data)
			var maxx:=0.0
			var atmax:=Vector2.ZERO
			for tick in 720:
				var reel:float=-1.0 if tick>=start_reel and tick<stop_reel else 0.0
				var push:float=1.0 if tick<360 else 0.0
				w.step(1.0/120,[0],reel,[target],push)
				var b:Vector2=w.bodies[target].p
				if b.x>maxx:
					maxx=b.x
					atmax=b
			best.append({"start":start_reel,"end":stop_reel,"max_x":maxx,"p":[atmax.x,atmax.y]})
	best.sort_custom(func(a,b):return a.max_x>b.max_x)
	for i in mini(8,best.size()):print(best[i])
	quit()
