extends SceneTree
const Style=preload("res://scripts/object_style.gd")
const World=preload("res://scripts/world.gd")
const Levels=preload("res://scripts/levels.gd")
var failures:=0
func check(ok:bool,label:String)->void:
 print(("PASS " if ok else "FAIL ")+label)
 if not ok:failures+=1
func _initialize()->void:call_deferred("run")
func run()->void:
 var editor=load("res://scenes/level_editor.tscn").instantiate();root.add_child(editor);await process_frame
 editor.model.directory="/tmp/tangle-light-test";editor.snap_enabled=false
 check(editor.tools.has("Light"),"Light tool available")
 editor.place("Light",Vector2(100,100));var b:Dictionary=editor.model.data.bodies[0]
 check(b.r==12 and b.mass==0.5 and b.light and Style.definition_color(b)==Style.LIGHT,"light placement is smaller, lighter and purple")
 check(Style.definition_color({"mass":0.5})==Style.NORMAL,"existing light-mass objects keep their original appearance")
 editor.place("Target",Vector2(200,200));editor.place("Goal",Vector2(700,100))
 var save_error:String=editor.model.save_as("light");editor.model.reset();var load_error:String=editor.model.load_named("light")
 check(save_error.is_empty() and load_error.is_empty() and editor.model.data.bodies[0].light and editor.model.data.bodies[0].mass==0.5,"save and load preserve light object")
 var world:=World.new();Levels.populate(world,editor.model.data)
 check(world.bodies[0].inv==2.0 and Style.runtime_color(world.bodies[0])==Style.LIGHT,"runtime retains purple appearance and lower mass")
 var before:=JSON.stringify(editor.model.data);editor.start_playtest();var play=editor.playtest;play.set_process(false);play.set_physics_process(false)
 check(play.world.bodies[0].inv==2.0 and Style.runtime_color(play.world.bodies[0])==Style.LIGHT,"editor playtest loads light object")
 editor.end_playtest();check(JSON.stringify(editor.model.data)==before,"return from playtest preserves design")
 var invalid:Dictionary=editor.model.data.duplicate(true);invalid.bodies[0].light="yes";check(not editor.model.validation(invalid).is_empty(),"invalid light flag rejected")
 print("RESULT failures=",failures);quit(1 if failures else 0)
