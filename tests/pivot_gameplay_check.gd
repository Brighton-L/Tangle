extends SceneTree
var failures:=0
func check(ok:bool,name:String)->void:
 print(("PASS " if ok else "FAIL ")+name)
 if not ok:failures+=1
func _initialize()->void:call_deferred("run")
func click_editor(canvas:Control,p:Vector2)->void:
 var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.position=canvas.to_screen(p);canvas._gui_input(e)
 e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=false;e.position=canvas.to_screen(p);canvas._gui_input(e)
func select_gameplay(game:Node2D,p:Vector2)->void:
 var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.position=p
 game._unhandled_input(e)
func run()->void:
 var editor=load("res://scenes/level_editor.tscn").instantiate();root.add_child(editor);await process_frame
 editor.snap_enabled=false
 editor.tool="Anchor";click_editor(editor.canvas,Vector2(300,200))
 editor.tool="Object";click_editor(editor.canvas,Vector2(300,130));click_editor(editor.canvas,Vector2(390,200))
 editor.tool="Target";click_editor(editor.canvas,Vector2(600,300))
 editor.tool="Goal";click_editor(editor.canvas,Vector2(700,100))
 editor.tool="Rigid link";click_editor(editor.canvas,Vector2(300,200));click_editor(editor.canvas,Vector2(300,130));click_editor(editor.canvas,Vector2(300,200));click_editor(editor.canvas,Vector2(390,200))
 editor.tool="Motorized Pivot";click_editor(editor.canvas,Vector2(300,200));click_editor(editor.canvas,Vector2(300,130));click_editor(editor.canvas,Vector2(390,200))
 editor.tool="Rope";click_editor(editor.canvas,Vector2(300,200));click_editor(editor.canvas,Vector2(600,300))
 check(editor.model.data.pivots.size()==1 and editor.model.data.links.size()==2,"editor creates anchored pivot mechanism")
 editor.start_playtest();var play=editor.playtest;play.set_physics_process(false)
 check(play.world.pivots.size()==1 and not play.world.pivots[0].passive and play.world.pivots[0].torque>0,"playtest loads active motor settings")
 select_gameplay(play,Vector2(300,200))
 check(play.selected_bodies.has(0),"click selects central anchor for pivot control")
 var e:=InputEventKey.new();e.physical_keycode=KEY_E
 check(InputMap.action_has_event("pivot_clockwise",e),"physical E is mapped to clockwise action")
 var q:=InputEventKey.new();q.physical_keycode=KEY_Q
 check(InputMap.action_has_event("pivot_counterclockwise",q),"physical Q is mapped to counterclockwise action")
 var initial_target:float=play.world.pivots[0].target
 Input.action_press("pivot_clockwise")
 for i in 60:play._physics_process(1.0/120.0)
 Input.action_release("pivot_clockwise")
 check(play.selected_bodies.has(0) and play.world.pivots[0].target>initial_target+0.4 and play.world.pivots[0].angle>initial_target+0.25,"holding E keeps center selected and turns clockwise")
 var held_target:float=play.world.pivots[0].target
 for i in 90:play._physics_process(1.0/120.0)
 check(absf(play.world.pivots[0].target-held_target)<0.001 and absf(play.world.pivots[0].angle-held_target)<0.15,"releasing E holds target angle")
 play.reset_level();select_gameplay(play,Vector2(300,200))
 Input.action_press("pivot_counterclockwise")
 for i in 60:play._physics_process(1.0/120.0)
 Input.action_release("pivot_counterclockwise")
 check(play.world.pivots[0].target<initial_target-0.4 and play.world.pivots[0].angle<initial_target-0.25,"holding Q turns selected anchored pivot counterclockwise")
 play.reset_level();select_gameplay(play,Vector2(300,200));play.world.pivots[0].passive=true
 Input.action_press("pivot_clockwise")
 for i in 60:play._physics_process(1.0/120.0)
 Input.action_release("pivot_clockwise")
 check(absf(play.world.pivots[0].target-initial_target)<0.001,"passive pivot ignores E in gameplay")
 play.reset_level();select_gameplay(play,Vector2(600,300))
 var rope_before:float=play.world.ropes[0].length
 Input.action_press("ui_up");play._physics_process(1.0/120.0);Input.action_release("ui_up")
 check(play.world.ropes[0].length<rope_before,"W/Up reeling path remains functional")
 var rope_after:float=play.world.ropes[0].length
 Input.action_press("ui_down");play._physics_process(1.0/120.0);Input.action_release("ui_down")
 check(play.world.ropes[0].length>rope_after,"S/Down extension path remains functional")
 var vx:float=play.world.bodies[3].v.x
 Input.action_press("ui_right");play._physics_process(1.0/120.0);Input.action_release("ui_right")
 check(play.world.bodies[3].v.x>vx,"D/Right push path remains functional")
 vx=play.world.bodies[3].v.x
 Input.action_press("ui_left");play._physics_process(1.0/120.0);Input.action_release("ui_left")
 check(play.world.bodies[3].v.x<vx,"A/Left push path remains functional")
 var legacy:Dictionary=editor.model.data.duplicate(true)
 legacy.pivots[0].torque=20000.0;legacy.pivots[0].erase("torque_version")
 var migrated:Dictionary=editor.model.normalize(legacy)
 check(migrated.pivots[0].torque==1000000.0 and migrated.pivots[0].torque_version==2,"old default torque migrates on load")
 legacy.pivots[0].torque=5000.0
 check(editor.model.normalize(legacy).pivots[0].torque==5000.0,"nondefault saved torque remains unchanged")
 editor.end_playtest();editor.model.reset();editor.selection.clear()
 editor.tool="Object"
 for pos in [Vector2(320,200),Vector2(320,140),Vector2(260,140),Vector2(260,200),Vector2(400,200),Vector2(460,180),Vector2(460,220)]:click_editor(editor.canvas,pos)
 editor.tool="Target";click_editor(editor.canvas,Vector2(650,300))
 editor.tool="Goal";click_editor(editor.canvas,Vector2(700,100))
 editor.tool="Rigid link"
 var positions:=[Vector2(320,200),Vector2(320,140),Vector2(260,140),Vector2(260,200),Vector2(400,200),Vector2(460,180),Vector2(460,220)]
 for pair in [[0,1],[1,2],[2,3],[3,0],[0,2],[0,4],[4,5],[5,6],[6,4]]:
  click_editor(editor.canvas,positions[pair[0]]);click_editor(editor.canvas,positions[pair[1]])
 editor.tool="Motorized Pivot";click_editor(editor.canvas,positions[0]);click_editor(editor.canvas,positions[1]);click_editor(editor.canvas,positions[4])
 check(editor.model.data.pivots.size()==1 and editor.model.data.links.size()==9 and not editor.model.data.bodies[0].get("fixed",false),"editor creates free square chassis and rigid arm")
 editor.start_playtest();play=editor.playtest;play.set_physics_process(false)
 select_gameplay(play,positions[0]);check(play.selected_bodies.has(0),"gameplay selects movable center in larger structure")
 var free_start:float=play.world.pivots[0].angle
 Input.action_press("pivot_clockwise")
 for i in 120:play._physics_process(1.0/120.0)
 Input.action_release("pivot_clockwise")
 print("FREE E target ",play.world.pivots[0].target," measured ",play.world.pivots[0].angle," initial ",free_start)
 check(play.world.pivots[0].target>free_start+0.8,"E input reaches free pivot target")
 check(play.world.pivots[0].angle>free_start+0.4,"free chassis arm actually rotates clockwise")
 var free_held:float=play.world.pivots[0].target
 for i in 120:play._physics_process(1.0/120.0)
 check(absf(play.world.pivots[0].target-free_held)<0.001 and absf(play.world.pivots[0].angle-free_held)<0.25,"free chassis pivot holds after release")
 play.reset_level();select_gameplay(play,positions[0])
 Input.action_press("pivot_counterclockwise")
 for i in 120:play._physics_process(1.0/120.0)
 Input.action_release("pivot_counterclockwise")
 print("FREE Q target ",play.world.pivots[0].target," measured ",play.world.pivots[0].angle," initial ",free_start)
 check(play.world.pivots[0].target<free_start-0.8 and play.world.pivots[0].angle<free_start-0.4,"free chassis arm rotates counterclockwise")
 play.reset_level();play.world.pivots[0].torque=20000.0;select_gameplay(play,positions[0])
 Input.action_press("pivot_clockwise")
 for i in 120:play._physics_process(1.0/120.0)
 Input.action_release("pivot_clockwise")
 print("OLD FREE E target ",play.world.pivots[0].target," measured ",play.world.pivots[0].angle," initial ",free_start)
 check(play.world.pivots[0].target>free_start+0.8,"old torque still receives input but can lag")
 check(play.world.pivots[0].angle<free_start,"old default reproduces apparent no-rotation bug under load")
 print("Failures: ",failures);quit(1 if failures else 0)
