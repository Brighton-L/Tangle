extends SceneTree
const World=preload("res://scripts/world.gd")
const Terrain=preload("res://scripts/terrain.gd")
func _initialize()->void:
 var rng:=RandomNumberGenerator.new();rng.seed=86521
 var failures:=0;var rejected:=0;var segment_rejected:=0
 for endpoints in [[Vector2(100,350),Vector2(500,250)],[Vector2(100,250),Vector2(500,350)],[Vector2(200,400),Vector2(210,30)],[Vector2(50,150),Vector2(750,151)],[Vector2(-50,-50),Vector2(5,8)]]:
  var w:=World.new();w.ramps=[Terrain.ramp_polygon(endpoints[0],endpoints[1])]
  var meta:Dictionary=w.ramp_collision_bounds()[0];var box:Rect2=meta.bounds.grow(80)
  for i in 5000:
   var a:=Vector2(rng.randf_range(box.position.x,box.end.x),rng.randf_range(box.position.y,box.end.y))
   var b:=Vector2(rng.randf_range(box.position.x,box.end.x),rng.randf_range(box.position.y,box.end.y))
   var r:=rng.randf_range(1,25)
   if not w.ramp_may_touch(a,b,r,meta):
    rejected+=1
    if Terrain.sweep_circle(a,b,r,w.ramps[0]).distance_to(b)>0.0001 or Terrain.circle_push(b,r,w.ramps[0]).length()>0.0001:failures+=1
   var c:=Vector2(rng.randf_range(box.position.x,box.end.x),rng.randf_range(box.position.y,box.end.y))
   var d:=Vector2(rng.randf_range(box.position.x,box.end.x),rng.randf_range(box.position.y,box.end.y))
   if not w.ramp_segment_may_touch(a,b,c,d,2.0,meta):
    segment_rejected+=1
    var collision:=false
    for t in [0.0,0.5,1.0]:
     var old:=c.lerp(d,t);var now:=a.lerp(b,t)
     if Terrain.sweep_circle(old,now,2,w.ramps[0]).distance_to(now)>0.0001 or Terrain.circle_push(now,2,w.ramps[0]).length()>0.0001:collision=true
    var interval:=Terrain.segment_polygon_interval(a,b,w.ramps[0])
    if interval.x>=0 and interval.y-interval.x>0.00001:collision=true
    if collision:failures+=1
 var split:=World.new()
 var a:=split.add_body(Vector2(50,100),8,1,Color.WHITE,true);var b:=split.add_body(Vector2(150,100),8,1,Color.WHITE,true)
 var c:=split.add_body(Vector2(50,100),8,1,Color.WHITE,true);var d:=split.add_body(Vector2(150,100),8,1,Color.WHITE,true)
 split.add_rope(a,b,100,80,120);split.add_rope(c,d,100,80,120)
 var connection:=split.add_rope(a,c,10,5,20);split.break_rope(connection);split.collide_ropes()
 var retained:bool=split.suppressed.has("0:1")
 for body in [c,d]:split.bodies[body].p+=Vector2(0,100)
 for i in range(1,split.ropes[1].n):split.ropes[1].p[i]+=Vector2(0,100)
 split.collide_ropes()
 var released:bool=not split.suppressed.has("0:1")
 if not retained or not released:failures+=1
 print(("PASS " if retained and released else "FAIL ")+"split collision suppression persists during overlap and clears after separation")
 print("%s conservative ramp filter: %d individual and %d swept-segment rejections, %d mismatches" % ["PASS" if failures==0 else "FAIL",rejected,segment_rejected,failures])
 quit(0 if failures==0 else 1)
