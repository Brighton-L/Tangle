extends SceneTree
const Profile=preload("res://tests/performance_profile_world.gd")
const Levels=preload("res://scripts/levels.gd")
const T=preload("res://scripts/terrain.gd")
func equivalent(a:Variant,b:Variant)->bool:
 if a is bool or b is bool:return a is bool and b is bool and a==b
 if (a is int or a is float) and (b is int or b is float):return absf(float(a)-float(b))<0.001
 if a is Array and b is Array:
  if a.size()!=b.size():return false
  for i in a.size():
   if not equivalent(a[i],b[i]):return false
  return true
 if a is Dictionary and b is Dictionary:
  if a.size()!=b.size():return false
  for key in a:
   if not b.has(key) or not equivalent(a[key],b[key]):return false
  return true
 return a==b
func _initialize()->void:
 var args:=OS.get_cmdline_user_args();var snapshot:=[]
 for which in ["Sideways","The Hammock","The Transfer","The Knot","ramp_networks"]:
  var w:=Profile.new();var target:=-1
  if which=="ramp_networks":
   w.walls=Levels.base_walls([]);w.ramps=[T.ramp_polygon(Vector2(180,380),Vector2(600,240)),T.ramp_polygon(Vector2(80,390),Vector2(160,320))]
   for i in 5:
    var a:=w.add_body(Vector2(100+i*125,80),8,1,Color.WHITE,true)
    var b:=w.add_body(Vector2(130+i*110,300),14,1,Color.WHITE)
    w.add_rope(a,b,260,100,400)
   target=1
  else:
   for d in Levels.all():
    if d.title==which:target=Levels.populate(w,d);break
  var selected:Array=[]
  for i in w.ropes.size():
   if w.ropes[i].a==target or w.ropes[i].b==target:selected.append(i)
  var samples:Array=[];var start:=Time.get_ticks_usec()
  for tick in 120:
   w.step(1.0/120,selected,-1,[target],1)
   if tick in [0,29,59,119]:
    var positions:Array=[]
    for body in w.bodies:positions.append([body.p.x,body.p.y,body.v.x,body.v.y])
    var points:Array=[]
    for rope in w.ropes:
     var mid:Vector2=w.point(rope,int(rope.n/2));points.append([mid.x,mid.y,rope.length,rope.active])
    samples.append({"tick":tick,"bodies":positions,"ropes":points})
  var elapsed:=Time.get_ticks_usec()-start;var counts:Dictionary=w.profile_us
  var profile_sum:=0
  for value in counts.values():profile_sum+=value
  print("%s: %.2f ms/step total; constraints/other %.2f, bodies %.2f, environment %.2f, rope-body %.2f, rope-rope %.2f" % [which,elapsed/120000.0,(elapsed-profile_sum)/120000.0,counts.body/120000.0,counts.rope_environment/120000.0,counts.rope_body/120000.0,counts.rope_rope/120000.0])
  snapshot.append({"name":which,"samples":samples})
 if not args.is_empty() and args[0]=="--verify":
  var expected:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/physics_preoptimization_reference.json"))
  var ok:bool=expected is Array and equivalent(snapshot,expected)
  print(("PASS " if ok else "FAIL ")+"sampled trajectories match the pre-optimization reference within 0.001")
  quit(0 if ok else 1)
  return
 if not args.is_empty():
  var f:=FileAccess.open(args[0],FileAccess.WRITE);f.store_string(JSON.stringify(snapshot));f.close()
 quit()
