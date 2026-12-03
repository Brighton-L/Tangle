extends SceneTree
const W=preload("res://scripts/world.gd")
const L=preload("res://scripts/levels.gd")
const M=preload("res://scripts/editor_model.gd")
var failures:=0
func check(ok:bool,label:String)->void:
 print(("PASS " if ok else "FAIL ")+label)
 if not ok:failures+=1
func _initialize()->void:call_deferred("run")
func zero(w:W)->void:w.gravity_zones=[{"rect":Rect2(-5000,-5000,10000,10000),"gravity":Vector2.ZERO}]
func body(w:W,p:Vector2,fixed:=false,mass:=1.0)->int:return w.add_body(p,6,mass,Color.WHITE,fixed)
func steps(w:W,n:int,dir:=0.0,select:Array=[])->void:
 for i in n:w.step(1.0/120,[],dir,select)
func click(c:Control,p:Vector2)->void:
 var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.position=c.to_screen(p);c._gui_input(e)
 e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=false;e.position=c.to_screen(p);c._gui_input(e)
func key(g,code:int)->void:
 var e:=InputEventKey.new();e.keycode=code;e.pressed=true;g._unhandled_input(e)
func run()->void:
 var w:=W.new();zero(w);body(w,Vector2(100,100),true);body(w,Vector2(200,100));var li:=w.add_actuator(0,1,100,50,160,60,8750);w.links[li].breakable=true
 steps(w,80,1,[1]);check(w.links[0].length>130 and w.bodies[1].p.x>220,"breakable actuator extends and pushes")
 steps(w,150,-1,[1]);check(w.links[0].length<100 and w.bodies[1].p.x<210,"breakable actuator retracts and pulls")
 w.walls=[Rect2(220,0,20,400)];steps(w,250,1,[1]);check(w.links[0].active and w.bodies[1].p.is_finite(),"breakable actuator survives sustained wall force")
 var g=load("res://scenes/fun_lab.tscn").instantiate();root.add_child(g);g.set_process(false);g.set_physics_process(false);g.world=w;g.selected_bodies.assign([0,1]);key(g,KEY_L)
 check(not w.links[0].active and w.components[0]!=w.components[1],"L breaks actuator and splits network")
 var p:Vector2=w.bodies[1].p;w.bodies[1].v=Vector2(-100,0);steps(w,30);check(w.bodies[1].p.distance_to(p)>10,"broken actuator no longer constrains")
 w=W.new();zero(w);body(w,Vector2(100,100));body(w,Vector2(180,140));w.add_stationary_link(0,1,Vector2(80,40));w.bodies[0].v=Vector2(30,20);w.bodies[1].v=Vector2(30,20);steps(w,120)
 check((w.bodies[1].p-w.bodies[0].p).distance_to(Vector2(80,40))<0.1 and w.bodies[0].p.x>125 and w.bodies[0].p.y>115,"stationary link translates with fixed angle and length")
 w=W.new();body(w,Vector2(200,100),true);body(w,Vector2(280,140));w.add_stationary_link(0,1,Vector2(80,40));steps(w,240)
 check(w.bodies[0].p==Vector2(200,100) and (w.bodies[1].p-w.bodies[0].p).distance_to(Vector2(80,40))<1,"stationary anchor holds offset against gravity")
 w=W.new();body(w,Vector2(100,100),true);body(w,Vector2(180,140),true);w.add_stationary_link(0,1,Vector2(20,20));steps(w,60)
 check(w.bodies[0].p==Vector2(100,100) and w.bodies[1].p==Vector2(180,140),"conflicting fixed endpoints remain finite and unmoved")
 w=W.new();body(w,Vector2(150,150));body(w,Vector2(230,150));w.bodies[1].buoyancy=900;w.add_stationary_link(0,1,Vector2(80,0));var rope:=w.add_rope(0,1,100,50,150);steps(w,240)
 check(w.bodies[0].p.is_finite() and w.bodies[1].p.is_finite() and w.ropes[rope].active and (w.bodies[1].p-w.bodies[0].p).distance_to(Vector2(80,0))<2,"stationary link with buoyancy and rope remains stable")
 w=W.new();zero(w);body(w,Vector2(100,200),true);body(w,Vector2(300,200),true);body(w,Vector2(150,200));w.add_link(0,1,200);w.add_sliding_joint(0,2);w.bodies[2].v=Vector2(80,100);steps(w,120)
 check(w.bodies[2].p.x>210 and absf(w.bodies[2].p.y-200)<1,"slider moves along guide while resisting perpendicular motion")
 steps(w,200);check(w.bodies[2].p.x<=300.1,"slider stops at guide endpoint")
 w=W.new();zero(w);body(w,Vector2(100,200),true);body(w,Vector2(300,200),true);body(w,Vector2(230,200));w.add_link(0,1,200);w.add_sliding_joint(0,2)
 for i in 120:
  var axis:=Vector2(100,0).rotated(PI*0.5*float(i+1)/120.0)
  w.bodies[0].p=Vector2(200,200)-axis;w.bodies[1].p=Vector2(200,200)+axis;w.step(1.0/120,[],0)
 check(absf(w.bodies[2].p.x-200)<1 and w.bodies[2].p.y>=100 and w.bodies[2].p.y<=300,"slider follows a continuously rotating guide")
 w=W.new();zero(w);body(w,Vector2(100,200));body(w,Vector2(300,200));body(w,Vector2(200,200));w.add_link(0,1,200);w.add_sliding_joint(0,2);w.bodies[2].v=Vector2(0,80);steps(w,60)
 check(w.bodies[0].p.y>200 and w.bodies[1].p.y>200 and w.bodies[2].p.y>200,"slider transfers reaction to movable guide")
 var rel:Vector2=w.bodies[2].p-(w.bodies[0].p+w.bodies[1].p)*0.5;check(rel.length()<1,"slider follows translating guide")
 w=W.new();zero(w);body(w,Vector2(100,200),true);body(w,Vector2(300,200),true);body(w,Vector2(150,200));body(w,Vector2(250,200));w.add_link(0,1,200,true);w.add_sliding_joint(0,2);w.add_sliding_joint(0,3);w.bodies[2].v=Vector2(0,100);w.bodies[3].v=Vector2(0,-100);steps(w,120)
 check(absf(w.bodies[2].p.y-200)<1 and absf(w.bodies[3].p.y-200)<1 and w.components[2]==w.components[3],"multiple sliders work and join guide network")
 w.break_link(0);check(not w.sliding_joints[0].active and not w.sliding_joints[1].active and w.components[0]!=w.components[2],"guide break detaches all sliders and rebuilds components")
 var editor=load("res://scenes/level_editor.tscn").instantiate();root.add_child(editor);await process_frame;editor.model.directory="/tmp/tangle-three-mechanics";editor.snap_enabled=false
 editor.place("Target",Vector2(100,200));editor.place("Object",Vector2(300,200));editor.place("Object",Vector2(200,260));editor.place("Object",Vector2(500,260));editor.place("Goal",Vector2(700,100))
 editor.tool="Breakable Extendable Link";click(editor.canvas,Vector2(100,200));click(editor.canvas,Vector2(300,200))
 check(editor.model.data.links.size()==1 and editor.model.data.links[0].type=="actuator" and editor.model.data.links[0].breakable,"editor creates breakable actuator")
 editor.tool="Sliding Joint";click(editor.canvas,Vector2(200,200));click(editor.canvas,Vector2(200,260))
 check(editor.model.data.sliding_joints.size()==1,"editor guide-then-body joint workflow")
 var marker:=Vector2(200,260-16-10/editor.canvas.scale_factor())
 check(editor.canvas.hit_item(marker).get("kind","")=="sliding_joints","joint marker is selectable")
 editor.refresh_properties();await process_frame
 var pickers:Array=[]
 for child in editor.properties.get_children():
  if child is OptionButton:pickers.append(child)
 if pickers.size()==2:pickers[1].item_selected.emit(1)
 check(pickers.size()==2 and editor.model.data.sliding_joints[0].body==2,"inspector refuses guide endpoint as slider")
 if pickers.size()==2:pickers[1].item_selected.emit(3)
 check(pickers.size()==2 and editor.model.data.sliding_joints[0].body==3,"inspector changes sliding object")
 if pickers.size()==2:pickers[1].item_selected.emit(2)
 editor.tool="Stationary Rigid Link";click(editor.canvas,Vector2(100,200));click(editor.canvas,Vector2(200,260))
 check(editor.model.data.links.size()==2 and editor.model.data.links[1].offset==[100.0,60.0],"editor captures stationary offset")
 var err:String=editor.model.save_as("three");editor.model.reset();var load_err:String=editor.model.load_named("three")
 check(err.is_empty() and load_err.is_empty() and editor.model.data.links[0].breakable and editor.model.data.links[1].type=="stationary" and editor.model.data.sliding_joints.size()==1,"all mechanics save and load")
 var original:=JSON.stringify(editor.model.data);editor.start_playtest();var play=editor.playtest;play.set_process(false);play.set_physics_process(false);play.select_at(play.world.bodies[play.target].p);key(play,KEY_L)
 check(not play.world.links[0].active and not play.world.sliding_joints[0].active,"playtest L breaks actuator and detaches slider")
 play.reset_level();check(play.world.links[0].active and play.world.sliding_joints[0].active,"restart restores actuator and slider")
 editor.end_playtest();check(JSON.stringify(editor.model.data)==original,"return to edit restores all three definitions")
 editor.selection=[{"kind":"links","index":1}];editor.delete_selection();check(editor.model.data.sliding_joints.size()==1 and editor.model.data.sliding_joints[0].guide==0,"deleting another link preserves guide reference")
 editor.model.undo()
 editor.selection=[{"kind":"links","index":0}];editor.delete_selection();check(editor.model.data.sliding_joints.is_empty() and editor.model.data.links.size()==1,"guide deletion removes joint")
 editor.model.undo();editor.selection=[{"kind":"bodies","index":0}];editor.delete_selection();check(editor.model.data.sliding_joints.is_empty(),"guide endpoint deletion removes joint")
 var invalid:Dictionary=editor.model.data.duplicate(true);invalid.sliding_joints=[{"guide":99,"body":0}];check(not editor.model.validation(invalid).is_empty(),"invalid guide reference rejected")
 print("RESULT failures=",failures);quit(1 if failures else 0)
