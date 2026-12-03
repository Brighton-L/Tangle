extends SceneTree
var failures:=0
func check(ok:bool,label:String)->void:
 print(("PASS " if ok else "FAIL ")+label)
 if not ok:failures+=1
func _initialize()->void:call_deferred("run")
func run()->void:
 var e=load("res://scenes/level_editor.tscn").instantiate();root.add_child(e);await process_frame
 e.place("Target",Vector2(100,200));e.place("Anchor",Vector2(100,50));e.place("Goal",Vector2(500,200))
 e.tool="Breakable";e.add_connection(0,1)
 e.model.data.bodies[0].gravity_scale=0.0;e.model.data.bodies[0].velocity_x=15.0
 e.model.data.ropes[0].reel_speed=37.0;e.model.data.ropes[0].reel_force=9999.0
 e.place_rect("Plate",Rect2(80,216,40,12));e.place_rect("Door",Rect2(400,200,20,100));e.place_rect("Fan",Rect2(50,100,200,200))
 e.place_rect("Gravity zone",Rect2(40,40,300,300));e.place_rect("Moving wall",Rect2(550,250,30,30));e.place("Rotor",Vector2(600,100))
 e.connect_signal({"kind":"plates","index":0},{"kind":"doors","index":0})
 e.connect_signal({"kind":"plates","index":0},{"kind":"fans","index":0})
 e.connect_signal({"kind":"plates","index":0},{"kind":"bodies","index":2})
 check(e.model.data.mechanisms.doors[0].source==e.model.data.mechanisms.plates[0].id and e.model.data.mechanisms.bindings.size()==2,"connect one trigger to door, fan and rotor")
 e.start_playtest()
 var p=e.playtest
 check(p!=null,"start actual playtest")
 if p:
  check(p.world.bodies[0].gravity==0.0 and p.world.bodies[0].v.x==15.0,"gravity scale and initial velocity")
  check(p.world.ropes[0].speed==37.0 and p.world.ropes[0].force==9999.0 and p.world.ropes[0].type=="breakable","rope overrides and breakable")
  check(p.world.gravity_zones.size()==1 and p.world.fans.size()==1 and p.world.moving_walls.size()==1,"world has zone, fan and moving wall")
  var old:Vector2=p.world.walls[p.world.moving_walls[0].index].position
  p._physics_process(1.0/120)
  check(p.mechanisms.signals.get(e.model.data.mechanisms.plates[0].id,false),"plate activates signal")
  check(p.world.fans[0].get("enabled",false) and p.mechanisms.doors[0].fraction>0 and p.world.bodies[2].rotor.get("enabled",false),"signal activates fan, door and rotor")
  for i in 120:p._physics_process(1.0/120)
  check(p.world.walls[p.world.moving_walls[0].index].position.distance_to(old)>1,"moving wall moves")
  e.end_playtest()
 var malformed:Dictionary=e.model.data.duplicate(true);malformed.ropes[0].a=99
 check(not e.model.validation(malformed).is_empty(),"invalid rope endpoint rejected")
 malformed=e.model.data.duplicate(true);malformed.gravity_zones[0].gravity="bad"
 check(not e.model.validation(malformed).is_empty(),"invalid gravity rejected")
 print("RESULT failures=",failures);quit(1 if failures else 0)
