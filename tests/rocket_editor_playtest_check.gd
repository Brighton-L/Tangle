extends SceneTree
const Rocket=preload("res://scripts/rocket_engine.gd")
var fails:=0
func check(ok:bool,name:String)->void:
 print(("PASS " if ok else "FAIL ")+name)
 if not ok:fails+=1
func click(canvas:Control,p:Vector2)->void:
 var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.position=canvas.to_screen(p);canvas._gui_input(e)
 e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=false;e.position=canvas.to_screen(p);canvas._gui_input(e)
func body(editor,tool:String,p:Vector2)->void:editor.tool=tool;click(editor.canvas,p)
func link(editor,a:Vector2,b:Vector2)->void:editor.tool="Rigid link";click(editor.canvas,a);click(editor.canvas,b)
func set_reference(editor,index:int,reference:int)->bool:
 editor.selection=[{"kind":"bodies","index":index}];editor.refresh_properties()
 var picker:OptionButton
 for child in editor.properties.get_children():
  if not child.is_queued_for_deletion() and child is OptionButton and child.item_count>0 and child.get_item_text(0).begins_with("Orientation reference"):picker=child
 if picker==null:return false
 for option in picker.item_count:
  if picker.get_item_id(option)==reference+1:picker.item_selected.emit(option);return true
 return false
func select_game(game,p:Vector2,shift:=false)->void:
 var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.position=p;e.shift_pressed=shift;game._unhandled_input(e)
func key(game,code:int)->void:
 var e:=InputEventKey.new();e.keycode=code;e.pressed=true;game._unhandled_input(e)
func advance(game,steps:int)->void:
 for i in steps:game._physics_process(1.0/120.0)
func reset_editor(editor)->void:
 editor.model.reset();editor.selection.clear();editor.refresh()
