extends RefCounted

# Orange bands mark a manually breakable link without changing its collision shape.
static func draw_markings(canvas:CanvasItem,a:Vector2,b:Vector2)->void:
 var delta:=b-a
 if delta.length_squared()<0.0001:return
 var along:=delta.normalized()
 var normal:=along.orthogonal()
 var gap:=minf(6.0,delta.length()*0.15)
 var half_width:=4.0
 var midpoint:Vector2=(a+b)*0.5
 for sign_value in [-1.0,1.0]:
  var center:Vector2=midpoint+along*gap*sign_value
  canvas.draw_line(center-normal*half_width,center+normal*half_width,Color("f1a45f"),2.5,true)

# A narrow piston rod and wider cylinder track the actual endpoint positions.
static func draw_actuator(canvas:CanvasItem,a:Vector2,b:Vector2)->void:
 var d:=b-a
 if d.length_squared()<0.0001:return
 canvas.draw_line(a,b,Color("e3d5f5"),3.0,true)
 canvas.draw_line(a.lerp(b,0.12),a.lerp(b,0.57),Color("8d6ab7"),9.0,true)
 canvas.draw_line(a.lerp(b,0.15),a.lerp(b,0.54),Color("bd9be2"),5.0,true)
 canvas.draw_circle(a,4.0,Color("e3d5f5"))
 canvas.draw_circle(b,4.0,Color("e3d5f5"))

static func draw_stationary(canvas:CanvasItem,a:Vector2,b:Vector2)->void:
 var d:=b-a
 if d.length_squared()<0.0001:return
 var n:=d.normalized().orthogonal()
 canvas.draw_line(a+n*3,b+n*3,Color("76c9d8"),2,true)
 canvas.draw_line(a-n*3,b-n*3,Color("76c9d8"),2,true)
