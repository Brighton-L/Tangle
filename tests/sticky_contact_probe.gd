extends SceneTree
const W=preload("res://scripts/world.gd")
func _initialize()->void:
 for initial_speed in [0.0,100.0,300.0,600.0]:
  var w:=W.new();var bi:=w.add_body(Vector2(100,60),10,1,Color.PINK)
  w.bodies[bi].sticky=true;w.bodies[bi].sticky_strength=2000.0;w.bodies[bi].v=Vector2(0,initial_speed)
  w.adhesives.append(Rect2(0,100,200,15));w.walls.append(w.adhesives[0])
  var attached:=0;var detached:=0;var prior:=false;var first:=-1
  for step_index in 300:
   w.step(1.0/120.0,[],0,[])
   var now:bool=w.bodies[bi].has("stuck_at")
   if now and not prior:
    attached+=1
    if first<0:first=step_index
   if prior and not now:detached+=1
   prior=now
  print("speed=",initial_speed," first=",first," attached=",attached," detached=",detached," final=",prior," y=",w.bodies[bi].p.y," vy=",w.bodies[bi].v.y)
 for strength in [2000.0,20000.0]:
  var direct:=W.new();var sticky:=direct.add_body(Vector2(100,90),10,1,Color.PINK);direct.bodies[sticky].sticky=true;direct.bodies[sticky].sticky_strength=strength;direct.adhesives.append(Rect2(0,100,300,15));direct.walls.append(direct.adhesives[0])
  direct.step(1.0/120.0,[],0,[])
  var direct_breaks:=0;var was:bool=direct.bodies[sticky].has("stuck_at")
  for i in 300:
   direct.step(1.0/120.0,[],0,[sticky],1.0)
   var now:bool=direct.bodies[sticky].has("stuck_at")
   if was and not now:direct_breaks+=1
   was=now
  print("direct push strength=",strength," breaks=",direct_breaks," final_stuck=",was)
  var linked:=W.new();var a:=linked.add_body(Vector2(100,90),10,1,Color.PINK);var b:=linked.add_body(Vector2(100,50),10,1,Color.WHITE)
  linked.bodies[a].sticky=true;linked.bodies[a].sticky_strength=strength;linked.add_link(a,b,40)
  linked.adhesives.append(Rect2(0,100,300,15));linked.walls.append(linked.adhesives[0]);linked.step(1.0/120.0,[],0,[])
  var linked_breaks:=0;was=linked.bodies[a].has("stuck_at")
  for i in 300:
   linked.step(1.0/120.0,[],0,[b],1.0)
   var now:bool=linked.bodies[a].has("stuck_at")
   if was and not now:linked_breaks+=1
   was=now
  print("linked push strength=",strength," breaks=",linked_breaks," final_stuck=",was," upper=",linked.bodies[b].p)
 quit()
