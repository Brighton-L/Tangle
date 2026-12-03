extends SceneTree
const World=preload("res://scripts/world.gd")
func _initialize()->void:
 var w:=World.new()
 w.gravity_zones=[{"rect":Rect2(-100,-100,1000,600),"gravity":Vector2.ZERO}]
 var a:=w.add_body(Vector2(100,100),8,1,Color.WHITE,true)
 var b:=w.add_body(Vector2(700,100),8,1,Color.WHITE,true)
 var c:=w.add_body(Vector2(100,100),8,1,Color.WHITE,true)
 var d:=w.add_body(Vector2(700,110),8,1,Color.WHITE,true)
 w.add_rope(a,b,600,500,600);w.add_rope(c,d,601,500,601)
 var connector:=w.add_rope(a,c,20,10,20);w.break_rope(connector)
 var start:=Time.get_ticks_usec()
 for i in 30:w.step(1.0/120,[],0)
 print("suppressed split networks: %.2f ms/step, suppression pairs=%d, finite=%s" % [(Time.get_ticks_usec()-start)/30000.0,w.suppressed.size(),w.point(w.ropes[0],10).is_finite()])
 quit()
