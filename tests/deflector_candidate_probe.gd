extends SceneTree
const W=preload("res://scripts/world.gd")
const L=preload("res://scripts/levels.gd")
func _initialize()->void:
 var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/rope_deflector_candidate.json"))
 for mode in ["low", "high", "higher"]:
  var w:=W.new()
  w.set_preset(d.preset)
  var target:=L.populate(w,d)
  var hit:=0
  var left:=false
  var last:=Vector2.ZERO
  for tick in 720:
   var reels:Array=[]
   var objs:Array=[]
   var direction:=0.0
   var force:=0.0
   if tick<180 and mode!="low":
    reels=[0,1]
    direction=-1 if mode=="high" else 1
   if tick>=180 and tick<240:
    objs=[target]
    force=1
   w.step(1.0/120,reels,direction,objs,force)
   var overlaps:bool=w.rope_overlaps_body(w.ropes[0],w.bodies[target])
   if overlaps:
    if hit==0:print(mode," entry ",tick," pos=",w.bodies[target].p," velocity=",(w.bodies[target].p-w.bodies[target].old)*120," endpoint=",w.bodies[1].p)
    hit+=1
   if hit>0 and not overlaps and not left:
    left=true
    print(mode," exit ",tick," pos=",w.bodies[target].p," velocity=",(w.bodies[target].p-w.bodies[target].old)*120)
   if tick in [180,240,300,360,480,600,719]:print(mode," t=",tick/120.0," target=",w.bodies[target].p," endpoint=",w.bodies[1].p)
  print(mode," contact=",hit)
 quit()
