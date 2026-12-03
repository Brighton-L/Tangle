extends RefCounted

static func draw(canvas:CanvasItem,p:Vector2,r:float,range_radius:float,power:float,repulse:bool,selected:bool)->void:
	var color:=Color("ee9baf") if repulse else Color("79d5e0")
	canvas.draw_arc(p,r+2,0,TAU,28,color,2,true)
	canvas.draw_string(ThemeDB.fallback_font,p+Vector2(-5,4),"+" if repulse else "−",HORIZONTAL_ALIGNMENT_LEFT,-1,15,color)
	if power>0.01:canvas.draw_arc(p,r+5,-PI*0.5,-PI*0.5+TAU*clampf(power/100.0,0,1),28,color.darkened(0.1),1.5,true)
	if selected:canvas.draw_arc(p,range_radius,0,TAU,64,Color(color.r,color.g,color.b,0.22),1,true)

static func draw_magnetic_marker(canvas:CanvasItem,p:Vector2,r:float)->void:
	canvas.draw_circle(p+Vector2(-r*0.65,-r*0.65),2.5,Color("9de0e3"))
