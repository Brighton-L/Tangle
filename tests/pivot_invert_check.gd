extends SceneTree
const W=preload("res://scripts/world.gd")
const Levels=preload("res://scripts/levels.gd")
var failures:=0
func check(ok:bool,name:String)->void:
 print(("PASS " if ok else "FAIL ")+name)
 if not ok:failures+=1
func click(canvas:Control,p:Vector2)->void:
 var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.position=canvas.to_screen(p);canvas._gui_input(e)
 e.pressed=false;canvas._gui_input(e)
func select_game(game,p:Vector2)->void:
 var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.position=p;game._unhandled_input(e)
func advance(game,n:int)->void:
 for i in n:game._physics_process(1.0/120.0)
func _initialize()->void:call_deferred("run")
func run()->void:
 var editor=load("res://scenes/level_editor.tscn").instantiate();root.add_child(editor);await process_frame
 editor.snap_enabled=false
 editor.tool="Anchor";click(editor.canvas,Vector2(300,200))
 editor.tool="Object";click(editor.canvas,Vector2(300,130));click(editor.canvas,Vector2(390,200))
 editor.tool="Target";click(editor.canvas,Vector2(600,300))
 editor.tool="Goal";click(editor.canvas,Vector2(700,100))
 editor.tool="Rigid link";click(editor.canvas,Vector2(300,200));click(editor.canvas,Vector2(300,130));click(editor.canvas,Vector2(300,200));click(editor.canvas,Vector2(390,200))
 editor.tool="Motorized Pivot";click(editor.canvas,Vector2(300,200));click(editor.canvas,Vector2(300,130));click(editor.canvas,Vector2(390,200))
 check(editor.model.data.pivots.size()==1 and not editor.model.data.pivots[0].invert_rotation,"new pivot defaults to standard direction")
 editor.selection=[{"kind":"pivots","index":0}];editor.refresh_properties()
 var toggle:CheckBox
 for child in editor.properties.get_children():
  if child is CheckBox and child.text=="Invert rotation direction":toggle=child
 check(toggle!=null,"pivot inspector exposes invert direction")
 toggle.toggled.emit(true)
 check(editor.model.data.pivots[0].invert_rotation,"editor checkbox stores inversion")
 editor.model.undo()
 check(not editor.model.data.pivots[0].invert_rotation,"undo restores standard direction")
 editor.model.redo()
 check(editor.model.data.pivots[0].invert_rotation,"redo restores inversion")
 editor.model.directory="/tmp/tangle-pivot-invert-tests"
 var save_error:String=editor.model.save_as("inverted_pivot")
 editor.model.reset()
 var load_error:String=editor.model.load_named("inverted_pivot")
 check(save_error=="" and load_error=="" and editor.model.data.pivots[0].invert_rotation,"save/load preserves inversion")
 var original:Dictionary=editor.model.data.duplicate(true)
 var loaded:=W.new();Levels.populate(loaded,original)
 check(loaded.pivots[0].get("invert_rotation",false),"level loader transfers inversion to runtime")
 editor.start_playtest();var play=editor.playtest;play.set_physics_process(false)
 select_game(play,Vector2(300,200))
 var initial:float=play.world.pivots[0].target
 Input.action_press("pivot_clockwise");advance(play,90);Input.action_release("pivot_clockwise")
 check(play.world.pivots[0].target<initial-0.5 and play.world.pivots[0].angle<initial-0.3,"E physically rotates inverted normal pivot counterclockwise")
 play.reset_level();play.set_physics_process(false);select_game(play,Vector2(300,200))
 Input.action_press("pivot_counterclockwise");advance(play,90);Input.action_release("pivot_counterclockwise")
 check(play.world.pivots[0].target>initial+0.5 and play.world.pivots[0].angle>initial+0.3,"Q physically rotates inverted normal pivot clockwise")
 editor.end_playtest()
 check(editor.model.data.pivots[0].invert_rotation,"playtest leaves editor setting intact")
 editor.model.data.pivots[0].automatic=true
 editor.model.data.pivots[0].rotation_start=1.0
 editor.model.data.pivots[0].rotation_cw_max=3.0
 editor.model.data.pivots[0].rotation_ccw_max=3.0
 editor.model.data.pivots[0].rotation_accel=1.0
 check(editor.model.validation(editor.model.data,true)=="","inverted Automatic pivot validates")
 editor.start_playtest();play=editor.playtest;play.set_physics_process(false)
 var auto_initial:float=play.world.pivots[0].angle
 advance(play,120)
 check(play.world.pivots[0].angle<auto_initial-0.5 and play.world.pivots[0].measured_speed< -0.5 and absf(play.world.pivots[0].rotation_speed-1.0)<0.001,"Automatic inversion reverses physical start but keeps saved command")
 play.reset_level();play.set_physics_process(false)
 select_game(play,Vector2(300,200))
 var speed_before:float=play.world.pivots[0].rotation_speed
 Input.action_press("pivot_clockwise");advance(play,60);Input.action_release("pivot_clockwise")
 check(play.world.pivots[0].rotation_speed>speed_before+0.4 and play.world.pivots[0].measured_speed< -0.5,"E increases inverted Automatic speed in reversed physical direction")
 editor.end_playtest()
 var invalid:Dictionary=original.duplicate(true);invalid.pivots[0].invert_rotation="yes"
 check(editor.model.validation(invalid)!="","invalid inversion value is rejected")
 var old:Dictionary=original.duplicate(true);old.pivots[0].erase("invert_rotation")
 var old_world:=W.new();Levels.populate(old_world,old)
 check(not old_world.pivots[0].get("invert_rotation",false),"older pivot data keeps standard direction")
 print("RESULT failures=",failures);quit(1 if failures else 0)
