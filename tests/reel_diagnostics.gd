extends SceneTree
const World = preload("res://scripts/world.gd")
func _initialize() -> void:
	var w := World.new()
	var a := w.add_body(Vector2(300,65),8,1,Color.WHITE,true)
	var b := w.add_body(Vector2(300,295),16,1,Color.GOLD)
	w.add_rope(a,b,230,75,330)
	var stopped := 0
	for tick in 240:
		var old_length: float = w.ropes[0].length
		w.step(1.0/120,0,-1)
		if absf(w.ropes[0].length-old_length) < 0.1 and w.ropes[0].length > 75.1: stopped += 1
		if tick % 12 == 0:
			var actual := 0.0
			for i in w.ropes[0].n: actual += w.point(w.ropes[0],i).distance_to(w.point(w.ropes[0],i+1))
			print("%.2f y=%.1f length=%.1f actual=%.1f reel=%.2f load=%.1f vy=%.1f" % [tick/120.0,w.bodies[b].p.y,w.ropes[0].length,actual,(old_length-w.ropes[0].length)*120,w.ropes[0].load,w.bodies[b].v.y])
	print("stalled ticks: ",stopped)
	quit()
