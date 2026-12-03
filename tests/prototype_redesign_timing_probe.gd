extends SceneTree
const W=preload("res://scripts/world.gd")
const L=preload("res://scripts/levels.gd")
func _initialize()->void:
 var which:String=OS.get_cmdline_user_args()[0]
 var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(("res://tests/fixtures/traveling_ramp_candidate.json" if which=="ramp" else "res://tests/fixtures/rope_deflector_candidate.json")))
 for start in [60,90,105,120,135,150,180,210,240]:
  var w:=W.new();w.set_preset(d.preset)
  var target:=L.populate(w,d)
  var goal:=Vector2(d.goal[0],d.goal[1]);var dwell:=0;var best:=INF
  for tick in 960:
   var reels:Array=[];var bodies:Array=[];var direction:=0.0;var force:=0.0
   if which=="ramp" and tick>=start and tick<start+360:reels=[0,1];bodies=[1];direction=-1
   if which=="deflector" and tick<start:reels=[0,1];bodies=[1];direction=1
   if which=="deflector" and tick>=start and tick<start+60:bodies=[target];force=1
   w.step(1.0/120,reels,direction,bodies,force)
   var dist:float=w.bodies[target].p.distance_to(goal);best=minf(best,dist)
   if dist<=d.goal[2]+w.bodies[target].r:dwell+=1
   else:dwell=0
   if dwell>=24:break
  print(which," timing=",start/120.0," result=",("complete" if dwell>=24 else "failed")," closest=",snapped(best,0.1))
 quit()
