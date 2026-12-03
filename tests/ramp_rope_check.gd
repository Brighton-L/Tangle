extends SceneTree
const W=preload("res://scripts/world.gd")
const T=preload("res://scripts/terrain.gd")
func _initialize()->void:
 var w:=W.new();w.ramps=[T.ramp_polygon(Vector2(180,350),Vector2(420,230))]
 var a:=w.add_body(Vector2(100,180),8,1,Color.WHITE,true);var b:=w.add_body(Vector2(500,180),8,1,Color.WHITE,true)
 var ri:=w.add_rope(a,b,500,400,520);var contact:=false;var penetration:=0.0;var max_speed:=0.0
 for tick in 240:
  w.step(1.0/120,[],0)
  var rope:Dictionary=w.ropes[ri]
  for i in range(1,rope.n):
   var p:Vector2=w.point(rope,i);var old:Vector2=w.old_point(rope,i)
   max_speed=maxf(max_speed,p.distance_to(old)*120)
   penetration=maxf(penetration,T.circle_push(p,w.ROPE_RADIUS,w.ramps[0]).length())
   if Geometry2D.get_closest_point_to_segment(p,w.ramps[0][0],w.ramps[0][1]).distance_to(p)<3.0:contact=true
 var ok:=contact and penetration<1.0 and max_speed<2000
 print(("PASS " if ok else "FAIL "),"rope particles reach and interact with ramp: contact=",contact," max penetration=",penetration," max particle speed=",max_speed)
 quit(0 if ok else 1)
