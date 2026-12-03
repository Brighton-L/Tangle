extends SceneTree
var failures:=0
func check(ok:bool,description:String)->void:
 print(("PASS " if ok else "FAIL ")+description)
 if not ok:failures+=1
func _initialize()->void:call_deferred("run")
func run()->void:
 var editor=load("res://scenes/level_editor.tscn").instantiate()
 root.add_child(editor)
 await process_frame
 var button:Button
 for child in editor.get_children():
  for node in child.find_children("*","Button",true,false):
   if node.text=="refresh current selected and connected link and rope lengths":button=node
 check(button!=null,"refresh button is visible in editor hierarchy")
 if button==null:quit(1);return
 editor.model.data.bodies=[{"p":[0.0,0.0],"r":16,"mass":1,"target":true},{"p":[100.0,0.0],"r":16,"mass":1},{"p":[0.0,100.0],"r":16,"mass":1},{"p":[300.0,300.0],"r":16,"mass":1}]
 editor.model.data.goal=[600.0,100.0,30.0]
 editor.model.data.ropes=[{"a":0,"b":1,"length":100.0,"min":40.0,"max":150.0},{"a":0,"b":2,"length":100.0,"min":40.0,"max":150.0},{"a":2,"b":3,"length":360.555,"min":40.0,"max":500.0}]
 editor.model.data.links=[{"a":0,"b":1,"length":100.0,"modifiers":[]},{"a":0,"b":2,"length":100.0,"min":40.0,"max":150.0,"speed":100.0,"force":8750.0,"modifiers":["extendable"]},{"a":1,"b":2,"length":100.0,"offset":[100.0,0.0],"modifiers":["stationary"]}]
 editor.model.data.bodies[0].p=[200.0,0.0]
 editor.selection=[{"kind":"bodies","index":0},{"kind":"links","index":2}]
 button.pressed.emit()
 check(is_equal_approx(editor.model.data.ropes[0].length,100.0),"attached rope uses endpoint distance")
 check(is_equal_approx(editor.model.data.ropes[1].length,sqrt(50000.0)) and is_equal_approx(editor.model.data.ropes[1].min,40.0) and is_equal_approx(editor.model.data.ropes[1].max,150.0),"attached rope changes length but keeps min and max")
 check(is_equal_approx(editor.model.data.links[0].length,100.0) and is_equal_approx(editor.model.data.links[1].length,sqrt(50000.0)),"attached rigid and extendable links refresh")
 check(is_equal_approx(editor.model.data.links[1].min,40.0) and is_equal_approx(editor.model.data.links[1].max,150.0),"extendable min and max stay unchanged")
 check(editor.model.data.links[2].offset==[100.0,0.0] and is_equal_approx(editor.model.data.links[2].length,sqrt(20000.0)),"selected stationary link changes length but keeps direction")
 check(is_equal_approx(editor.model.data.ropes[2].length,360.555),"unselected unrelated rope stays unchanged")
 check(editor.model.validation(editor.model.data,true)=="Invalid rope lengths." and editor.status.text.contains("outside existing min/max"),"out-of-range length is reported without changing limits")
 editor.model.undo()
 check(is_equal_approx(editor.model.data.ropes[1].length,100.0),"one undo restores previous connection lengths")
 editor.model.redo()
 check(is_equal_approx(editor.model.data.ropes[1].length,sqrt(50000.0)),"redo restores refreshed lengths")
 editor.selection=[{"kind":"bodies","index":3}]
 editor.model.data.bodies[3].p=[0.0,0.0]
 button.pressed.emit()
 check(editor.model.data.ropes[2].length<=500.0 and editor.model.data.ropes[2].length>=editor.model.data.ropes[2].min,"connected rope refreshes from another selected endpoint")
 editor.selection.clear()
 var before:=JSON.stringify(editor.model.data)
 button.pressed.emit()
 check(JSON.stringify(editor.model.data)==before,"no selection leaves design unchanged")
 editor.selection=[{"kind":"ropes","index":0}]
 editor.model.data.bodies[1].p=[30.0,0.0]
 button.pressed.emit()
 check(is_equal_approx(editor.model.data.ropes[0].length,170.0),"selected rope refreshes without selecting endpoints")
 check(is_equal_approx(editor.model.data.links[0].length,100.0),"selected rope does not refresh adjacent link")
 editor.selection=[{"kind":"ropes","index":0}]
 editor.model.data.bodies[1].p=[200.0,0.0]
 button.pressed.emit()
 check(is_equal_approx(editor.model.data.ropes[0].length,170.0) and editor.status.text.contains("Skipped"),"coincident endpoints are skipped")
 editor.model.data.bodies[1].p=[205.0,0.0]
 button.pressed.emit()
 check(is_equal_approx(editor.model.data.ropes[0].length,5.0) and is_equal_approx(editor.model.data.ropes[0].min,40.0) and is_equal_approx(editor.model.data.ropes[0].max,150.0),"rope below minimum changes only length")
 editor.model.data.bodies[0].p=[0.0,0.0]
 editor.model.data.bodies[1].p=[100.0,0.0]
 editor.selection=[{"kind":"bodies","index":0},{"kind":"links","index":2}]
 button.pressed.emit()
 check(editor.model.validation(editor.model.data,true)=="","refreshing back inside existing limits restores validation")
 editor.model.directory="/tmp/tangle-refresh-levels"
 var error:String=editor.model.save_as("refresh_lengths")
 var saved_length:float=editor.model.data.ropes[0].length
 editor.model.reset()
 var loaded:String=editor.model.load_named("refresh_lengths")
 check(error=="" and loaded=="" and is_equal_approx(editor.model.data.ropes[0].length,saved_length),"saved and loaded level retains refreshed length")
 editor.start_playtest()
 check(editor.playtest!=null and is_equal_approx(editor.playtest.world.ropes[0].length,saved_length),"playtest starts with refreshed rope length")
 check(is_equal_approx(editor.playtest.world.links[2].length,sqrt(20000.0)) and editor.playtest.world.links[2].offset==Vector2(100,0),"stationary link keeps direction and loads refreshed length")
 editor.end_playtest()
 check(is_equal_approx(editor.model.data.ropes[0].length,saved_length),"return to edit preserves refreshed design")
 print("RESULT failures=",failures)
 quit(1 if failures else 0)
