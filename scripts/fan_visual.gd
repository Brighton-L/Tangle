extends RefCounted

# These values control drawing only; they do not affect the force region or physics.
const MAX_RADIUS := 26.0
const BLADE_COUNT := 4

static func angular_speed(force:Vector2) -> float:
 return clampf(force.length()/500.0,0.0,3.0)*4.0

static func advance_phase(phase:float,force:Vector2,delta:float,enabled:bool) -> float:
 if not enabled:return phase
 return fposmod(phase+angular_speed(force)*maxf(0.0,delta),TAU)

# Shared world/editor geometry keeps the icon and airflow arrow in the force region.
static func layout(rect:Rect2,force:Vector2) -> Dictionary:
 var radius:=minf(MAX_RADIUS,minf(rect.size.x,rect.size.y)*0.27)
 var direction:=force.normalized()
 var center:=rect.get_center()
 if direction.length_squared()>0:
  var horizontal:=maxf(0.0,rect.size.x*0.5-radius-4.0)/maxf(absf(direction.x),0.00001)
  var vertical:=maxf(0.0,rect.size.y*0.5-radius-4.0)/maxf(absf(direction.y),0.00001)
  center-=direction*minf(horizontal,vertical)*0.55
 var start:=center+direction*(radius+3.0)
 var end:=center+direction*(radius+maxf(5.0,radius*0.9))
 var bounds:=rect.grow(-minf(2.0,minf(rect.size.x,rect.size.y)*0.1))
 start=start.clamp(bounds.position,bounds.end)
 end=end.clamp(bounds.position,bounds.end)
 return {"center":center,"radius":radius,"direction":direction,"arrow_start":start,"arrow_end":end}

static func draw(canvas:CanvasItem,rect:Rect2,force:Vector2,phase:float,enabled:bool) -> void:
 if rect.size.x<=0 or rect.size.y<=0:return
 # The translucent outline is the existing non-solid airflow region, not a collider.
 var tint:=Color(0.30,0.75,0.85,0.10 if enabled else 0.05)
 var border:=Color(0.4,0.8,0.9,0.50 if enabled else 0.24)
 canvas.draw_rect(rect,tint)
 canvas.draw_rect(rect,border,false,1.0)
 var g:=layout(rect,force)
 var center:Vector2=g.center;var radius:float=g.radius;var direction:Vector2=g.direction
 if radius<1.0:return
 var rim:=Color("8dc6cd") if enabled else Color("657d81")
 var blade:=Color("8abac1") if enabled else Color("657a7e")
 canvas.draw_circle(center,radius,Color(0.10,0.17,0.20,0.85))
 canvas.draw_arc(center,radius,0,TAU,32,rim,1.5,true)
 canvas.draw_arc(center,radius*0.87,0,TAU,32,Color(0.48,0.67,0.70,0.45),1.0,true)
 for i in BLADE_COUNT:
  var a:=phase+TAU*float(i)/BLADE_COUNT
  var blade_points:=PackedVector2Array([
   center+Vector2.from_angle(a-0.38)*radius*0.24,
   center+Vector2.from_angle(a-0.12)*radius*0.76,
   center+Vector2.from_angle(a+0.31)*radius*0.70,
   center+Vector2.from_angle(a+0.40)*radius*0.22
  ])
  canvas.draw_colored_polygon(blade_points,blade)
 # A central hub and four small fixed fasteners make the rotor read as mechanical.
 canvas.draw_circle(center,radius*0.20,Color("233a40"))
 canvas.draw_arc(center,radius*0.20,0,TAU,20,rim,1.0,true)
 if radius>=8.0:
  for i in 4:
   canvas.draw_circle(center+Vector2.from_angle(TAU*i/4.0+PI/4.0)*radius*0.92,1.0,rim)
 if direction.length_squared()>0:
  var a:Vector2=g.arrow_start;var b:Vector2=g.arrow_end
  if a.distance_to(b)>1.5:
   var arrow_size:=minf(5.0,a.distance_to(b)*0.45)
   canvas.draw_line(a,b,rim,1.5,true)
   canvas.draw_line(b,b-direction*arrow_size+direction.orthogonal()*arrow_size*0.55,rim,1.5,true)
   canvas.draw_line(b,b-direction*arrow_size-direction.orthogonal()*arrow_size*0.55,rim,1.5,true)
