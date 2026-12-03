extends RefCounted

static func draw(canvas:CanvasItem,center:Vector2,radius:float,axis:Vector2,throttle:float,preview:bool)->void:
	if axis==Vector2.ZERO:
		canvas.draw_arc(center,radius+2,0,TAU,24,Color("f0a15a"),2,true)
		return
	var side:=Vector2(-axis.y,axis.x)
	var exit:=center-axis*(radius+5.0)
	canvas.draw_line(center-axis*radius*0.45,exit,Color("768d98"),maxf(5.0,radius*0.55),true)
	canvas.draw_line(exit-side*radius*0.35,exit+side*radius*0.35,Color("d5e0df"),2.0,true)
	if throttle>0.01:
		var length:=5.0+minf(throttle/100.0,2.0)*13.0
		var flame:=PackedVector2Array([exit+side*radius*0.25,exit-axis*length,exit-side*radius*0.25])
		canvas.draw_colored_polygon(flame,Color("ffd078").lerp(Color("ff7049"),clampf(throttle/150.0,0,1)))
	if preview:
		var tip:=center+axis*(radius+26.0)
		canvas.draw_line(center+axis*(radius+4.0),tip,Color("ffb76b"),1.5,true)
		canvas.draw_line(tip,tip-axis*7.0+side*4.0,Color("ffb76b"),1.5,true)
		canvas.draw_line(tip,tip-axis*7.0-side*4.0,Color("ffb76b"),1.5,true)
