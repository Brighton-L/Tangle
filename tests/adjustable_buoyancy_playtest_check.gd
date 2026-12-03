extends SceneTree
var failures:=0
func check(ok:bool,name:String)->void:
 print(("PASS " if ok else "FAIL ")+name)
 if not ok:failures+=1
func close(a:float,b:float,tolerance:=0.02)->bool:return absf(a-b)<tolerance
func _initialize()->void:call_deferred("run")
func click(canvas:Control,p:Vector2)->void:
 var event:=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_LEFT;event.pressed=true;event.position=canvas.to_screen(p);canvas._gui_input(event)
 event=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_LEFT;event.pressed=false;event.position=canvas.to_screen(p);canvas._gui_input(event)
func edit_number(editor,title:String,value:float)->bool:
 for row in editor.properties.get_children():
  if not row is HBoxContainer:continue
  var found:=false
  var spin:SpinBox
  for child in row.get_children():
   if child is Label and child.text==title:found=true
   if child is SpinBox:spin=child
  if found and spin!=null:spin.value=value;return true
 return false
func key(game,code:int,echo:=false)->void:
 var event:=InputEventKey.new();event.keycode=code;event.pressed=true;event.echo=echo;game._unhandled_input(event)
func run()->void:
 var editor=load("res://scenes/level_editor.tscn").instantiate();root.add_child(editor);await process_frame
 editor.model.directory="/tmp/tangle-adjustable-playtest"
 editor.snap_enabled=false
 editor.tool="Target";click(editor.canvas,Vector2(200,300))
 editor.tool="Adjustable Buoyancy";click(editor.canvas,Vector2(300,200));click(editor.canvas,Vector2(400,200))
 editor.tool="Goal";click(editor.canvas,Vector2(700,100))
 editor.tool="Rope";click(editor.canvas,Vector2(200,300));click(editor.canvas,Vector2(300,200))
 check(editor.model.data.bodies.size()==3 and editor.model.data.ropes.size()==1 and editor.model.data.bodies[1].adjustable_buoyancy,"editor canvas creates adjustable engine and connected rope")
 editor.selection=[{"kind":"bodies","index":2}];editor.refresh_properties();await process_frame
 check(edit_number(editor,"Start %",50) and edit_number(editor,"Maximum %",1000) and edit_number(editor,"Speed %/s",200),"editor inspector edits starting level, limit above 500, and speed")
 editor.selection=[{"kind":"bodies","index":0}];editor.refresh_properties();await process_frame
 var adjustable_toggle:CheckBox
 for control in editor.properties.get_children():
  if control is CheckBox and control.text=="Adjustable Buoyancy":adjustable_toggle=control
 if adjustable_toggle:adjustable_toggle.button_pressed=true
 check(adjustable_toggle!=null and editor.model.data.bodies[0].adjustable_buoyancy and editor.model.data.bodies[0].buoyancy==1000,"existing ordinary object can enable adjustable buoyancy")
 editor.refresh_properties();await process_frame
 for control in editor.properties.get_children():
  if control is CheckBox and control.text=="Adjustable Buoyancy":adjustable_toggle=control
 adjustable_toggle.button_pressed=false
 check(not editor.model.data.bodies[0].adjustable_buoyancy,"existing object can disable adjustable buoyancy")
 editor.refresh_properties();await process_frame
 for control in editor.properties.get_children():
  if control is CheckBox and control.text=="Buoyancy":control.button_pressed=false
 editor.selection=[{"kind":"bodies","index":2}];editor.duplicate_selection()
 check(editor.model.data.bodies.size()==4 and editor.model.data.bodies[3].buoyancy_start==50 and editor.model.data.bodies[3].buoyancy_max==1000,"duplicating engine preserves settings")
 editor.model.undo();editor.selection.clear();editor.refresh()
 check(editor.model.validation(editor.model.data,true)=="","editor configuration validates")
 var before:=JSON.stringify(editor.model.data)
 var saved:String=editor.model.save_as("adjustable_vehicle");editor.model.reset();var loaded:String=editor.model.load_named("adjustable_vehicle")
 check(saved=="" and loaded=="" and editor.model.data.bodies[2].buoyancy_start==50 and editor.model.data.bodies[2].buoyancy_max==1000 and editor.model.data.bodies[2].buoyancy_speed==200,"save/load preserves adjustable settings")
 editor.start_playtest();var game=editor.playtest
 check(InputMap.has_action("buoyancy_decrease") and InputMap.has_action("buoyancy_increase"),"Z/X actions registered by gameplay scene")
 var z_event:=InputEventKey.new();z_event.physical_keycode=KEY_Z
 var x_event:=InputEventKey.new();x_event.physical_keycode=KEY_X
 check(InputMap.action_has_event("buoyancy_decrease",z_event) and InputMap.action_has_event("buoyancy_increase",x_event),"physical Z/X keys are mapped")
 check(game!=null and close(game.world.bodies[1].buoyancy_percent,100) and close(game.world.bodies[2].buoyancy_percent,50),"playtest loads each starting percentage")
 game.set_physics_process(false)
 game.select_at(game.world.bodies[1].p);game.select_at(game.world.bodies[2].p,true)
 check(game.selected_bodies==[1,2],"gameplay selection includes two independently adjustable engines")
 var initial_y:float=game.world.bodies[2].p.y
 Input.action_press("buoyancy_increase")
 for i in 60:game._physics_process(1.0/120.0)
 Input.action_release("buoyancy_increase")
 check(close(game.world.bodies[1].buoyancy_percent,150) and close(game.world.bodies[2].buoyancy_percent,150),"held X adjusts each engine at its own configured speed")
 check(game.world.bodies[2].p.y<initial_y and game.world.bodies[2].v.y<0,"gameplay X changes real force and upward movement")
 for i in 10:game._physics_process(1.0/120.0)
 check(close(game.world.bodies[1].buoyancy_percent,150) and close(game.world.bodies[2].buoyancy_percent,150),"releasing X retains current settings")
 Input.action_press("buoyancy_decrease")
 for i in 30:game._physics_process(1.0/120.0)
 Input.action_release("buoyancy_decrease")
 check(close(game.world.bodies[1].buoyancy_percent,125) and close(game.world.bodies[2].buoyancy_percent,100),"held Z decreases each engine independently")
 Input.action_press("buoyancy_decrease");Input.action_press("buoyancy_increase")
 for i in 10:game._physics_process(1.0/120.0)
 Input.action_release("buoyancy_decrease");Input.action_release("buoyancy_increase")
 check(close(game.world.bodies[1].buoyancy_percent,125) and close(game.world.bodies[2].buoyancy_percent,100),"Z and X together cancel")
 var velocity:Vector2=game.world.bodies[1].v;var position:Vector2=game.world.bodies[1].p
 key(game,KEY_C)
 check(game.world.bodies[1].buoyancy_percent>140 and close(game.world.bodies[2].buoyancy_percent,70),"C balances connected aircraft and separate engine independently")
 check(game.world.bodies[1].v==velocity and game.world.bodies[1].p==position,"C preserves current position and momentum")
 key(game,KEY_V)
 check(close(game.world.bodies[1].buoyancy_percent,100) and close(game.world.bodies[2].buoyancy_percent,50),"V restores each configured start")
 game.selected_bodies.assign([1]);Input.action_press("buoyancy_increase")
 for i in 12:game._physics_process(1.0/120.0)
 Input.action_release("buoyancy_increase")
 check(close(game.world.bodies[1].buoyancy_percent,110) and close(game.world.bodies[2].buoyancy_percent,50),"unselected engine remains unchanged")
 key(game,KEY_V,true);check(close(game.world.bodies[1].buoyancy_percent,110),"key repeat does not reset")
 var input:=LineEdit.new();game.add_child(input);input.grab_focus();await process_frame
 key(game,KEY_V);check(close(game.world.bodies[1].buoyancy_percent,110),"typing in a focused field does not reset")
 Input.action_press("buoyancy_increase")
 for i in 12:game._physics_process(1.0/120.0)
 Input.action_release("buoyancy_increase")
 check(close(game.world.bodies[1].buoyancy_percent,110),"typing in a focused field blocks held lift controls")
 input.release_focus();input.queue_free()
 game.reset_level();check(close(game.world.bodies[1].buoyancy_percent,100) and close(game.world.bodies[2].buoyancy_percent,50),"playtest reset restores both starting values")
 editor.end_playtest();check(JSON.stringify(editor.model.data)==JSON.stringify(editor.model.normalize(JSON.parse_string(before))),"return to edit preserves original configuration")
 print("RESULT failures=",failures);quit(1 if failures else 0)
