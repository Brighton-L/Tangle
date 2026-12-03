extends SceneTree
const W=preload("res://scripts/world.gd")
const M=preload("res://scripts/editor_model.gd")
const L=preload("res://scripts/levels.gd")
var failures:=0
func check(ok:bool,name:String)->void:
 print(("PASS " if ok else "FAIL ")+name)
 if not ok:failures+=1
func make_world(fixed:=false)->W:
 var w:=W.new()
 w.gravity_zones=[{"rect":Rect2(-2000,-2000,5000,5000),"gravity":Vector2.ZERO}]
 w.add_body(Vector2(200,200),10,1,Color.WHITE,fixed)
 w.add_body(Vector2(300,200),10,1,Color.WHITE)
 w.add_actuator(0,1,100,50,160,60,8750)
 return w
func advance(w:W,n:int,dir:float,selected:Array)->void:
 for i in n:w.step(1.0/120,[],dir,selected)
func _initialize()->void:call_deferred("run")
func click(c:Control,p:Vector2)->void:
 var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.position=c.to_screen(p);c._gui_input(e)
 e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=false;e.position=c.to_screen(p);c._gui_input(e)
func run()->void:
 var w:=make_world();advance(w,60,1,[0,1]);check(absf(w.links[0].length-130)<0.01 and w.bodies[0].p.distance_to(w.bodies[1].p)>125,"both selected endpoints extend once and push apart")
 advance(w,200,1,[0]);check(absf(w.links[0].length-160)<0.01,"maximum limit")
 advance(w,300,-1,[1]);check(absf(w.links[0].length-50)<0.01 and w.bodies[0].p.distance_to(w.bodies[1].p)<55,"minimum limit and pulling")
 var target:float=w.links[0].length;advance(w,120,0,[1]);check(w.links[0].length==target and absf(w.bodies[0].p.distance_to(w.bodies[1].p)-target)<1,"idle holds target")
 w=make_world(true);advance(w,60,1,[1]);check(w.bodies[0].p==Vector2(200,200) and w.bodies[1].p.x>325,"fixed anchor endpoint")
 w=make_world(true);w.gravity_zones=[];w.bodies[1].p=Vector2(200,300);w.bodies[1].old=w.bodies[1].p;advance(w,120,-1,[1]);check(w.bodies[1].p.y<280,"raises load against gravity")
 w=make_world(true);w.walls=[Rect2(340,0,20,420)];advance(w,300,1,[1]);check(w.bodies[1].p.x<=330.1 and w.links[0].length>150 and w.bodies[1].p.distance_to(w.bodies[0].p)<135 and w.bodies[1].v.length()<10,"wall stalls without tunneling or growing velocity")
 w=make_world(true);w.gravity_zones=[];w.bodies[1].buoyancy=1100;advance(w,120,1,[1]);check(w.bodies[1].p.is_finite() and w.links[0].length>150,"buoyancy interaction")
 w=make_world();w.add_body(Vector2(400,200),10,1,Color.WHITE);w.add_actuator(1,2,100,50,160,60,8750);advance(w,60,1,[1]);check(absf(w.links[0].length-130)<0.01 and absf(w.links[1].length-130)<0.01,"two attached actuators respond")
 # A triangle with mutually incompatible commands and one locked side.
 w=make_world();w.add_body(Vector2(250,286.6),10,1,Color.WHITE);w.add_actuator(1,2,100,50,160,60,8750);w.add_link(2,0,100);advance(w,240,1,[1]);var stable:=true
 for b in w.bodies:stable=stable and b.p.is_finite() and b.v.is_finite() and b.v.length()<1000
 check(stable and w.links[0].active and w.links[1].active,"conflicting closed triangle remains finite")
 # Four-bar diamond with an actuated diagonal; all joints remain free to turn.
 w=W.new();w.gravity_zones=[{"rect":Rect2(-2000,-2000,5000,5000),"gravity":Vector2.ZERO}]
 for pos in [Vector2(200,200),Vector2(250,150),Vector2(300,200),Vector2(250,250)]:w.add_body(pos,5,1,Color.WHITE)
 for pair in [[0,1],[1,2],[2,3],[3,0]]:w.add_link(pair[0],pair[1],sqrt(5000.0))
 w.add_actuator(0,2,100,60,130,30,8750);var old_height:float=w.bodies[1].p.distance_to(w.bodies[3].p)
 advance(w,120,-1,[0]);var new_height:float=w.bodies[1].p.distance_to(w.bodies[3].p)
 check(new_height>old_height+5 and w.bodies[1].p.is_finite(),"actuator changes a four-link diamond shape")
 var max_speed:=0.0
 for i in 600:
  w.step(1.0/120,[],0,[])
  for body in w.bodies:max_speed=maxf(max_speed,body.v.length())
 check(max_speed<500,"diamond remains finite during idle (peak speed %.1f)" % max_speed)
 w=make_world();var ri:=w.add_rope(0,1,110,60,180)
 for i in 60:w.step(1.0/120,[ri],-1,[0])
 check(w.ropes[ri].length<110 and w.links[0].length<100 and w.bodies[0].p.is_finite(),"actuator and rope reel together")
 w=make_world();w.break_link(0);check(w.links[0].active,"L break path does not break actuator")
 var data:=M.blank();data.bodies=[{"p":[200,200],"r":10,"mass":1},{"p":[300,200],"r":10,"mass":1}];data.links=[{"a":0,"b":1,"type":"actuator","length":100,"min":50,"max":160,"speed":60,"force":8750}]
 var m:=M.new();check(m.validation(data)=="","valid configuration accepted");var bad:=data.duplicate(true);bad.links[0].min=110;check(m.validation(bad)!="","invalid limits rejected")
 w=W.new();L.populate(w,data);advance(w,120,1,[1]);check(w.links[0].length==160 and data.links[0].length==100,"runtime target does not mutate design")
 var restarted:=W.new();L.populate(restarted,data);check(restarted.links[0].length==100 and restarted.bodies[1].p==Vector2(300,200),"repopulate restores initial state")
 var editor=load("res://scenes/level_editor.tscn").instantiate();root.add_child(editor);await process_frame
 editor.model.directory="/tmp/tangle-actuator-tests";editor.snap_enabled=false
 editor.place("Target",Vector2(200,200));editor.place("Object",Vector2(350,200));editor.place("Goal",Vector2(700,100))
 editor.tool="Extendable Rigid Link";click(editor.canvas,Vector2(200,200));click(editor.canvas,Vector2(350,200))
 check(editor.model.data.links.size()==1 and editor.model.data.links[0].get("type","")=="actuator" and editor.model.data.links[0].length==150,"editor two-click actuator creation")
 check(editor.canvas.hit_item(Vector2(275,200)).get("kind","")=="links","editor selects actuator")
 editor.refresh_properties();await process_frame
 var speed_control:SpinBox
 for row in editor.properties.get_children():
  if row is HBoxContainer and row.get_child_count()>1 and row.get_child(0) is Label and row.get_child(0).text=="Actuation speed":speed_control=row.get_child(1)
 if speed_control:speed_control.value=140
 check(speed_control!=null and editor.model.data.links[0].speed==140,"inspector edits actuation speed")
 editor.model.undo();check(editor.model.data.links[0].speed==100,"undo restores actuator property")
 editor.model.redo();check(editor.model.data.links[0].speed==140,"redo restores actuator property")
 var save_error:String=editor.model.save_as("actuator");editor.model.reset();var load_error:String=editor.model.load_named("actuator")
 check(save_error.is_empty() and load_error.is_empty() and editor.model.data.links[0].force==8750,"editor save/load preserves settings")
 var original:=JSON.stringify(editor.model.data);editor.start_playtest();var play=editor.playtest;play.set_process(false);play.set_physics_process(false)
 play.select_at(play.world.bodies[play.target].p);Input.action_press("ui_down");play._physics_process(0.1);Input.action_release("ui_down")
 check(play.world.links[0].length>150,"playtest selection and input drive actuator")
 play.reset_level();check(play.world.links[0].length==150,"playtest restart resets target length")
 editor.end_playtest();check(JSON.stringify(editor.model.data)==original,"return preserves unsaved design")
 editor.selection=[{"kind":"links","index":0}];editor.delete_selection();check(editor.model.data.links.is_empty(),"editor deletes actuator");editor.model.undo();check(editor.model.data.links.size()==1,"undo restores actuator")
 print("Failures: ",failures);quit(1 if failures else 0)
