extends SceneTree
const W=preload("res://scripts/world.gd")
const L=preload("res://scripts/levels.gd")
func _initialize()->void:
 var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/momentum_transfer_candidate.json"))
 var modes=["intended","idle","gold_A","gold_D","gold_W","gold_S","gold_WA","gold_WD","gold_SA","gold_SD","blue_A","blue_D","blue_W","blue_S","blue_WA","blue_WD","blue_SA","blue_SD","all_A","all_D","all_W","all_S","all_WA","all_WD","all_SA","all_SD"]
 var args=OS.get_cmdline_user_args()
 if args.size()>0:modes=[args[0]]
 for mode in modes:
  var w:=W.new();w.set_preset(d.preset);var target:=L.populate(w,d)
  var dwell:=0;var best:=INF;var contact:=false;var goal:=Vector2(d.goal[0],d.goal[1])
  for tick in 960:
   var bodies:Array=[];var reels:Array=[];var direction:=0.0;var force:=0.0
   if mode=="intended":
    if tick<30:bodies=[1];force=1
   elif mode!="idle":
    var parts:PackedStringArray=str(mode).split("_")
    if parts[0]=="gold":bodies=[target]
    if parts[0]=="blue":bodies=[1];reels=[0]
    if parts[0]=="all":bodies=[1,target];reels=[0]
    var keys:String=parts[1]
    if "W" in keys:direction=-1
    if "S" in keys:direction=1
    if "A" in keys:force=-1
    if "D" in keys:force=1
   w.step(1.0/120,reels,direction,bodies,force)
   if w.bodies[1].p.distance_to(w.bodies[target].p)<w.bodies[1].r+w.bodies[target].r+1:contact=true
   var dist:float=w.bodies[target].p.distance_to(goal);best=minf(best,dist)
   if dist<=d.goal[2]+w.bodies[target].r:dwell+=1
   else:dwell=0
   if dwell>=24:
    print(mode," COMPLETE at ",tick/120.0," blue_contact=",contact," gold=",w.bodies[target].p)
    break
  if dwell<24:print(mode," failed 8s closest=",snapped(best,0.1)," blue_contact=",contact)
 quit()
