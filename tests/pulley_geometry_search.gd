extends SceneTree
const World=preload("res://scripts/world.gd")
const M=preload("res://scripts/mechanisms.gd")
func point_on_path(points:Array,t:float)->Vector2:
	var total:=0.0
	for i in range(points.size()-1):total+=points[i].distance_to(points[i+1])
	var left:=total*t
	for i in range(points.size()-1):
		var length:float=points[i].distance_to(points[i+1])
		if left<=length:return points[i].lerp(points[i+1],left/length)
		left-=length
	return points[-1]
func _initialize()->void:
	for x in [340,345,350,355,360]:
		for length in [345,360,375]:
			var w:=World.new()
			w.set_preset("Snappy")
			var a:=w.add_body(Vector2(260,260),16,3,Color.WHITE)
			var b:=w.add_body(Vector2(500,260),16,0.2,Color.WHITE)
			w.bodies[a].rail=[Vector2(80,260),Vector2(260,260)]
			w.bodies[b].rail=[Vector2(500,100),Vector2(500,400)]
			w.walls=[Rect2(0,420,800,30),Rect2(x,180,60,240)]
			var path:Array=[Vector2(260,260),Vector2(x-5,175),Vector2(x+65,175),Vector2(500,260)]
			var ri:=w.add_rope(a,b,length,260,400)
			var rope:Dictionary=w.ropes[ri]
			for i in range(1,rope.n):
				rope.p[i]=point_on_path(path,float(i)/rope.n)
				rope.old[i]=rope.p[i]
			var m:=M.new()
			var worst:=0.0
			var crossings:=0
			var y2:=0.0
			for tick in 600:
				w.step(1.0/120,[],0,[a],-1)
				if tick==240:y2=w.bodies[b].p.y
				for i in rope.n:
					var overlap:=m.segment_overlap(w.point(rope,i),w.point(rope,i+1),w.walls[1].grow(-0.1))
					if overlap>=0:
						crossings+=1
						worst=maxf(worst,overlap)
			var rise:float=260-w.bodies[b].p.y
			var progress:float=y2-w.bodies[b].p.y
			print("x=%d length=%d rise=%.1f late_rise=%.1f crossings=%d worst=%.2f"%[x,length,rise,progress,crossings,worst])
	quit()
