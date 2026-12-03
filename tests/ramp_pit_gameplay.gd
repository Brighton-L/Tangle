extends SceneTree
const M=preload("res://scripts/editor_model.gd")
const L=preload("res://scripts/levels.gd")
var failures:=0
func check(ok:bool,label:String)->void:
 print(("PASS " if ok else "FAIL ")+label)
 if not ok:failures+=1
func _initialize()->void:call_deferred("run")
func drag(c:Control,a:Vector2,b:Vector2)->void:
 var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.position=c.to_screen(a);c._gui_input(e)
 var m:=InputEventMouseMotion.new();m.position=c.to_screen(b);m.relative=c.to_screen(b)-c.to_screen(a);c._gui_input(m)
 e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=false;e.position=c.to_screen(b);c._gui_input(e)
func base()->Dictionary:
 var d:=M.blank();d.goal=[700,80,20];d.bodies=[{"p":[100,100],"r":10,"mass":1,"target":true}];return d
func start(e,d:Dictionary):
 e.model.data=e.model.normalize(d);e.start_playtest();var g=e.playtest
 if g:g.set_physics_process(false)
 return g
func run()->void:
 var e=load("res://scenes/level_editor.tscn").instantiate();root.add_child(e);await process_frame
 e.snap_enabled=false;e.model.directory="/tmp/tangle-ramp-pit-test"
 e.tool="Ramp";drag(e.canvas,Vector2(100,350),Vector2(300,250))
 check(e.model.data.ramps.size()==1 and e.model.data.ramps[0].a==[100.0,350.0],"ramp tool places exact endpoints")
 e.tool="Select";drag(e.canvas,Vector2(300,250),Vector2(360,220))
 check(e.model.data.ramps[0].b==[360.0,220.0],"drag ramp endpoint to resize and change incline")
 e.model.undo();check(e.model.data.ramps[0].b==[300.0,250.0],"undo ramp endpoint change")
 e.model.redo();check(e.model.data.ramps[0].b==[360.0,220.0],"redo ramp endpoint change")
 e.tool="Select";drag(e.canvas,Vector2(260,315),Vector2(280,325))
 check(e.model.data.ramps[0].a==[120.0,360.0] and e.model.data.ramps[0].b==[380.0,230.0],"move selected ramp without changing slope")
 drag(e.canvas,Vector2(380,230),Vector2(380,390))
 check(e.model.data.ramps[0].b[1]>e.model.data.ramps[0].a[1],"ramp handle reverses incline direction")
 e.tool="Death Pit";drag(e.canvas,Vector2(400,400),Vector2(500,450))
 check(e.model.data.death_pits.size()==1,"death pit tool draws rectangular hazard")
 e.tool="Select";drag(e.canvas,Vector2(500,450),Vector2(530,460))
 check(e.model.data.death_pits[0][2]>120 and e.model.data.death_pits[0][3]>50,"death pit rectangle resizes")
 drag(e.canvas,Vector2(450,410),Vector2(470,405))
 check(e.model.data.death_pits[0][0]>415,"drag moves the selected death pit")
 e.place("Target",Vector2(100,100));e.place("Goal",Vector2(700,80))
 var save:String=e.model.save_as("terrain_test");var before:Dictionary=e.model.normalize(JSON.parse_string(JSON.stringify(e.model.data)))
 e.model.reset();var load_error:String=e.model.load_named("terrain_test")
 check(save.is_empty() and load_error.is_empty() and e.model.data==before,"ramps and pits survive save/load")
 e.start_playtest()
 # start_playtest returns void; inspect the created instance.
 var play=e.playtest
 check(play!=null and play.world.ramps.size()==1 and play.world.death_pits.size()==1,"editor playtest populates ramp and pit")
 if play:
  var floor_blocked:=false
  for wall in play.world.walls:
   if wall.has_point(Vector2(450,425)):floor_blocked=true
  check(not floor_blocked,"pit crossing the default floor creates a real gap")
  e.end_playtest()
 var d:=base();d.death_pits=[[300,200,100,50]];d.bodies[0].p=[350,100]
 play=start(e,d)
 for tick in 240:
  play._physics_process(1.0/120)
  if play.failed:break
 check(play.failed and not play.won,"falling target triggers failure")
 var r:=InputEventKey.new();r.keycode=KEY_R;r.pressed=true;play._unhandled_input(r)
 check(not play.failed and play.world.bodies[play.target].p==Vector2(350,100),"R restarts after failure")
 e.end_playtest()
 d=base();d.death_pits=[[300,200,50,50]];d.gravity_zones=[{"rect":[0,0,800,420],"gravity":[0,0]}];d.bodies[0].p=[290,225]
 play=start(e,d);play._physics_process(1.0/120)
 check(not play.failed,"target only touching pit boundary does not fail")
 e.end_playtest()
 d.bodies[0].p=[200,225];d.bodies[0].velocity_x=30000
 play=start(e,d);play._physics_process(1.0/120)
 check(play.failed,"fast horizontal target crossing triggers failure")
 e.end_playtest()
 d=base();d.death_pits=[[300,200,50,50]];d.gravity_zones=[{"rect":[0,0,800,420],"gravity":[0,0]}]
 d.bodies.append({"p":[200,225],"r":10,"mass":1,"velocity_x":30000})
 play=start(e,d);play._physics_process(1.0/120)
 check(not play.failed and play.world.bodies[1].p.x>350,"ordinary object passes through pit without failing")
 e.end_playtest()
 d.bodies[1].buoyancy=2000
 play=start(e,d);play._physics_process(1.0/120)
 check(not play.failed and play.world.bodies[1].p.x>350,"buoyant object passes through pit without failing")
 e.end_playtest()
 d=base();d.death_pits=[[300,200,100,50]];d.gravity_zones=[{"rect":[0,0,800,420],"gravity":[0,0]}];d.bodies[0].p=[350,100]
 d.bodies.append({"p":[350,20],"fixed":true});d.ropes=[{"a":0,"b":1,"length":100,"min":50,"max":200}]
 play=start(e,d)
 for tick in 120:play._physics_process(1.0/120)
 check(not play.failed,"target suspended above pit remains alive")
 e.end_playtest()
 d.gravity_zones=[];d.ropes[0].length=250;d.ropes[0].max=300
 play=start(e,d)
 for tick in 240:
  play._physics_process(1.0/120)
  if play.failed:break
 check(play.failed and play.world.ropes[0].active,"target entering pit while attached to rope fails")
 e.end_playtest()
 d=base();d.death_pits=[[300,260,100,160]]
 d.bodies=[{"p":[200,230],"r":12,"mass":1,"target":true},{"p":[200,170],"r":12,"mass":1,"buoyancy":2000}]
 d.ropes=[{"a":0,"b":1,"length":65,"min":40,"max":120}]
 play=start(e,d);play.select_at(play.world.bodies[1].p);Input.action_press("ui_right")
 for tick in 300:
  play._physics_process(1.0/120)
  if play.failed or play.world.bodies[0].p.x>420:break
 Input.action_release("ui_right")
 check(not play.failed and play.world.bodies[0].p.x>420,"buoyant connected object carries gold over a pit")
 e.end_playtest()
 d=base();d.death_pits=[[330,390,100,60]];d.ramps=[{"a":[150,200],"b":[350,400]}];d.bodies[0].p=[180,180]
 play=start(e,d)
 for tick in 600:
  play._physics_process(1.0/120)
  if play.failed:break
 check(play.failed,"target slides down ramp into neighboring pit")
 var original_terrain:=JSON.stringify(e.model.data)
 var reset_key:=InputEventKey.new();reset_key.keycode=KEY_R;reset_key.pressed=true;play._unhandled_input(reset_key)
 check(not play.failed and play.world.bodies[play.target].p==Vector2(180,180) and play.world.ramps.size()==1 and play.world.death_pits.size()==1 and JSON.stringify(e.model.data)==original_terrain,"restart restores target and ramp/pit terrain without changing design")
 e.end_playtest()
 d=base();d.death_pits=[[300,200,100,50]];d.goal=[350,225,20];d.bodies[0].p=[350,225]
 play=start(e,d);play._physics_process(1.0/120)
 check(play.failed and not play.won,"failure takes precedence over overlapping goal")
 e.end_playtest()
 var progress=root.get_node("Progress");progress.save_path="/tmp/tangle-pit-game-progress.json";progress.current_level=0
 var old_completed:Array=progress.completed.duplicate()
 var campaign=load("res://scenes/main.tscn").instantiate();root.add_child(campaign);campaign.set_physics_process(false)
 var normal_data:=base();normal_data.death_pits=[[300,200,50,50]];normal_data.gravity_zones=[{"rect":[0,0,800,420],"gravity":[0,0]}];normal_data.bodies[0].p=[200,225]
 campaign.world=load("res://scripts/world.gd").new();campaign.target=L.populate(campaign.world,normal_data);campaign.world.bodies[0].v=Vector2(30000,0)
 campaign.mechanisms=load("res://scripts/mechanisms.gd").new();campaign.level_data=normal_data;campaign.goal=Rect2(680,60,40,40)
 campaign._physics_process(1.0/120)
 check(campaign.failed and not campaign.won and progress.completed==old_completed,"normal gameplay failure does not complete or advance campaign")
 campaign.free()
 var walls:Array=L.base_walls([[100,400,100,60],[150,400,100,60]])
 var no_floor:=true
 for wall in walls:
  if wall.has_point(Vector2(225,425)):no_floor=false
 check(no_floor,"overlapping floor gaps merge without filling the pit")
 var left:=L.WorldTerrain.ramp_polygon(Vector2(100,420),Vector2(300,300))
 var right:=L.WorldTerrain.ramp_polygon(Vector2(500,300),Vector2(700,420))
 check(not Geometry2D.is_point_in_polygon(Vector2(400,400),left) and not Geometry2D.is_point_in_polygon(Vector2(400,400),right),"two ramps leave the intervening gap unfilled")
 e.model.data=before.duplicate(true);e.selection=[{"kind":"ramps","index":0}];e.delete_selection()
 check(e.model.data.ramps.is_empty(),"delete selected ramp")
 e.model.undo();check(e.model.data.ramps.size()==1,"undo restores deleted ramp")
 e.selection=[{"kind":"death_pits","index":0}];e.delete_selection()
 check(e.model.data.death_pits.is_empty(),"delete selected death pit")
 e.model.undo();check(e.model.data.death_pits.size()==1,"undo restores deleted death pit")
 var invalid:Dictionary=e.model.data.duplicate(true);invalid.ramps=[{"a":[100,100],"b":[100,200]}]
 check(not e.model.validation(invalid).is_empty(),"invalid degenerate ramp rejected")
 invalid=e.model.data.duplicate(true);invalid.death_pits=[[0,0,-5,10]]
 check(not e.model.validation(invalid).is_empty(),"invalid pit geometry rejected")
 print("RESULT: %d failure(s)" % failures);quit(1 if failures else 0)
