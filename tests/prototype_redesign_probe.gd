extends SceneTree
const W=preload("res://scripts/world.gd")
const L=preload("res://scripts/levels.gd")
func _initialize()->void:
 var args=OS.get_cmdline_user_args()
 var which:String=args[0] if args.size()>0 else "ramp"
 var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(("res://tests/fixtures/traveling_ramp_candidate.json" if which=="ramp" else "res://tests/fixtures/rope_deflector_candidate.json")))
 var modes=["solution","idle","target_A","target_D","target_W","target_S","target_WA","target_WD","target_SA","target_SD","carrier_W","carrier_S","all_A","all_D","all_W","all_S","all_WA","all_WD","all_SA","all_SD"]
 if args.size()>1:modes=[args[1]]
 for mode in modes:
  var w:=W.new()
  w.set_preset(d.preset)
  var target:=L.populate(w,d)
  var goal:=Vector2(d.goal[0],d.goal[1])
  var dwelling:=0
  var won:=false
  var contact:=0
  var best:=INF
  for tick in (int(args[2])*120 if args.size()>2 else 960):
   var reels:Array=[]
   var objs:Array=[]
   var direction:=0.0
   var force:=0.0
   if mode=="solution":
    if which=="ramp" and tick>=120 and tick<480: reels=[0,1];direction=-1;objs=[1]
    if which=="deflector" and tick<180: reels=[0,1];direction=1;objs=[1]
    if which=="deflector" and tick>=180 and tick<240: objs=[target];force=1
   elif mode!="idle":
    var parts=mode.split("_")
    if parts[0]=="target":objs=[target]
    if parts[0]=="carrier":objs=[1]
    if parts[0]=="all":objs=[1,target]
    var keys:String=parts[1]
    if "W" in keys:direction=-1
    if "S" in keys:direction=1
    if "A" in keys:force=-1
    if "D" in keys:force=1
    if objs.has(1):reels=[0,1]
   w.step(1.0/120,reels,direction,objs,force)
   if w.rope_overlaps_body(w.ropes[0],w.bodies[target]):contact+=1
   var dist:float=w.bodies[target].p.distance_to(goal)
   best=minf(best,dist)
   if dist<=d.goal[2]+w.bodies[target].r:dwelling+=1
   else:dwelling=0
   if dwelling>=24:
    won=true
    print(which," ",mode," COMPLETE t=",tick/120.0," contact=",contact," p=",w.bodies[target].p)
    break
  if not won:print(which," ",mode," failed min=",snapped(best,0.1)," contact=",contact)
 quit()
