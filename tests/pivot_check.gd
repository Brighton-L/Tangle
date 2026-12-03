extends SceneTree
const W=preload("res://scripts/world.gd")
const M=preload("res://scripts/editor_model.gd")
const L=preload("res://scripts/levels.gd")
var failures:=0
func check(ok:bool,name:String)->void:
 print(("PASS " if ok else "FAIL ")+name)
 if not ok:failures+=1
func _initialize()->void:call_deferred("run")
func make_world(fixed:=false)->W:
 var w:=W.new()
 w.gravity_zones=[{"rect":Rect2(-3000,-3000,6000,6000),"gravity":Vector2.ZERO}]
 w.add_body(Vector2(300,150),4,1,Color.WHITE,fixed)
 w.add_body(Vector2(300,200),4,1,Color.WHITE,fixed)
 w.add_body(Vector2(370,200),4,1,Color.WHITE)
 w.add_link(0,1,50);w.add_link(1,2,70)
 w.add_pivot(0,1,2,PI/2,1.0,20000.0,-PI,PI,false,false,false)
 return w
func advance(w:W,frames:int,direction:float,selected:Array=[1])->void:
 for i in frames:w.step(1.0/120.0,[],0.0,selected,0.0,direction)
func finite(w:W)->bool:
 for body in w.bodies:
  if not body.p.is_finite() or not body.v.is_finite() or body.v.length()>5000:return false
 return true
func click(c:Control,p:Vector2)->void:
 var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.position=c.to_screen(p);c._gui_input(e)
 e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=false;e.position=c.to_screen(p);c._gui_input(e)