func _initialize()->void:call_deferred("run")
func run()->void:
 var editor=load("res://scenes/level_editor.tscn").instantiate();root.add_child(editor);await process_frame
 editor.model.directory="/tmp/tangle-rocket-editor-tests";editor.snap_enabled=false
 # Test A: a rocket, rigid chassis, and cap that defines a local upward axis.
 body(editor,"Target",Vector2(700,300));body(editor,"Object",Vector2(300,260));body(editor,"Connection Cap",Vector2(300,300));body(editor,"Rocket Engine",Vector2(300,220));body(editor,"Goal",Vector2(700,100))
 link(editor,Vector2(300,260),Vector2(300,300));link(editor,Vector2(300,260),Vector2(300,220))
 check(set_reference(editor,3,2),"editor inspector assigns a cap as rocket orientation reference")
 check(editor.model.validation(editor.model.data,true)=="","simple rocketship validates")
 var original:=JSON.stringify(editor.model.data)
 var save:String=editor.model.save_as("simple_rocketship");editor.model.reset();var load_error:String=editor.model.load_named("simple_rocketship")
 check(save=="" and load_error=="" and editor.model.data.bodies[3].thrust_reference==2,"save/load preserves rocket and reference")
 editor.start_playtest();var play=editor.playtest;play.set_physics_process(false)
 select_game(play,play.world.bodies[3].p)
 check(play.selected_bodies==[3] and Rocket.force(play.world.bodies,3)==Vector2.ZERO,"gameplay selects rocket at zero throttle")
 Input.action_press("buoyancy_increase");advance(play,120);Input.action_release("buoyancy_increase")
 var rocket_y:float=play.world.bodies[3].p.y
 check(play.world.bodies[3].throttle_percent>=99.9 and Rocket.force(play.world.bodies,3).y<0,"X reaches full upward thrust through gameplay path")
 advance(play,30);check(play.world.bodies[3].p.y<rocket_y,"full-throttle rocketship rises")
 key(play,KEY_C)
 check(play.world.bodies[3].throttle_percent>45 and play.world.bodies[3].throttle_percent<50,"C sets near-neutral throttle for rocketship")
 key(play,KEY_V);check(play.world.bodies[3].throttle_percent==0,"V restores starting zero throttle")
 play.reset_level();check(play.world.bodies[3].throttle_percent==0,"playtest reset restores starting throttle")
 editor.end_playtest();check(JSON.stringify(editor.model.data)==JSON.stringify(editor.model.normalize(JSON.parse_string(original))),"return to editor preserves unsimulated design")
 editor.selection=[{"kind":"bodies","index":2}];editor.delete_selection()
 check(editor.model.data.bodies[2].thrust_reference==-1,"deleting orientation reference safely disables engine")
 editor.model.undo();check(editor.model.data.bodies[3].thrust_reference==2,"undo restores deleted reference")
 check(set_reference(editor,3,-1) and editor.model.data.bodies[3].thrust_reference==-1,"editor can clear orientation reference")
 editor.model.undo();check(editor.model.data.bodies[3].thrust_reference==2,"undo restores cleared reference")
 editor.selection=[{"kind":"bodies","index":2},{"kind":"bodies","index":3}];editor.duplicate_selection()
 check(editor.model.data.bodies[5].thrust_reference==4,"duplicating engine and reference remaps orientation to duplicate")
 # Test B: free square chassis and physically pivoted engine arm.
 reset_editor(editor)
 var square:=[Vector2(300,180),Vector2(360,180),Vector2(360,240),Vector2(300,240)]
 body(editor,"Target",square[0]);for i in range(1,4):body(editor,"Object",square[i])
 body(editor,"Connection Cap",Vector2(400,180));body(editor,"Rocket Engine",Vector2(440,180));body(editor,"Goal",Vector2(700,100))
 for pair in [[0,1],[1,2],[2,3],[3,0],[0,2],[1,4],[4,5]]:link(editor,square[pair[0]] if pair[0]<4 else Vector2(400,180) if pair[0]==4 else Vector2(440,180),square[pair[1]] if pair[1]<4 else Vector2(400,180) if pair[1]==4 else Vector2(440,180))
 editor.tool="Motorized Pivot";click(editor.canvas,square[1]);click(editor.canvas,square[0]);click(editor.canvas,Vector2(400,180))
 check(set_reference(editor,5,4) and editor.model.data.pivots.size()==1,"editor creates free chassis with pivoted rocket arm")
 editor.model.data.gravity_zones=[{"rect":[0.0,0.0,800.0,420.0],"gravity":[0.0,0.0]}]
 check(editor.model.validation(editor.model.data,true)=="","thrust-vectoring aircraft validates")
 editor.start_playtest();play=editor.playtest;play.set_physics_process(false)
 var initial_axis:Vector2=Rocket.direction(play.world.bodies,5)
 var initial_relative:float=play.world.pivot_angle(0,1,4)
 select_game(play,play.world.bodies[1].p)
 Input.action_press("pivot_clockwise");advance(play,90);Input.action_release("pivot_clockwise")
 var changed_axis:Vector2=Rocket.direction(play.world.bodies,5)
 var changed_relative:float=play.world.pivot_angle(0,1,4)
 check(absf(wrapf(changed_relative-initial_relative,-PI,PI))>0.15,"Q/E changes measured physical angle between chassis and engine arm")
 check(changed_axis.distance_to(initial_axis)>0.1,"pivot rotation changes actual rocket force direction")
 play.selected_bodies.clear();select_game(play,play.world.bodies[5].p)
 Input.action_press("buoyancy_increase");advance(play,45);Input.action_release("buoyancy_increase")
 var force:Vector2=Rocket.force(play.world.bodies,5)
 check(play.world.bodies[5].throttle_percent>35 and force.length()>1000 and force.distance_to(initial_axis*force.length())>100,"X applies thrust along physically changed axis")
 editor.end_playtest()
 # Test C: equal and unequal engines on a rigid two-sided chassis.
 reset_editor(editor)
 body(editor,"Target",Vector2(300,220));body(editor,"Object",Vector2(400,220))
 body(editor,"Connection Cap",Vector2(300,280));body(editor,"Connection Cap",Vector2(400,280))
 body(editor,"Rocket Engine",Vector2(300,180));body(editor,"Rocket Engine",Vector2(400,180));body(editor,"Goal",Vector2(700,100))
 for pair in [[0,1],[0,2],[1,3],[0,4],[1,5]]:
  var pos:=[Vector2(300,220),Vector2(400,220),Vector2(300,280),Vector2(400,280),Vector2(300,180),Vector2(400,180)]
  link(editor,pos[pair[0]],pos[pair[1]])
 check(set_reference(editor,4,2) and set_reference(editor,5,3),"editor assigns separate reference caps to twin engines")
 check(editor.model.validation(editor.model.data,true)=="","twin-engine aircraft validates")
 editor.start_playtest();play=editor.playtest;play.set_physics_process(false)
 select_game(play,play.world.bodies[4].p);select_game(play,play.world.bodies[5].p,true)
 var equal_start_y:float=(play.world.bodies[0].p.y+play.world.bodies[1].p.y)*0.5
 Input.action_press("buoyancy_increase");advance(play,90);Input.action_release("buoyancy_increase")
 Input.action_press("buoyancy_increase");advance(play,30);Input.action_release("buoyancy_increase")
 advance(play,90)
 var equal_y:float=(play.world.bodies[0].p.y+play.world.bodies[1].p.y)*0.5
 var equal_angle:float=(play.world.bodies[1].p-play.world.bodies[0].p).angle()
 check(absf(play.world.bodies[4].throttle_percent-100)<0.02 and absf(play.world.bodies[5].throttle_percent-100)<0.02 and equal_y<equal_start_y,"equal sustained thrust lifts twin-engine aircraft (y %.1f -> %.1f)" % [equal_start_y,equal_y])
 play.reset_level();play.set_physics_process(false);select_game(play,play.world.bodies[4].p)
 Input.action_press("buoyancy_increase");advance(play,90);Input.action_release("buoyancy_increase")
 var unequal_angle:float=(play.world.bodies[1].p-play.world.bodies[0].p).angle()
 check(absf(play.world.bodies[4].throttle_percent-75)<0.02 and absf(play.world.bodies[5].throttle_percent)<0.02 and absf(unequal_angle)>absf(equal_angle)+0.03,"unequal thrust physically rotates chassis more than equal thrust")
 editor.end_playtest()
 print("RESULT failures=",fails);quit(1 if fails else 0)
