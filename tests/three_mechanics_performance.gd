extends SceneTree
const W=preload("res://scripts/world.gd")
func _initialize()->void:
 var w:=W.new();w.gravity_zones=[{"rect":Rect2(-1000,-1000,10000,10000),"gravity":Vector2.ZERO}]
 for j in 20:
  var y:=20.0+j*35.0
  var a:=w.add_body(Vector2(50,y),4,1,Color.WHITE,true)
  var b:=w.add_body(Vector2(400,y),4,1,Color.WHITE,true)
  var c:=w.add_body(Vector2(200,y),4,1,Color.WHITE)
  var index:=w.add_link(a,b,350);w.add_sliding_joint(index,c);w.bodies[c].v=Vector2(20,5)
 var start:=Time.get_ticks_usec();var finite:=true;var peak:=0.0;var error:=0.0
 for i in 600:
  w.step(1.0/120,[],0)
  for j in w.sliding_joints:
   var b:Dictionary=w.bodies[j.body];finite=finite and b.p.is_finite() and b.v.is_finite();peak=maxf(peak,b.v.length())
   error=maxf(error,absf(b.p.y-w.bodies[w.links[j.guide].a].p.y))
 var us:=float(Time.get_ticks_usec()-start)/600.0
 print("20 sliders: %.3f ms/step, peak speed %.2f px/s, max perpendicular error %.2f px, finite=%s" % [us/1000.0,peak,error,finite]);quit(0 if finite else 1)