func run()->void:
 var w:=make_world();advance(w,90,1);check(w.pivots[0].target>2.2 and w.pivot_angle(0,1,2)>2.0 and finite(w),"clockwise motor rotates")
 w=make_world();w.pivots.clear();w.add_pivot(0,1,2,2.0,1.0,20000.0,-PI,PI,false,false,false)
 check(absf(w.pivots[0].angle-PI/2)<0.001,"edited starting angle does not falsify geometric angle")
 advance(w,100,0);check(absf(w.pivot_angle(0,1,2)-2.0)<0.1,"motor seeks edited starting angle")
 w=make_world();advance(w,90,1)
 var angle:float=w.pivot_angle(0,1,2);advance(w,90,-1);check(w.pivots[0].target<1.7 and w.pivot_angle(0,1,2)<angle-0.3 and finite(w),"counterclockwise motor rotates")
 advance(w,100,0);check(absf(w.pivot_angle(0,1,2)-w.pivots[0].target)<0.15,"released control holds target raw %.2f target %.2f" % [w.pivot_angle(0,1,2),w.pivots[0].target])
 w=make_world();advance(w,800,1)
 check(w.pivots[0].target>TAU and finite(w) and absf(w.pivots[0].angle-w.pivots[0].target)<0.35,"continuous turn crosses wrap and 360 degrees angle %.2f target %.2f" % [w.pivots[0].angle,w.pivots[0].target])
 w=make_world();w.pivots[0].limits=true;w.pivots[0].min=1.0;w.pivots[0].max=2.0;advance(w,300,1);check(absf(w.pivots[0].target-2.0)<0.001 and absf(w.pivot_angle(0,1,2)-2.0)<0.15,"motor angle limit raw %.2f target %.2f" % [w.pivot_angle(0,1,2),w.pivots[0].target])
 w=make_world();w.pivots[0].passive=true;advance(w,120,1);check(absf(w.pivots[0].target-PI/2)<0.001,"passive ignores motor command")
 w=make_world(true);w.pivots[0].passive=true;w.bodies[2].v=Vector2(0,120);advance(w,80,0);check(w.pivot_angle(0,1,2)>2.0 and finite(w),"passive hinge turns under momentum")
 w=make_world(true);w.pivots[0].passive=true;w.pivots[0].limits=true;w.pivots[0].torque=1000000;w.pivots[0].min=1.0;w.pivots[0].max=2.0;w.bodies[2].p=Vector2(300,270);w.bodies[2].old=w.bodies[2].p;advance(w,60,0);check(w.pivot_angle(0,1,2)<=2.05 and finite(w),"passive angular stop resists excess travel raw %.2f tracked %.2f" % [w.pivot_angle(0,1,2),w.pivots[0].angle])
 w=make_world();w.pivots[0].breakable=true;w.break_pivot(0);check(not w.pivots[0].active and w.links[0].active and w.links[1].active,"break pivot preserves links")
 w=make_world();w.pivots[0].breakable=true;w.pivots[0].passive=true;w.break_pivot(0);check(not w.pivots[0].active,"passive breakable combination")
 w=W.new();for pos in [Vector2(300,150),Vector2(300,200),Vector2(370,200)]:w.add_cap(pos)
 w.add_pivot(0,1,2,PI/2,1.0,20000.0,-PI,PI,false,false,true)
 check(w.components[0]==w.components[2],"pivot joins collision network")
 var before_velocity:Vector2=w.bodies[2].v;w.break_pivot(0);check(w.components[0]!=w.components[2] and w.bodies[2].v==before_velocity,"breaking pivot splits network without impulse")
 w=make_world();w.bodies[0].v=Vector2(100,0);w.bodies[1].v=Vector2(100,0);w.bodies[2].v=Vector2(100,0);advance(w,60,0);check(w.bodies[1].p.x>330 and finite(w),"free structure translates")
 w=make_world(true);advance(w,100,1,[2]);check(w.bodies[1].p==Vector2(300,200) and w.bodies[2].p.y>225 and finite(w),"anchored pivot turns mobile arm")
 w=make_world();w.pivots[0].torque=1.0;advance(w,60,1);check(absf(w.pivot_angle(0,1,2)-PI/2)<0.2 and w.pivots[0].target>1.9,"low torque stalls")
 w=make_world();w.bodies[1].buoyancy=1000.0;advance(w,120,1);check(finite(w) and w.bodies[1].p.y<200 and absf(w.pivots[0].angle-w.pivots[0].target)<0.2,"mobile buoyant pivot")
 w=W.new();w.gravity_zones=[{"rect":Rect2(-3000,-3000,6000,6000),"gravity":Vector2.ZERO}]
 for pos in [Vector2(300,150),Vector2(300,200),Vector2(370,200)]:w.add_cap(pos)
 w.add_link(0,1,50);w.add_link(1,2,70);w.add_pivot(0,1,2,PI/2,1.0,20000.0,-PI,PI,false,false,false)
 advance(w,120,1);check(w.pivots[0].angle>2.3 and finite(w) and w.bodies[1].v.length()>0.1,"cap-based pivot keeps velocity")
 w=make_world();w.add_body(Vector2(440,200),4,1,Color.WHITE);w.add_actuator(2,3,70,40,120,60,8750)
 for i in 120:w.step(1.0/120.0,[],1.0,[2],0.0,1.0)
 check(w.pivots[0].angle>2.3 and w.links[2].length>70 and finite(w),"pivot and extendable link respond together angle %.2f length %.2f" % [w.pivots[0].angle,w.links[2].length])
 w=make_world();w.add_body(Vector2(440,200),4,1,Color.WHITE);w.add_pivot(1,2,3,PI,1.0,20000.0,-PI,PI,false,false,false);advance(w,120,1,[1,2]);check(w.pivots[0].target>2.3 and w.pivots[1].target>3.9 and finite(w),"two pivots accept shared selection once each")
 w=make_world();w.add_body(Vector2(335,170),4,1,Color.WHITE);var guide:=w.add_link(0,2,91.9);w.add_sliding_joint(guide,3);advance(w,120,1);check(finite(w) and w.sliding_joints[0].active,"pivot and sliding joint remain finite")
 # A compact chassis plus extendable sticker arm: the test checks controlled
 # rotation/deployment and finite motion, not a complete terrain attachment.
 w=W.new();w.gravity_zones=[{"rect":Rect2(-3000,-3000,6000,6000),"gravity":Vector2.ZERO}]
 for pos in [Vector2(250,150),Vector2(300,150),Vector2(300,200),Vector2(250,200),Vector2(370,200),Vector2(440,200),Vector2(445,185),Vector2(445,215)]:
  w.add_cap(pos) if w.bodies.size()<5 else w.add_body(pos,6,1,Color.PINK)
 for index in [5,6,7]:w.bodies[index].sticky=true;w.bodies[index].sticky_strength=50000.0
 for pair in [[0,1],[1,2],[2,3],[3,0],[0,2],[1,3],[2,4],[5,6],[5,7]]:
  var distance:float=w.bodies[pair[0]].p.distance_to(w.bodies[pair[1]].p)
  w.add_link(pair[0],pair[1],distance)
 w.add_actuator(4,5,70,50,120,60,8750)
 w.add_pivot(1,2,4,PI/2,1.0,20000.0,-PI,PI,false,false,false)
 w.adhesives.append(Rect2(475,100,12,200));w.walls.append(Rect2(475,100,12,200))
 for i in 120:w.step(1.0/120.0,[],1.0,[2,4],0.0,1.0)
 check(w.pivots[0].target>2.3 and w.links[-1].length>70 and finite(w),"representative sticker chassis rotates and extends without numerical failure angle %.2f target %.2f length %.2f finite %s sticker %s" % [w.pivots[0].angle,w.pivots[0].target,w.links[-1].length,str(finite(w)),str(w.bodies[5].p)])
 check(w.bodies[5].has("stuck_at") or w.bodies[6].has("stuck_at") or w.bodies[7].has("stuck_at"),"sticker assembly adheres after deployment")
 for i in 120:w.step(1.0/120.0,[],-1.0,[4,5],0.0,0.0)
 check(w.links[-1].length<80 and finite(w),"sticker assembly retracts after wall contact")
 var m:=M.new();var d:=M.blank();d.bodies=[{"p":[300,150],"r":4,"mass":1},{"p":[300,200],"r":4,"mass":1},{"p":[350,200],"r":4,"mass":1}];d.pivots=[{"a":0,"p":1,"b":2,"angle":PI/2,"speed":1.0,"torque":20000.0,"min":-PI,"max":PI,"limits":false,"passive":false,"breakable":true}]
 check(m.validation(d)=="","model accepts pivot")
 var bad:Dictionary=d.duplicate(true);bad.pivots[0].b=1;check(m.validation(bad)!="","model rejects duplicate pivot endpoints")
 w=W.new();L.populate(w,d);check(w.pivots.size()==1 and w.pivots[0].breakable,"loader populates pivot")
 advance(w,40,1);var restarted:=W.new();L.populate(restarted,d);check(absf(restarted.pivots[0].target-PI/2)<0.001,"restart restores initial angle")
 m.data=d;m.directory="/tmp/tangle-pivot-test";var err:=m.save_as("pivot");m.reset();var load_err:=m.load_named("pivot");check(err=="" and load_err=="" and m.data.pivots.size()==1 and m.data.pivots[0].breakable,"save and load retains pivot")
 m.remove_bodies([1]);check(m.data.pivots.is_empty(),"deleting center cleans pivot")
 var editor=load("res://scenes/level_editor.tscn").instantiate();root.add_child(editor);await process_frame
 editor.snap_enabled=false
 for pos in [Vector2(300,150),Vector2(300,200),Vector2(370,200)]:editor.place("Object",pos)
 editor.tool="Motorized Pivot";click(editor.canvas,Vector2(300,200));click(editor.canvas,Vector2(300,150));click(editor.canvas,Vector2(370,200))
 check(editor.model.data.pivots.size()==1 and editor.canvas.hit_item(Vector2(300,200-8-20/editor.canvas.scale_factor())).get("kind","")=="pivots","editor creates and selects pivot")
 editor.selection=[{"kind":"pivots","index":0}];editor.delete_selection();check(editor.model.data.pivots.is_empty(),"editor deletes pivot")
 editor.model.undo();editor.selection=[{"kind":"pivots","index":0}];editor.refresh_properties();await process_frame
 var speed_control:SpinBox
 for row in editor.properties.get_children():
  if row is HBoxContainer and row.get_child_count()>1 and row.get_child(0) is Label and row.get_child(0).text=="Speed (rad/s)":speed_control=row.get_child(1)
 if speed_control:speed_control.value=2.0
 check(speed_control!=null and absf(editor.model.data.pivots[0].speed-2.0)<0.03,"editor edits pivot speed")
 editor.model.data.pivots[0].breakable=true
 editor.model.data.bodies[2].target=true;editor.model.data.goal=[700,100,25]
 var design_before:=JSON.stringify(editor.model.data)
 editor.start_playtest();var play=editor.playtest;play.set_physics_process(false)
 check(play.world.pivots.size()==1 and play.world.pivots[0].active,"editor playtest builds actual pivot")
 play.selected_bodies.append(1);play.break_selected_breakable_connections();check(not play.world.pivots[0].active,"selected pivot breaks during playtest")
 play.reset_level();check(play.world.pivots[0].active,"playtest restart restores pivot")
 editor.end_playtest();check(JSON.stringify(editor.model.data)==design_before,"return to edit keeps unsimulated pivot")
 print("Failures: ",failures);quit(1 if failures else 0)
